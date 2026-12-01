# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# Valkey primary 엔드포인트
output "redis_primary_endpoint" {
  description = "ElastiCache Valkey(Redis 호환) primary endpoint address"
  value       = aws_elasticache_replication_group.this.primary_endpoint_address
}

# Valkey 포트
output "redis_port" {
  description = "ElastiCache Valkey(Redis 호환) port"
  value       = aws_elasticache_replication_group.this.port
}

# Valkey 보안그룹 ID
output "redis_security_group_id" {
  description = "ElastiCache Valkey(Redis 호환) security group ID"
  value       = aws_security_group.redis.id
}

# Redis 시크릿 ARN
output "redis_secret_arn" {
  description = "Secrets Manager ARN for Redis entry"
  value       = aws_secretsmanager_secret.redis.arn
}
