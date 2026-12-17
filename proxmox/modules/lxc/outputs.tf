output "vm_name" {
  value = proxmox_virtual_environment_container.this.initialization[0].hostname
}

output "vm_id" {
  value = proxmox_virtual_environment_container.this.vm_id
}

output "vm_ip" {
  value = proxmox_virtual_environment_container.this.initialization[0].ip_config[0].ipv4[0].address
}
