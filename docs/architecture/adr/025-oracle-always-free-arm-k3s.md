# ADR-025: Oracle Cloud Always Free (Arm A1, k3s) as a Third Cloud Target

**Status:** Proposed
**Date:** 2026-12-06
**Deciders:** Project owner
**Related:** ADR-004 ($0 budget), ADR-017 (full service set), ADR-018 (stop, not destroy), ADR-019 (Caddy TLS and auto-wake)

## Context

Azure and AWS are the two cloud targets. Both run on free credits that expire. Oracle Cloud Infrastructure (OCI) has an Always Free tier that has no end date. Oracle's documentation (checked 2026-12-06) lists these Always Free limits:

| Resource | Limit |
|---|---|
| Arm VM (`VM.Standard.A1.Flex`) | 2 OCPUs and 12 GB memory in total, in one VM or two |
| Boot and block volumes | 200 GB in total |
| Object Storage | 20 GB, 50,000 requests per month |
| Outbound traffic | 10 TB per month |
| Region | Always Free compute must be created in the home region |

An earlier source quoted 4 OCPUs and 24 GB for Arm. The current Oracle page says 2 OCPUs and 12 GB, so this ADR uses 2 and 12.

The full service set of ADR-017 ran on 8 GB nodes on AWS (`m7i-flex.large`, 2 vCPUs) and Azure (`Standard_D4ls_v7`, 8 GB). 12 GB is more memory than either.

## Decision

Add OCI as a third target, next to Azure and AWS:

- One `VM.Standard.A1.Flex` VM with 2 OCPUs, 12 GB memory and a 100 GB boot volume, in the home region.
- k3s on the VM, installed by cloud-init. Same design as the AWS target: Traefik off, gateway on NodePort 30080, no load balancer.
- Terraform in `infrastructure/terraform/oci/` with modules `network-oci`, `cluster-k3s-oci` and `budget-guard-oci`. Provider `oracle/oci`. State in an OCI Object Storage bucket with the Terraform `oci` backend.
- Kubernetes overlay `overlays/oci`, a copy of the AWS overlay.
- Container images built for `linux/amd64` and `linux/arm64`, because the VM is Arm and CI builds only amd64 today.
- Lifecycle as in ADR-018: stop the VM between sessions, destroy only for long breaks.
- A budget of 1 USD with an alert, as in the AWS and Azure budget guards.

## Options Considered

### Option A: Stay on Azure and AWS only
Credits run out and the demo stops. Rejected.

### Option B: OCI with two AMD micro VMs (1 GB each)
Free, and x86, so no image change. 2 GB in total cannot hold the full service set (Ollama alone requests 1 GiB). Rejected.

### Option C: OCI Arm VM with k3s (chosen)
Free for the life of the account. Fits the full service set. Costs a multi-arch image build.

### Option D: OKE (managed Kubernetes) on OCI
OKE worker nodes would need paid resources beyond the Always Free Arm limit. k3s on one VM stays inside the free limits. Rejected.

## Consequences

- **Images:** `docker-publish.yml` adds QEMU and `platforms: linux/amd64,linux/arm64`. Arm builds under QEMU are slower. Each service Dockerfile must still build on arm64, to be verified per service.
- **Capacity:** OCI can answer "out of host capacity" for A1 in a region. The Terraform may need a retry or another availability domain. A Pay As You Go upgrade removes this limit and Oracle does not charge for Always Free resources after the upgrade.
- **Idle reclaim:** Oracle may reclaim an Always Free VM when, over 7 days, 95th-percentile CPU is below 20%, network is below 20% and (A1 only) memory is below 20%. A VM running the full stack uses more than 20% of 12 GB. A VM kept stopped (ADR-018) is not running, so the rule does not apply to it. This must be checked in a live run.
- **Over the limit:** a tenancy that holds more than 2 OCPUs or 12 GB of Arm capacity can have its Arm VMs disabled. Terraform must never ask for more than the free limit.
- **Security:** the demo opens SSH and NodePort 30080 to the internet, as the AWS target does (ADR-004). The SSH source range is a variable.
- **Cost:** 0 USD while all resources stay inside the Always Free limits. The budget alert is the check.
