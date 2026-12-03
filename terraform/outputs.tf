output "vm_name" {
  value = hyperv_machine_instance.vm.name
}

output "vm_ip" {
  description = "IP от DHCP. Может появиться с задержкой после старта"
  value       = try(hyperv_machine_instance.vm.network_adaptors[0].ip_addresses[0], "")
}
