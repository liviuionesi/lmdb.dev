variable "tenancy_ocid" {
  description = "OCID of the tenancy. Used to list its availability domains."
  type        = string
}

variable "compartment_ocid" {
  description = "OCID of the compartment that holds the VM."
  type        = string
}

variable "subnet_id" {
  description = "Public subnet (from modules/network-oci) the VM attaches to."
  type        = string
}

variable "instance_name" {
  description = "Display name of the VM."
  type        = string
  default     = "lmdb-k3s"
}

variable "ocpus" {
  description = "OCPUs of the A1 VM. The Always Free limit is 2 in total (ADR-025)."
  type        = number
  default     = 2
}

variable "memory_in_gbs" {
  description = "Memory of the A1 VM in GB. The Always Free limit is 12 in total (ADR-025)."
  type        = number
  default     = 12
}

variable "boot_volume_size_in_gbs" {
  description = "Boot volume size in GB. The Always Free limit is 200 GB for all volumes. OCI needs at least 50."
  type        = number
  default     = 100
}

variable "availability_domain_index" {
  description = "Index of the availability domain to use. Try another one when OCI answers 'out of host capacity' for A1."
  type        = number
  default     = 0
}

variable "ssh_public_key" {
  description = "Public key content installed on the VM for the opc user. No default: supply it in terraform.tfvars."
  type        = string
}

variable "tags" {
  description = "Free-form tags applied to the VM."
  type        = map(string)
  default     = {}
}
