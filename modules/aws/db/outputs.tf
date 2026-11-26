output "rds_identifier" {
  description = "RDS instance identifier"
  value       = aws_db_instance.this.identifier
}

output "rds_endpoint" {
  description = "RDS endpoint (host:port)"
  value       = aws_db_instance.this.endpoint
}

output "rds_address" {
  description = "RDS hostname"
  value       = aws_db_instance.this.address
}

output "rds_port" {
  description = "RDS port"
  value       = aws_db_instance.this.port
}

output "rds_security_group_id" {
  description = "RDS security group ID"
  value       = aws_security_group.rds.id
}

output "rds_kms_key_arn" {
  description = "RDS KMS key ARN"
  value       = aws_kms_key.rds.arn
}

output "db_app_secret_arn" {
  description = "Secrets Manager ARN for application DB credentials"
  value       = aws_secretsmanager_secret.db_app.arn
}

output "mail_secret_arn" {
  description = "Secrets Manager ARN for mail credentials"
  value       = aws_secretsmanager_secret.mail.arn
}

output "db_repl_secret_arn" {
  description = "Secrets Manager ARN for DMS replication credentials"
  value       = aws_secretsmanager_secret.db_repl.arn
}

output "monitoring_remote_write_secret_arn" {
  description = "Secrets Manager ARN for Prometheus Agent remote_write credentials"
  value       = aws_secretsmanager_secret.monitoring_remote_write.arn
}
