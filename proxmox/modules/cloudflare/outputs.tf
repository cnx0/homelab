output "root_dns_record_id" {
  value = cloudflare_dns_record.root.id
}

output "wildcard_dns_record_id" {
  value = cloudflare_dns_record.wildcard.id
}
