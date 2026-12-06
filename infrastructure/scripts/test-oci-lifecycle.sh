#!/bin/bash
#
# Tests start-oci.sh, stop-oci.sh, deploy-oci.sh and destroy-oci.sh (#385,
# ADR-025). oci, terraform, kubectl and ssh are stubs on PATH that record
# every call, so the real branching of each script runs without a cloud.
#
# Run: infrastructure/scripts/test-oci-lifecycle.sh

set -u

DIR="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/bin"
export PATH="$WORK/bin:$PATH"
export CALLS="$WORK/calls.log" STATE_FILE="$WORK/state"
failures=0

# Prints PASS/FAIL for one check. $1 is the name, $2 is "true" or "false".
check() {
  if [ "$2" = "true" ]; then echo "PASS  $1"; else echo "FAIL  $1"; failures=$((failures + 1)); fi
}
# True when the call log holds a line matching extended regex $1.
called() { grep -Eq -- "$1" "$CALLS"; }
# Starts a scenario: empty call log, instance in state $1.
scenario() { : > "$CALLS"; echo "$1" > "$STATE_FILE"; }

# oci: "instance get" answers from the state file, "action" changes it.
cat > "$WORK/bin/oci" <<'STUB'
#!/bin/bash
echo "oci $*" >> "$CALLS"
case "$*" in
  *"instance get"*) cat "$STATE_FILE" ;;
  *"--action START"*) echo RUNNING > "$STATE_FILE" ;;
  *"--action SOFTSTOP"*) echo STOPPED > "$STATE_FILE" ;;
  *list-vnics*) echo 203.0.113.10 ;;
esac
STUB
# terraform: answers the outputs the scripts read.
cat > "$WORK/bin/terraform" <<'STUB'
#!/bin/bash
echo "terraform $*" >> "$CALLS"
case "$*" in
  *"output -raw instance_id"*) echo ocid1.instance.test ;;
  *"output -raw public_ip"*) echo 203.0.113.10 ;;
  *"output -raw ssh_user"*) echo ubuntu ;;
  *"output -raw demo_inbound_port"*) echo 30080 ;;
esac
STUB
# kubectl: records the call and the kubeconfig it was given.
cat > "$WORK/bin/kubectl" <<'STUB'
#!/bin/bash
echo "kubectl $*" >> "$CALLS"
grep -q 'server:' "$KUBECONFIG" && echo "kubeconfig $(grep server: "$KUBECONFIG")" >> "$CALLS"
STUB
# ssh: the k3s node already has a kubeconfig that points at localhost.
cat > "$WORK/bin/ssh" <<'STUB'
#!/bin/bash
echo "ssh $*" >> "$CALLS"
echo "    server: https://127.0.0.1:6443"
STUB
chmod +x "$WORK"/bin/*

# --- stop-oci.sh ---
scenario RUNNING
"$DIR/stop-oci.sh" >/dev/null 2>&1
check "stop: a running instance gets SOFTSTOP and waits for STOPPED" \
  "$(called "--action SOFTSTOP .*--wait-for-state STOPPED" && echo true || echo false)"
check "stop: the instance ends STOPPED" "$([ "$(cat "$STATE_FILE")" = STOPPED ] && echo true || echo false)"
check "stop: nothing is terminated, destroyed or detached (boot volume kept)" \
  "$(called 'terminate|destroy|boot-volume|bv ' && echo false || echo true)"
scenario STOPPED
"$DIR/stop-oci.sh" >/dev/null 2>&1
check "stop: an already stopped instance gets no action call" \
  "$(called 'instance action' && echo false || echo true)"

# --- start-oci.sh ---
scenario STOPPED
out="$("$DIR/start-oci.sh" 2>&1)"
check "start: a stopped instance gets START and waits for RUNNING" \
  "$(called 'oci compute instance action --action START .*--wait-for-state RUNNING' && echo true || echo false)"
check "start: the instance ends RUNNING" "$([ "$(cat "$STATE_FILE")" = RUNNING ] && echo true || echo false)"
check "start: prints the gateway URL" "$(echo "$out" | grep -qx 'API Gateway: http://203.0.113.10:30080' && echo true || echo false)"
scenario RUNNING
"$DIR/start-oci.sh" >/dev/null 2>&1
check "start: an already running instance gets no action call" \
  "$(called 'instance action' && echo false || echo true)"

# --- deploy-oci.sh ---
scenario RUNNING
out="$("$DIR/deploy-oci.sh" 2>&1)"
check "deploy: terraform apply runs" "$(called 'terraform .*apply -auto-approve' && echo true || echo false)"
check "deploy: kubectl applies overlays/oci" \
  "$(called 'kubectl apply -k .*/kubernetes/overlays/oci$' && echo true || echo false)"
check "deploy: the kubeconfig points at the public IP, not localhost" \
  "$(called 'kubeconfig .*server: https://203.0.113.10:6443' && echo true || echo false)"
check "deploy: waits for 5 Deployments and 4 StatefulSets, no caddy-tls" \
  "$([ "$(grep -c 'kubectl rollout status' "$CALLS")" = 9 ] && ! called 'caddy' && echo true || echo false)"
check "deploy: prints the gateway URL" "$(echo "$out" | grep -qx 'API Gateway: http://203.0.113.10:30080' && echo true || echo false)"

# --- destroy-oci.sh ---
scenario RUNNING
"$DIR/destroy-oci.sh" >/dev/null 2>&1
check "destroy: terraform destroy runs" "$(called 'terraform .*destroy -auto-approve' && echo true || echo false)"

[ "$failures" -eq 0 ] && echo "All checks passed." || echo "$failures check(s) failed."
[ "$failures" -eq 0 ]
