output "redis_primary_endpoint" {
  description = "ElastiCache Valkey(Redis 호환) primary endpoint address"
  value       = aws_elasticache_replication_group.this.primary_endpoint_address
}

output "redis_port" {
  description = "ElastiCache Valkey(Redis 호환) port"
  value       = aws_elasticache_replication_group.this.port
}

output "redis_security_group_id" {
  description = "ElastiCache Valkey(Redis 호환) security group ID"
  value       = aws_security_group.redis.id
}

output "redis_secret_arn" {
  description = "Secrets Manager ARN for Redis entry"
  value       = aws_secretsmanager_secret.redis.arn
}
