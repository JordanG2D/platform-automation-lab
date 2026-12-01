#!/usr/bin/env bash
set -euo pipefail
repository=${1:?usage: bash scripts/push-release.sh REGISTRY/REPOSITORY}
case $repository in localhost:5000/*) tls=false ;; *) tls=true ;; esac
(cd release && sha256sum -c SHA256SUMS)
for label in healthy unhealthy; do
  expected=$(jq -er --arg label "$label" '.[$label]' release/identity.json)
  [[ $expected =~ ^sha256:[0-9a-f]{64}$ ]]
  skopeo copy --preserve-digests --dest-tls-verify="$tls" \
    "oci-archive:release/$label.tar" "docker://$repository:$label-${expected#sha256:}"
  actual=$(skopeo inspect --tls-verify="$tls" --raw "docker://$repository@$expected" | sha256sum | awk '{print "sha256:" $1}')
  [[ $actual == "$expected" ]]
done
