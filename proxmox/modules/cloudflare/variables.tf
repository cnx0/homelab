variable "cloudflare_zone_id" {
  description = "The Cloudflare Zone ID for the domain."
  type        = string
}

variable "cloudflare_domain" {
  description = "The domain name for which the DNS record will be created."
  type        = string
}

variable "cloudflare_ip" {
  description = "The IP address to which the DNS record will point."
  type        = string
}
