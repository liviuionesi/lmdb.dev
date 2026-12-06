output "instance_id" {
  description = "OCID of the k3s VM."
  value       = module.cluster_k3s.instance_id
}

output "public_ip" {
  description = "Public IP of the k3s VM."
  value       = module.cluster_k3s.public_ip
}

output "ssh_user" {
  value = module.cluster_k3s.ssh_user
}

output "demo_inbound_port" {
  value = var.demo_inbound_port
}

output "instance_config" {
  description = "Shape, size and boot volume of the VM as created."
  value       = module.cluster_k3s.instance_config
}

output "budget_amount" {
  description = "Amount of the budget guard in USD."
  value       = module.budget_guard.budget_amount
}

output "budget_alert_rule_types" {
  description = "Types of the budget alert rules."
  value       = module.budget_guard.alert_rule_types
}
