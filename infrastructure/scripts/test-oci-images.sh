#!/bin/bash
#
# Checks that each of the 8 ghcr.io/liviuionesi/lmdb-* images lists both
# linux/amd64 and linux/arm64 in its manifest (ADR-025). Run it after Docker
# Publish has run. It reads the registry, so it needs network access and
# the packages must be public.
#
# Run: infrastructure/scripts/test-oci-images.sh [tag]    (default tag: latest)
# Needs: skopeo, jq

set -u

TAG="${1:-latest}"
REGISTRY="ghcr.io/liviuionesi"
SERVICES="api-gateway discovery-service config-service movie-service user-service actor-service ai-service media-service"

failures=0

# Prints PASS/FAIL for one check. $1 is the name, $2 is "true" or "false".
check() {
  if [ "$2" = "true" ]; then echo "PASS  $1"; else echo "FAIL  $1"; failures=$((failures + 1)); fi
}

# Prints the os/architecture pairs of image $1's manifest list, one per line.
# Prints nothing when the image cannot be read or is a single-platform image.
platforms_of() {
  skopeo inspect --raw "docker://$REGISTRY/lmdb-$1:$TAG" 2>/dev/null \
    | jq -r '.manifests[]?.platform | select(. != null) | "\(.os)/\(.architecture)"'
}

for service in $SERVICES; do
  platforms="$(platforms_of "$service")"
  for platform in linux/amd64 linux/arm64; do
    if printf '%s\n' "$platforms" | grep -qx "$platform"; then found=true; else found=false; fi
    check "lmdb-$service:$TAG lists $platform" "$found"
  done
done

[ "$failures" -eq 0 ] && echo "All checks passed." || echo "$failures check(s) failed."
[ "$failures" -eq 0 ]
