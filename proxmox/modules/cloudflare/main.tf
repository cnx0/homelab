terraform {
  required_providers {
    cloudflare = {
      source = "cloudflare/cloudflare"
    }
  }
}

resource "cloudflare_dns_record" "root" {
  zone_id = var.cloudflare_zone_id
  name    = var.cloudflare_domain
  type    = "A"
  content = var.cloudflare_ip
  proxied = false
  ttl     = 300
}

resource "cloudflare_dns_record" "wildcard" {
  zone_id = var.cloudflare_zone_id
  name    = "*.${var.cloudflare_domain}"
  type    = "CNAME"
  content = var.cloudflare_domain
  proxied = false
  ttl     = 300
}
