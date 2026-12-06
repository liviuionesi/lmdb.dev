#!/bin/bash
#
# Checks the rendered overlays/oci (ADR-025, #384): 5 Deployments, 4
# StatefulSets, every lmdb image on ghcr.io, gateway Service on NodePort
# 30080, and at most 10 Gi of memory requests in total (the VM has 12 GB).
#
# Run: infrastructure/scripts/test-oci-overlay.sh
# Needs: kubectl

set -u

OVERLAY="$(cd "$(dirname "$0")/../kubernetes/overlays/oci" && pwd)"
MAX_MI=10240
failures=0

# Prints PASS/FAIL for one check. $1 is the name, $2 is "true" or "false".
check() {
  if [ "$2" = "true" ]; then echo "PASS  $1"; else echo "FAIL  $1"; failures=$((failures + 1)); fi
}

# secrets.env is gitignored. Without it, render with the example file and
# remove the copy on exit. An existing secrets.env is never touched.
if [ ! -f "$OVERLAY/secrets.env" ]; then
  cp "$OVERLAY/secrets.env.example" "$OVERLAY/secrets.env"
  trap 'rm -f "$OVERLAY/secrets.env"' EXIT
fi

rendered="$(kubectl kustomize "$OVERLAY")"
[ -n "$rendered" ] || { echo "FAIL  kubectl kustomize rendered nothing"; exit 1; }

# One awk pass over the rendered YAML. kubectl kustomize prints one
# document per object, with "kind:" at column 0 and sorted keys. Prints:
#   kind <Kind>            for every object
#   image <name>           for every container image
#   mem <Mi>               for every memory request, times replicas
#   badmem <value>         for a memory request in a unit other than Mi or Gi
facts="$(echo "$rendered" | awk '
  /^---/ { kind = ""; replicas = 1; inreq = 0; next }
  /^kind: / { kind = $2; print "kind " kind; next }
  /^  replicas: / { replicas = $2; next }
  /image: / && (kind == "Deployment" || kind == "StatefulSet") { print "image " $NF; next }
  /requests:/ { inreq = 1; next }
  /limits:/ { inreq = 0; next }
  /memory: / && inreq && (kind == "Deployment" || kind == "StatefulSet") {
    v = $2
    if (v ~ /^[0-9]+Gi$/) { sub(/Gi$/, "", v); v *= 1024 }
    else if (v ~ /^[0-9]+Mi$/) { sub(/Mi$/, "", v) }
    else { print "badmem " v; next }
    print "mem " v * replicas; next
  }
')"
# The gateway Service: prints "<type> <nodePort>".
gateway="$(echo "$rendered" | awk '
  /^---/ { if (isgw) print type, port; isgw = 0; type = "-"; port = "-" }
  /^kind: Service/ { svc = 1 }
  /^kind: / && $2 != "Service" { svc = 0 }
  /^  name: api-gateway$/ && svc { isgw = 1 }
  /nodePort: / { port = $2 }
  /^  type: / { type = $2 }
  END { if (isgw) print type, port }
')"

# Prints how many rendered objects have kind $1.
count_of() { echo "$facts" | grep -c "^kind $1\$"; }
check "5 Deployments" "$([ "$(count_of Deployment)" = 5 ] && echo true || echo false)"
check "4 StatefulSets" "$([ "$(count_of StatefulSet)" = 4 ] && echo true || echo false)"

# Every lmdb application image must come from ghcr.io. The four data and
# model images (mongo, pgvector, redis, ollama) stay on Docker Hub.
lmdb_images="$(echo "$facts" | grep '^image ' | grep -c 'lmdb')"
ghcr_images="$(echo "$facts" | grep -c '^image ghcr.io/liviuionesi/lmdb-')"
check "5 lmdb images, all on ghcr.io" "$([ "$lmdb_images" = 5 ] && [ "$ghcr_images" = 5 ] && echo true || echo false)"
check "api-gateway Service is NodePort 30080" "$([ "$gateway" = "NodePort 30080" ] && echo true || echo false)"

# No other pod-owning kind may hide memory from the sum, and every container
# must state a memory request (without one, Kubernetes uses the limit).
others="$(echo "$facts" | grep -cE '^kind (DaemonSet|Job|CronJob|Pod|ReplicaSet)$')"
check "no DaemonSet, Job, CronJob, Pod or ReplicaSet" "$([ "$others" = 0 ] && echo true || echo false)"
containers="$(echo "$facts" | grep -c '^image ')"
requests="$(echo "$facts" | grep -c '^mem ')"
bad_units="$(echo "$facts" | grep -c '^badmem ')"
check "every container has a memory request in Mi or Gi" "$([ "$containers" = "$requests" ] && [ "$bad_units" = 0 ] && echo true || echo false)"

total_mi="$(echo "$facts" | awk '/^mem / { t += $2 } END { printf "%d", t }')"
echo "Memory requests: ${total_mi} Mi (limit $MAX_MI Mi)"
check "memory requests add up to at most 10 Gi" "$([ "$total_mi" -gt 0 ] && [ "$total_mi" -le "$MAX_MI" ] && echo true || echo false)"

[ "$failures" -eq 0 ] && echo "All checks passed." || echo "$failures check(s) failed."
[ "$failures" -eq 0 ]
