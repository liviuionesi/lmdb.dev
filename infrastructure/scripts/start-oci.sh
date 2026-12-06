#!/usr/bin/env bash
# Starts the stopped OCI k3s VM and waits until it is RUNNING (ADR-025).
# Needs: oci, terraform.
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

if [ "$STATE" = "RUNNING" ]; then
  echo "Already running."
else
  oci compute instance action --action START --instance-id "$INSTANCE_ID" \
    --wait-for-state RUNNING >/dev/null
fi

# The IP is read from the VM, not from Terraform state, which can be stale.
PUBLIC_IP="$(oci compute instance list-vnics --instance-id "$INSTANCE_ID" \
  --query 'data[0]."public-ip"' --raw-output)"
echo "API Gateway: http://${PUBLIC_IP}:30080"
