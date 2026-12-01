#!/usr/bin/env bash
set -euo pipefail
mkdir -p release
revision=$(git rev-parse HEAD)
base=${NODE_BASE:-docker.io/library/node:22-alpine}
if [[ $base != *@sha256:* ]]; then
  base_digest=$(docker buildx imagetools inspect "$base" --format '{{json .Manifest}}' | jq -er .digest)
  [[ $base_digest =~ ^sha256:[0-9a-f]{64}$ ]]
  base="$base@$base_digest"
fi

build() {
  local label=$1 ready=$2
  docker buildx build --platform linux/amd64 --provenance=false --sbom=false \
    --build-arg "NODE_BASE=$base" --build-arg "READY=$ready" --build-arg "REVISION=$revision" \
    --output "type=oci,dest=release/$label.tar" .
  skopeo inspect --raw "oci-archive:release/$label.tar" | sha256sum | awk '{print "sha256:" $1}'
}

good=$(build healthy yes)
bad=$(build unhealthy no)
jq -n --arg revision "$revision" --arg node_base "$base" --arg healthy "$good" --arg unhealthy "$bad" \
  '{revision:$revision,node_base:$node_base,healthy:$healthy,unhealthy:$unhealthy}' > release/identity.json
(cd release && sha256sum healthy.tar unhealthy.tar identity.json > SHA256SUMS)
cat release/identity.json
