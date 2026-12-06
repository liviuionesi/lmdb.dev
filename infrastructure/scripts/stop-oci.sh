#!/usr/bin/env bash
# Stops the OCI k3s VM (ADR-025, ADR-018). The instance is stopped, never
# terminated, so the 100 GB boot volume and the k3s data on it are kept.
# Needs: oci, terraform. Resume with start-oci.sh.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform/oci"

for cmd in oci terraform; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing tool: $cmd" >&2; exit 1; }
done

INSTANCE_ID="$(terraform -chdir="$TF_DIR" output -raw instance_id 2>/dev/null || true)"
[ -n "$INSTANCE_ID" ] || { echo "No instance_id. Run deploy-oci.sh first." >&2; exit 1; }

STATE="$(oci compute instance get --instance-id "$INSTANCE_ID" \
  --query 'data."lifecycle-state"' --raw-output)"
echo "Instance $INSTANCE_ID is $STATE."

if [ "$STATE" = "STOPPED" ]; then
  echo "Already stopped."
else
  # SOFTSTOP asks the OS to shut down cleanly, so the databases flush to disk.
  oci compute instance action --action SOFTSTOP --instance-id "$INSTANCE_ID" \
    --wait-for-state STOPPED >/dev/null
  echo "Stopped. The boot volume is kept. Resume: infrastructure/scripts/start-oci.sh"
fi
