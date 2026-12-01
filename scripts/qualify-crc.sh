#!/usr/bin/env bash
set -euo pipefail
umask 077
project=platform-lab
[[ ${GITHUB_ACTIONS:-} == true ]]
server=$(oc config view --minify -o jsonpath='{.clusters[0].cluster.server}')
[[ $server == https://api.crc.testing:6443 ]]
oc get clusterversion -o jsonpath='{.items[0].status.desired.version}{"\n"}'
oc wait --for=condition=Ready node --all --timeout=180s
oc create namespace "$project"

# This cluster is a disposable, single-job OKD instance.
oc patch configs.imageregistry.operator.openshift.io cluster --type=merge \
  -p '{"spec":{"managementState":"Managed","storage":{"emptyDir":{}},"defaultRoute":true}}'
oc -n openshift-image-registry rollout status deployment/image-registry --timeout=240s
route=$(oc -n openshift-image-registry get route default-route -o jsonpath='{.spec.host}')
[[ $route == *.apps-crc.testing ]]
ingress_ca=$(mktemp)
trap 'rm -f "$ingress_ca"' EXIT
oc -n openshift-ingress-operator get secret router-ca -o jsonpath='{.data.tls\.crt}' |
  base64 -d > "$ingress_ca"
openssl x509 -in "$ingress_ca" -noout
sudo install -m 0644 "$ingress_ca" /usr/local/share/ca-certificates/platform-lab-crc.crt
sudo update-ca-certificates > /dev/null

oc -n "$project" create serviceaccount image-pusher
oc -n "$project" create serviceaccount policy-demo --dry-run=client -o yaml |
  oc apply --server-side --field-manager=platform-lab -f -
if ! oc -n "$project" auth can-i get imagestreams --subresource=layers \
  --as="system:serviceaccount:$project:policy-demo"; then
  oc -n "$project" create rolebinding lab-image-puller \
    --clusterrole=system:image-puller --serviceaccount="$project:policy-demo"
fi
oc -n "$project" create rolebinding lab-image-pusher \
  --clusterrole=system:image-builder --serviceaccount="$project:image-pusher"
token=$(oc -n "$project" create token image-pusher --duration=15m)
auth_directory=$(mktemp -d)
trap 'rm -rf "$auth_directory"; rm -f "$ingress_ca"' EXIT
export REGISTRY_AUTH_FILE="$auth_directory/auth.json"
printf '%s' "$token" | skopeo login --username serviceaccount --password-stdin "$route"
unset token
bash scripts/push-release.sh "$route/$project/policy"

context=$(oc config current-context)
bash scripts/qualify-rollout.sh okd "$context" "$project" \
  "image-registry.openshift-image-registry.svc:5000/$project/policy"
hostname=$(oc -n "$project" get route policy-demo -o jsonpath='{.spec.host}')
LAB_PROBE_URL="https://$hostname" LAB_PROBE_CA=/usr/local/share/ca-certificates/platform-lab-crc.crt \
  bash scripts/qualify-rundeck.sh
oc delete namespace "$project" --wait=true --timeout=120s
if oc get namespace "$project" --ignore-not-found -o name | grep -q .; then
  echo 'Disposable namespace is still present'; exit 1
fi
echo 'Disposable OKD namespace removed'
