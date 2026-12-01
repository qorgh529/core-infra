# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# RDS 인스턴스 식별자
output "rds_identifier" {
  description = "RDS instance identifier"
  value       = aws_db_instance.this.identifier
}

# RDS 엔드포인트(host:port)
output "rds_endpoint" {
  description = "RDS endpoint (host:port)"
  value       = aws_db_instance.this.endpoint
}

# RDS 호스트명
output "rds_address" {
  description = "RDS hostname"
  value       = aws_db_instance.this.address
}

# RDS 포트
output "rds_port" {
  description = "RDS port"
  value       = aws_db_instance.this.port
}

# RDS 보안그룹 ID
output "rds_security_group_id" {
  description = "RDS security group ID"
  value       = aws_security_group.rds.id
}

# RDS KMS 키 ARN
output "rds_kms_key_arn" {
  description = "RDS KMS key ARN"
  value       = aws_kms_key.rds.arn
}

# 앱 DB 시크릿 ARN (ESO 참조)
output "db_app_secret_arn" {
  description = "Secrets Manager ARN for application DB credentials"
  value       = aws_secretsmanager_secret.db_app.arn
}

# 메일 시크릿 ARN
output "mail_secret_arn" {
  description = "Secrets Manager ARN for mail credentials"
  value       = aws_secretsmanager_secret.mail.arn
}

# DMS 복제 시크릿 ARN
output "db_repl_secret_arn" {
  description = "Secrets Manager ARN for DMS replication credentials"
  value       = aws_secretsmanager_secret.db_repl.arn
}

# remote_write 자격증명 시크릿 ARN
output "monitoring_remote_write_secret_arn" {
  description = "Secrets Manager ARN for Prometheus Agent remote_write credentials"
  value       = aws_secretsmanager_secret.monitoring_remote_write.arn
}
