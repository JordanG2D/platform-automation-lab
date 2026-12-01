#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
cleanup() {
  result=$?
  if [[ $result != 0 ]]; then docker logs policy-rundeck 2>&1 | tail -60 || true; fi
  docker rm -fv policy-rundeck policy-rundeck-target > /dev/null 2>&1 || true
  docker network rm policy-rundeck > /dev/null 2>&1 || true
  rm -rf "$tmp"
}
docker network create policy-rundeck
trap cleanup EXIT
if [[ -n ${LAB_PROBE_URL:-} ]]; then
  [[ $LAB_PROBE_URL =~ ^https://([a-z0-9][a-z0-9.-]+)$ ]]
  host=${BASH_REMATCH[1]}
  address=$(getent ahostsv4 "$host" | awk 'NR == 1 {print $1}')
  [[ -n $address ]]
  ca=${LAB_PROBE_CA:?CA file required for the lab Route}
  [[ -r $ca ]]
  network=(--network host --add-host "$host:$address"
    -e RUNDECK_SERVER_ADDRESS=127.0.0.1 -e CURL_CA_BUNDLE=/lab-ca.pem -v "$ca:/lab-ca.pem:ro")
else
  LAB_PROBE_URL=http://policy-rundeck-target:8080
  network=(--network policy-rundeck -p 127.0.0.1:4440:4440)
  docker run -d --name policy-rundeck-target --network policy-rundeck policy-lab:smoke
fi
export LAB_ADMIN_TOKEN LAB_OPERATOR_TOKEN LAB_VIEWER_TOKEN
LAB_ADMIN_TOKEN=$(openssl rand -hex 32)
LAB_OPERATOR_TOKEN=$(openssl rand -hex 32)
LAB_VIEWER_TOKEN=$(openssl rand -hex 32)
printf 'lab-admin: %s,admin\nlab-operator: %s,lab-operator\nlab-viewer: %s,lab-viewer\n' \
  "$LAB_ADMIN_TOKEN" "$LAB_OPERATOR_TOKEN" "$LAB_VIEWER_TOKEN" > "$tmp/tokens.properties"
printf 'admin: %s,user,admin\n' "$(openssl rand -hex 32)" > "$tmp/realm.properties"
chmod 644 "$tmp/tokens.properties" "$tmp/realm.properties"
rundeck_image=${RUNDECK_IMAGE:-rundeck/rundeck@sha256:44e6f7d14fe80e272bcb923ca3dff9cf6f91261e1a0b4c6409a961dee4afda07}
docker pull "$rundeck_image"
rundeck_digest=$(docker image inspect --format '{{index .RepoDigests 0}}' "$rundeck_image")
printf 'Rundeck image: %s\n' "$rundeck_digest"
docker run -d --name policy-rundeck "${network[@]}" \
  -e RUNDECK_GRAILS_URL=http://127.0.0.1:4440 \
  -e "LAB_PROBE_URL=$LAB_PROBE_URL" \
  -e RUNDECK_TOKENS_FILE=/home/rundeck/etc/tokens.properties \
  -v "$tmp/tokens.properties:/home/rundeck/etc/tokens.properties:ro" \
  -v "$tmp/realm.properties:/home/rundeck/server/config/realm.properties:ro" \
  -v "$PWD/rundeck/lab.aclpolicy:/home/rundeck/etc/lab.aclpolicy:ro" \
  "$rundeck_digest"
python3 scripts/rundeck-check.py
