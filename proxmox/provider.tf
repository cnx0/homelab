terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "0.126.0"
    }

    talos = {
      source  = "siderolabs/talos"
      version = "0.12.0"
    }

    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.30.0"
    }

    local = {
      source  = "hashicorp/local"
      version = "2.9.1"
    }
  }

  required_version = "1.17.3"

  backend "s3" {
    bucket = ""
    region = ""
    key    = ""
    endpoints = {
      s3 = ""
    }

    use_path_style = true

    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_region_validation      = true
    skip_metadata_api_check     = true
  }
}

provider "proxmox" {
  endpoint = "https://${local.config.global.proxmox.host_ip}:8006"
  insecure = true

  ssh {
    private_key = file(var.vm_defaults.private_key)
    username    = local.config.global.proxmox.username
  }
}
