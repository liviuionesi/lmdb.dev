#!/usr/bin/env bash
# Destroys the OCI k3s VM and its network with Terraform (ADR-025). The boot
# volume and all data on it are deleted. For a short break use stop-oci.sh.
# Needs: terraform.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform/oci"

command -v terraform >/dev/null 2>&1 || { echo "Missing tool: terraform" >&2; exit 1; }

terraform -chdir="$TF_DIR" destroy -auto-approve
echo "OCI infrastructure destroyed."
