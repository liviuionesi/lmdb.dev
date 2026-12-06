# Budget guard first, as on AWS: the explicit depends_on makes the network
# wait for it even though it uses none of its outputs.
module "budget_guard" {
  source = "../modules/budget-guard-oci"

  tenancy_ocid            = var.tenancy_ocid
  target_compartment_ocid = var.tenancy_ocid
  alert_emails            = var.alert_emails
  budget_amount           = var.budget_amount
  tags                    = var.tags
}

module "network" {
  source = "../modules/network-oci"

  compartment_ocid   = var.tenancy_ocid
  vcn_cidr           = var.vcn_cidr
  public_subnet_cidr = var.public_subnet_cidr
  ssh_cidr           = var.ssh_cidr
  demo_inbound_port  = var.demo_inbound_port
  tags               = var.tags

  depends_on = [module.budget_guard]
}

module "cluster_k3s" {
  source = "../modules/cluster-k3s-oci"

  tenancy_ocid              = var.tenancy_ocid
  compartment_ocid          = var.tenancy_ocid
  subnet_id                 = module.network.subnet_id
  instance_name             = var.instance_name
  ocpus                     = var.ocpus
  memory_in_gbs             = var.memory_in_gbs
  boot_volume_size_in_gbs   = var.boot_volume_size_in_gbs
  availability_domain_index = var.availability_domain_index
  ssh_public_key            = var.ssh_public_key
  tags                      = var.tags
}
