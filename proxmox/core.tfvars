vm_defaults = {
  private_key = "~/.ssh/id_ed25519"

  storage_disks     = "p0_ssd"
  storage_cloudinit = "local-lvm"
  storage_efi       = "local-lvm"
  storage_images    = "nas"
  storage_backup    = "nas"
  backup_schedule   = "*-*-* 02:00"
  interface         = "vmbr0"
  gateway           = "10.10.10.1"
  dns_server        = "10.10.10.1"
  clone_id          = 1000
  ssh_keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIF8wKyWNNwJJJ49+6Zyow1LznbEh5DeQ2dWblmxarJQ al@WS",
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBo6pBzA0aodmAwitFbhfeE6mAZaRPXvFONXBEuV4Uv7 al@MacBook-Pro-Alexey.local"
  ]
  username = "cnx0"
}

lxcs = {
  proxy = {
    vm_id     = 100
    memory    = 2048
    disk_size = 20
    cores     = 2
    addr      = "10.10.10.2/24"
  }
}

vms = {
  gitlab = {
    vm_id     = 101
    memory    = 8192
    disk_size = 20
    cores     = 4
    addr      = "10.10.10.3/24"
  }

  vpn = {
    vm_id     = 102
    memory    = 8192
    disk_size = 20
    cores     = 4
    addr      = "10.10.10.4/24"
  }
}

talos = {
  vm_name     = "mgmt"
  vm_id       = 103
  memory      = 8192
  disk_size   = 30
  cores       = 4
  addr        = "10.10.10.9"
  template_id = 1001
  gpu         = true
  gpu_name    = "rtx2060"

  version = "1.14.2"
}

cloudflare = {
  ip = "10.10.10.2"
}
