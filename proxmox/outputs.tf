output "vms" {
  value = {
    for name, vm in module.vm : name => {
      vm_name = vm.vm_name
      vm_id   = vm.vm_id
      vm_ip   = vm.vm_ip
    }
  }
}

output "lxcs" {
  value = {
    for name, lxc in module.lxc : name => {
      vm_name = lxc.vm_name
      vm_id   = lxc.vm_id
      vm_ip   = lxc.vm_ip
    }
  }
}

output "talosconfig" {
  value     = module.talos.talosconfig
  sensitive = true
}

output "kubeconfig" {
  value     = module.talos.kubeconfig
  sensitive = true
}
