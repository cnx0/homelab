module "vm" {
  source   = "./modules/vm"
  for_each = var.vms

  vm_name = each.key

  node_name         = local.config.global.proxmox.node
  storage_disks     = var.vm_defaults.storage_disks
  storage_cloudinit = var.vm_defaults.storage_cloudinit
  storage_efi       = var.vm_defaults.storage_efi
  interface         = var.vm_defaults.interface
  gateway           = var.vm_defaults.gateway
  dns_domain        = local.config.global.dns_domain
  dns_server        = var.vm_defaults.dns_server
  vlan_id           = coalesce(each.value.vlan_id, local.config.global.proxmox.vlan_id)
  clone_id          = var.vm_defaults.clone_id
  ssh_keys          = var.vm_defaults.ssh_keys
  username          = var.vm_defaults.username


  vm_id     = each.value.vm_id
  memory    = each.value.memory
  disk_size = each.value.disk_size
  cores     = each.value.cores
  addr      = each.value.addr
}

module "talos" {
  source = "./modules/talos"

  vm_name = var.talos.vm_name

  node_name         = local.config.global.proxmox.node
  storage_disks     = var.vm_defaults.storage_disks
  storage_cloudinit = var.vm_defaults.storage_cloudinit
  storage_efi       = var.vm_defaults.storage_efi
  storage_images    = var.vm_defaults.storage_images
  interface         = var.vm_defaults.interface
  gateway           = var.vm_defaults.gateway
  dns_domain        = local.config.global.dns_domain
  dns_server        = var.vm_defaults.dns_server
  vlan_id           = coalesce(var.talos.vlan_id, local.config.global.proxmox.vlan_id)

  vm_id          = var.talos.vm_id
  memory         = var.talos.memory
  disk_size      = var.talos.disk_size
  cores          = var.talos.cores
  addr           = var.talos.addr
  template_vm_id = var.talos.template_id
  gpu            = var.talos.gpu
  gpu_name       = var.talos.gpu_name

  talos_version = var.talos.version
}

module "lxc" {
  source   = "./modules/lxc"
  for_each = var.lxcs

  vm_name = each.key

  node_name      = local.config.global.proxmox.node
  storage_disks  = var.vm_defaults.storage_disks
  storage_images = var.vm_defaults.storage_images
  interface      = var.vm_defaults.interface
  gateway        = var.vm_defaults.gateway
  dns_domain     = local.config.global.dns_domain
  dns_server     = var.vm_defaults.dns_server
  vlan_id        = coalesce(each.value.vlan_id, local.config.global.proxmox.vlan_id)
  ssh_keys       = var.vm_defaults.ssh_keys

  vm_id     = each.value.vm_id
  memory    = each.value.memory
  disk_size = each.value.disk_size
  cores     = each.value.cores
  addr      = each.value.addr
}

module "cloudflare" {
  source = "./modules/cloudflare"

  cloudflare_zone_id = local.config.global.cloudflare.zone_id
  cloudflare_domain  = local.config.global.cloudflare.domain
  cloudflare_ip      = var.cloudflare.ip
}


resource "proxmox_backup_job" "backup" {
  id       = "backup"
  schedule = var.vm_defaults.backup_schedule
  storage  = var.vm_defaults.storage_backup
  all      = true
  mode     = "snapshot"
  compress = "zstd"
}
