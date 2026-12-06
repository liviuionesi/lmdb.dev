#!/usr/bin/env bash
# Creates the OCI k3s VM with Terraform and deploys overlays/oci to it
# (ADR-025). Same flow as deploy-aws.sh, without Caddy.
# Needs: terraform, kubectl, ssh, and infrastructure/kubernetes/overlays/oci/secrets.env.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform/oci"
OVERLAY="$SCRIPT_DIR/../kubernetes/overlays/oci"

for cmd in terraform kubectl ssh; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing tool: $cmd" >&2; exit 1; }
done

# 1. Create or update the VM.
terraform -chdir="$TF_DIR" init -backend-config=backend.hcl -input=false
terraform -chdir="$TF_DIR" apply -auto-approve

PUBLIC_IP="$(terraform -chdir="$TF_DIR" output -raw public_ip)"
SSH_USER="$(terraform -chdir="$TF_DIR" output -raw ssh_user)"
PORT="$(terraform -chdir="$TF_DIR" output -raw demo_inbound_port)"

# 2. Fetch the kubeconfig. cloud-init needs a few minutes to install k3s.
KUBECONFIG_FILE="$(mktemp)"
trap 'rm -f "$KUBECONFIG_FILE"' EXIT
SSH_OPTS=(-o StrictHostKeyChecking=accept-new -o ConnectTimeout=5)
for attempt in $(seq 1 60); do
  if ssh "${SSH_OPTS[@]}" "${SSH_USER}@${PUBLIC_IP}" "sudo cat /etc/rancher/k3s/k3s.yaml" \
      > "$KUBECONFIG_FILE" 2>/dev/null && [ -s "$KUBECONFIG_FILE" ]; then
    break
  fi
  echo "Waiting for k3s on the VM ($attempt/60)..."
  sleep 5
done
[ -s "$KUBECONFIG_FILE" ] || { echo "No kubeconfig from the VM after 60 tries." >&2; exit 1; }
sed -i "s/127.0.0.1/${PUBLIC_IP}/g" "$KUBECONFIG_FILE"
export KUBECONFIG="$KUBECONFIG_FILE"

# 3. Apply the overlay and wait for the 9 workloads (ADR-017, no caddy-tls).
kubectl apply -k "$OVERLAY"
for d in api-gateway movie-service actor-service user-service ai-service; do
  kubectl rollout status "deployment/$d" --timeout=300s
done
for s in mongodb postgres redis ollama; do
  kubectl rollout status "statefulset/$s" --timeout=300s
done

# 4. Pull the Ollama models. Manual one-time step, as on AWS and Azure.
kubectl exec statefulset/ollama -- ollama pull llama3.2
kubectl exec statefulset/ollama -- ollama pull nomic-embed-text

echo "API Gateway: http://${PUBLIC_IP}:${PORT}"
echo "Stop:        infrastructure/scripts/stop-oci.sh"
