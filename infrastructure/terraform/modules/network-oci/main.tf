# VCN, one public subnet and one security list for the single k3s VM.
# Same shape as modules/network-aws. No load balancer and no NAT gateway:
# the gateway is reached on the VM's own public IP through a NodePort.
resource "oci_core_vcn" "this" {
  compartment_id = var.compartment_ocid
  cidr_blocks    = [var.vcn_cidr]
  display_name   = "lmdb-vcn"
  dns_label      = "lmdb"
  freeform_tags  = var.tags
}

resource "oci_core_internet_gateway" "this" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "lmdb-igw"
  freeform_tags  = var.tags
}

resource "oci_core_route_table" "public" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "lmdb-public-rt"
  freeform_tags  = var.tags

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.this.id
  }
}

# Demo-only inbound rules, the same set as the AWS security group:
# SSH and the k3s API from ssh_cidr (kubeconfig retrieval), the gateway
# NodePort and Caddy's HTTP/HTTPS (ADR-019) from the internet.
resource "oci_core_security_list" "k3s" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "lmdb-k3s-sl"
  freeform_tags  = var.tags

  egress_security_rules {
    description = "Unrestricted outbound (image pulls from ghcr.io, get.k3s.io)"
    destination = "0.0.0.0/0"
    protocol    = "all"
  }

  ingress_security_rules {
    description = "SSH for kubeconfig retrieval and debugging"
    source      = var.ssh_cidr
    protocol    = "6"

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    description = "k3s API server, for kubectl against the fetched kubeconfig"
    source      = var.ssh_cidr
    protocol    = "6"

    tcp_options {
      min = 6443
      max = 6443
    }
  }

  ingress_security_rules {
    description = "Gateway NodePort, reached on the VM public IP"
    source      = "0.0.0.0/0"
    protocol    = "6"

    tcp_options {
      min = var.demo_inbound_port
      max = var.demo_inbound_port
    }
  }

  ingress_security_rules {
    description = "Caddy HTTP-01 ACME challenge"
    source      = "0.0.0.0/0"
    protocol    = "6"

    tcp_options {
      min = 80
      max = 80
    }
  }

  ingress_security_rules {
    description = "Caddy HTTPS"
    source      = "0.0.0.0/0"
    protocol    = "6"

    tcp_options {
      min = 443
      max = 443
    }
  }
}

resource "oci_core_subnet" "public" {
  compartment_id    = var.compartment_ocid
  vcn_id            = oci_core_vcn.this.id
  cidr_block        = var.public_subnet_cidr
  display_name      = "lmdb-public-subnet"
  dns_label         = "public"
  route_table_id    = oci_core_route_table.public.id
  security_list_ids = [oci_core_security_list.k3s.id]
  freeform_tags     = var.tags
}
