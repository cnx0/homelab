terraform {
  required_providers {
    proxmox = {
      source = "bpg/proxmox"
    }
  }
}

resource "proxmox_virtual_environment_vm" "this" {
  name      = var.vm_name
  node_name = var.node_name
  vm_id     = var.vm_id

  started         = true
  stop_on_destroy = true

  cpu {
    cores = var.cores
    type  = "host"
  }

  memory {
    dedicated = var.memory
  }

  clone {
    vm_id = var.clone_id
  }

  disk {
    datastore_id = var.storage_disks
    interface    = "scsi0"
    size         = var.disk_size
    iothread     = true
    discard      = "on"
    ssd          = true
  }

  efi_disk {
    datastore_id = var.storage_efi
    type         = "4m"
  }


  network_device {
    bridge  = var.interface
    vlan_id = var.vlan_id
  }


  bios = "ovmf"

  operating_system {
    type = "l26"
  }

  agent {
    enabled = true
  }

  initialization {
    datastore_id = var.storage_cloudinit

    ip_config {
      ipv4 {
        address = var.addr
        gateway = var.gateway
      }
    }

    dns {
      servers = [var.dns_server]
      domain  = var.dns_domain
    }

    user_account {
      keys     = var.ssh_keys
      username = var.username
    }
  }
}
