output "prefix" {
  description = "Base resource name prefix (vetcore-<cloud>-<env>)"
  value       = local.prefix
}

output "default_tags" {
  description = "AWS provider default_tags map (lowercase snake_case per naming-convention.md 4.1)"
  value       = local.common_meta
}

output "default_labels" {
  description = "GCP provider default_labels map (lowercase snake_case)"
  value       = local.common_meta
}

output "tier_tags" {
  description = "Per-tier resource tags/labels map containing tier and lifecycle"
  value       = local.tier_tags
}

output "names" {
  description = "Standardized resource names (including shortened names for length-limited resources)"
  value       = local.names
}
