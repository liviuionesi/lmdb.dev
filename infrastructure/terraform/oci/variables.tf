variable "region" {
  description = "OCI region. Always Free compute exists only in the tenancy home region (ADR-025)."
  type        = string
}

variable "tenancy_ocid" {
  description = "OCID of the tenancy. All resources go into its root compartment, and the budget needs it."
  type        = string
}

variable "vcn_cidr" {
  type    = string
  default = "10.30.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.30.1.0/24"
}

variable "ssh_cidr" {
  description = "CIDR allowed to reach SSH and the k3s API. See modules/network-oci/variables.tf."
  type        = string
  default     = "0.0.0.0/0"
}

variable "demo_inbound_port" {
  description = "NodePort the gateway listens on. Must match infrastructure/kubernetes/overlays/oci."
  type        = number
  default     = 30080
}

variable "instance_name" {
  type    = string
  default = "lmdb-k3s"
}

variable "ocpus" {
  description = "OCPUs of the A1 VM. Always Free allows 2 in total."
  type        = number
  default     = 2

  validation {
    condition     = var.ocpus >= 1 && var.ocpus <= 2
    error_message = "ocpus must be between 1 and 2. A tenancy above 2 A1 OCPUs can have its Arm VMs disabled (ADR-025)."
  }
}

variable "memory_in_gbs" {
  description = "Memory of the A1 VM in GB. Always Free allows 12 in total."
  type        = number
  default     = 12

  validation {
    condition     = var.memory_in_gbs >= 1 && var.memory_in_gbs <= 12
    error_message = "memory_in_gbs must be between 1 and 12. A tenancy above 12 GB of A1 memory can have its Arm VMs disabled (ADR-025)."
  }
}

variable "boot_volume_size_in_gbs" {
  description = "Boot volume size in GB. Always Free allows 200 GB for all volumes; OCI needs at least 50."
  type        = number
  default     = 100

  validation {
    condition     = var.boot_volume_size_in_gbs >= 50 && var.boot_volume_size_in_gbs <= 200
    error_message = "boot_volume_size_in_gbs must be between 50 and 200 (Always Free volume limit, ADR-025)."
  }
}

variable "availability_domain_index" {
  description = "Index of the availability domain. Try another one when OCI reports no A1 capacity."
  type        = number
  default     = 0
}

variable "ssh_public_key" {
  description = "Public key content installed on the VM, e.g. the output of `cat ~/.ssh/id_ed25519.pub`. No default."
  type        = string
}

variable "alert_emails" {
  description = "Who gets the budget alert. No default: supply it in terraform.tfvars."
  type        = list(string)
}

variable "budget_amount" {
  description = "Monthly budget in USD that fires the alert."
  type        = number
  default     = 1
}

variable "tags" {
  type = map(string)
  default = {
    project     = "lmdb"
    managed-by  = "terraform"
    environment = "demo"
  }
}
