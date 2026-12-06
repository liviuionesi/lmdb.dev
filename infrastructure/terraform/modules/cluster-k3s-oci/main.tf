locals {
  shape = "VM.Standard.A1.Flex"
}

data "oci_identity_availability_domains" "this" {
  compartment_id = var.tenancy_ocid
}

# Latest Oracle Linux 9 image built for Arm (aarch64) and the A1 shape.
data "oci_core_images" "oracle_linux_arm" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Oracle Linux"
  operating_system_version = "9"
  shape                    = local.shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

# One A1 VM running k3s, installed by cloud-init. Same design as the AWS
# target (modules/cluster-k3s): Traefik off, gateway on a NodePort.
resource "oci_core_instance" "k3s_server" {
  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domains.this.availability_domains[var.availability_domain_index].name
  display_name        = var.instance_name
  shape               = local.shape
  freeform_tags       = var.tags

  # A newer "latest" image must not replace a VM that ADR-018 stops and starts.
  lifecycle {
    ignore_changes = [source_details[0].source_id]
  }

  shape_config {
    ocpus         = var.ocpus
    memory_in_gbs = var.memory_in_gbs
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.oracle_linux_arm.images[0].id
    boot_volume_size_in_gbs = var.boot_volume_size_in_gbs
  }

  create_vnic_details {
    subnet_id        = var.subnet_id
    assign_public_ip = true
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data = base64encode(<<-EOF
      #!/bin/bash
      set -euo pipefail
      # 1. OCI does not show the public IP in the instance metadata, so ask
      #    an outside service. The VM's outbound address is its public IP.
      PUBLIC_IP=$(curl -sf --retry 5 --retry-all-errors --max-time 10 https://api.ipify.org)
      # 2. firewalld on Oracle Linux blocks the k3s ports. The VCN security
      #    list already filters traffic, and k3s documents this step for
      #    RHEL-family systems.
      systemctl disable --now firewalld || true
      # 3. Traefik off: the gateway is reached on a NodePort. The public IP
      #    goes into the node address and the API certificate, so the
      #    fetched kubeconfig works from outside.
      curl -sfL https://get.k3s.io | sh -s - \
        --disable traefik \
        --write-kubeconfig-mode 644 \
        --node-external-ip "$PUBLIC_IP" \
        --tls-san "$PUBLIC_IP"
    EOF
    )
  }
}
