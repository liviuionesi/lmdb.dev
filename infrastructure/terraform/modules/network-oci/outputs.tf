output "subnet_id" {
  description = "Public subnet the k3s VM attaches to. Used by cluster-k3s-oci."
  value       = oci_core_subnet.public.id
}
