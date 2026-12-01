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
docker run -d --name policy-rundeck-target --network policy-rundeck policy-lab:smoke
export LAB_ADMIN_PASSWORD LAB_OPERATOR_PASSWORD LAB_VIEWER_PASSWORD
LAB_ADMIN_PASSWORD=$(openssl rand -hex 24)
LAB_OPERATOR_PASSWORD=$(openssl rand -hex 24)
LAB_VIEWER_PASSWORD=$(openssl rand -hex 24)
printf 'admin: %s,user,admin\noperator: %s,user,lab-operator\nviewer: %s,user,lab-viewer\n' \
  "$LAB_ADMIN_PASSWORD" "$LAB_OPERATOR_PASSWORD" "$LAB_VIEWER_PASSWORD" > "$tmp/realm.properties"
chmod 644 "$tmp/realm.properties"
rundeck_image=${RUNDECK_IMAGE:-rundeck/rundeck:5.20.1}
docker pull "$rundeck_image"
rundeck_digest=$(docker image inspect --format '{{index .RepoDigests 0}}' "$rundeck_image")
printf 'Rundeck image: %s\n' "$rundeck_digest"
docker run -d --name policy-rundeck --network policy-rundeck -p 127.0.0.1:4440:4440 \
  -e RUNDECK_GRAILS_URL=http://127.0.0.1:4440 \
  -e LAB_PROBE_URL=http://policy-rundeck-target:8080 \
  -v "$tmp/realm.properties:/home/rundeck/server/config/realm.properties:ro" \
  -v "$PWD/rundeck/lab.aclpolicy:/home/rundeck/etc/lab.aclpolicy:ro" \
  "$rundeck_digest"
python3 scripts/rundeck-check.py
