#!/usr/bin/env bash
set -euo pipefail
platform=${1:?set platform to kind or okd}
context=${2:?explicit context required}
project=${3:?explicit project required}
repository=${4:?registry repository required}
[[ $project =~ ^platform-lab(-[a-z0-9]+)?$ ]]
case $platform in kind) cli=kubectl ;; okd) cli=oc ;; *) exit 2 ;; esac
base=("$cli" --context "$context" -n "$project")
good="$repository@$(jq -er .healthy release/identity.json)"
bad="$repository@$(jq -er .unhealthy release/identity.json)"
export ANSIBLE_NOCOLOR=1

apply() {
  ansible-playbook -i localhost, ansible/apply.yaml -e "lab_context=$context" \
    -e "lab_namespace=$project" -e "lab_platform=$platform" -e "lab_image=$1"
}
ready_wait=75s
failure_wait=70s
if [[ $platform == okd ]]; then
  ready_wait=165s
  failure_wait=155s
fi
wait_ready() {
  if "${base[@]}" rollout status deployment/policy-demo --timeout="$ready_wait"; then
    return
  fi
  "${base[@]}" get pods -l app=policy-demo -o wide >&2 || true
  "${base[@]}" describe pods -l app=policy-demo >&2 || true
  "${base[@]}" get events --sort-by=.lastTimestamp >&2 || true
  return 1
}
runtime_identity() {
  local statuses
  statuses=$("${base[@]}" get pods -l app=policy-demo -o json)
  jq -e --arg image "${1##*@}" '
    [.items[] | select(.metadata.deletionTimestamp == null) | .status.containerStatuses[]? | select(.ready)] |
    length == 1 and all(.[]; .imageID | endswith($image))
  ' <<< "$statuses"
}
smoke() {
  curl -fsS --max-time 8 --retry 4 --retry-all-errors --retry-max-time 15 "$endpoint/readyz" | jq -e '.ready == true'
  curl -fsS --max-time 8 "$endpoint/v1/policy/demo" | jq -e '.policy == "synthetic-demo" and .state == "DOCUMENTS_DELIVERED"'
}

apply "$good"
wait_ready
second=$(apply "$good")
printf '%s\n' "$second"
grep -Eq 'changed=0 .*unreachable=0 .*failed=0' <<< "$second"
runtime_identity "$good"
if [[ $platform == okd ]]; then
  endpoint="https://$("${base[@]}" get route policy-demo -o jsonpath='{.spec.host}')"
  "${base[@]}" get pods -l app=policy-demo -o json | jq -e '
    [.items[] | select(.metadata.deletionTimestamp == null) |
    .metadata.annotations["openshift.io/scc"]] | length == 1 and all(.[]; . == "restricted-v2" or . == "restricted-v3")'
else
  "${base[@]}" port-forward --address 127.0.0.1 svc/policy-demo 18081:8080 > /tmp/platform-lab-port.log 2>&1 &
  forward=$!
  trap 'kill "$forward" 2>/dev/null || true' EXIT
  endpoint=http://127.0.0.1:18081
fi
smoke

observer=$("${base[@]}" create token lab-observer --duration=10m)
server=$("$cli" --context "$context" config view --minify -o jsonpath='{.clusters[0].cluster.server}')
# The token authenticates a separate session. Reuse only the pinned context TLS configuration.
credentials=$(mktemp)
chmod 600 "$credentials"
trap 'rm -f "$credentials"; if [[ -n ${forward:-} ]]; then kill "$forward" 2>/dev/null || true; fi' EXIT
"$cli" --context "$context" config view --raw --minify --flatten -o json |
  jq --arg server "$server" 'del(.users[].user) | .clusters[0].cluster.server=$server' > "$credentials"
scoped=("$cli" --kubeconfig "$credentials" --token "$observer" -n "$project")
"${scoped[@]}" get deployment policy-demo -o name
if "${scoped[@]}" get secret 2>"$credentials.error"; then
  rm -f "$credentials.error"
  echo 'Observer unexpectedly read secrets'; exit 1
fi
grep -qi forbidden "$credentials.error"
rm -f "$credentials.error"
unset observer scoped

healthy=1
trap 'if [[ $healthy == 0 ]]; then apply "$good" && wait_ready || echo "Emergency rollback failed" >&2; fi; rm -f "$credentials"; if [[ -n ${forward:-} ]]; then kill "$forward" 2>/dev/null || true; fi' EXIT
healthy=0
apply "$bad"
if failed=$("${base[@]}" rollout status deployment/policy-demo --timeout="$failure_wait" 2>&1); then
  echo 'Unhealthy image unexpectedly completed rollout'; exit 1
fi
printf '%s\n' "$failed"
"${base[@]}" get deployment policy-demo -o json | jq -e --arg image "$bad" '
  .spec.template.spec.containers[0].image == $image and
  any(.status.conditions[]; .type == "Progressing" and .reason == "ProgressDeadlineExceeded")'
"${base[@]}" get pods -l app=policy-demo -o json | jq -e --arg image "$bad" '
  any(.items[]; .spec.containers[0].image == $image and
    any(.status.containerStatuses[]?; .state.running != null and .ready == false))'
apply "$good"
wait_ready
healthy=1
runtime_identity "$good"
smoke
echo "Qualified rollout and digest recovery in $platform"
