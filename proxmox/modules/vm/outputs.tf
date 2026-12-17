output "vm_name" {
  value = proxmox_virtual_environment_vm.this.name
}

output "vm_id" {
  value = proxmox_virtual_environment_vm.this.vm_id
}

output "vm_ip" {
  value = proxmox_virtual_environment_vm.this.initialization[0].ip_config[0].ipv4[0].address
}
