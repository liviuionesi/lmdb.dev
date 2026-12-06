variable "compartment_ocid" {
  description = "OCID of the compartment that holds the network."
  type        = string
}

variable "vcn_cidr" {
  description = "CIDR of the virtual cloud network (VCN)."
  type        = string
  default     = "10.30.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR of the public subnet the k3s VM attaches to. Must lie inside vcn_cidr."
  type        = string
  default     = "10.30.1.0/24"
}

variable "ssh_cidr" {
  description = "CIDR allowed to reach SSH (22) and the k3s API (6443). The default is open to the internet, as on AWS (ADR-004). Narrow it to your own IP/32 in terraform.tfvars."
  type        = string
  default     = "0.0.0.0/0"
}

variable "demo_inbound_port" {
  description = "NodePort the gateway listens on. Must match the Service patch in infrastructure/kubernetes/overlays/oci."
  type        = number
  default     = 30080
}

variable "tags" {
  description = "Free-form tags applied to every resource."
  type        = map(string)
  default     = {}
}
