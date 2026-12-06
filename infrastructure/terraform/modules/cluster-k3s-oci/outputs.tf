output "instance_id" {
  description = "OCID of the k3s VM."
  value       = oci_core_instance.k3s_server.id
}

output "public_ip" {
  description = "Public IP of the k3s VM."
  value       = oci_core_instance.k3s_server.public_ip
}

output "ssh_user" {
  description = "Default SSH user on Oracle Linux images."
  value       = "opc"
}

output "instance_config" {
  description = "Shape, size and boot volume of the VM as created."
  value = {
    shape                   = oci_core_instance.k3s_server.shape
    ocpus                   = oci_core_instance.k3s_server.shape_config[0].ocpus
    memory_in_gbs           = oci_core_instance.k3s_server.shape_config[0].memory_in_gbs
    boot_volume_size_in_gbs = tonumber(oci_core_instance.k3s_server.source_details[0].boot_volume_size_in_gbs)
  }
}
