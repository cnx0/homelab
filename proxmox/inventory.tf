resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory/hosts.yml"
  file_permission = "0644"

  content = templatefile("${path.module}/templates/hosts.yml.tftpl", {
    hosts = merge(
      { for name, vm in module.vm : name => {
        address = split("/", vm.vm_ip)[0]
        user    = var.vm_defaults.username
      } },
      { for name, lxc in module.lxc : name => {
        address = split("/", lxc.vm_ip)[0]
        user    = "root"
      } },
    )
    vm_names = keys(module.vm)
  })
}
