module "naming" {
  source = "../../modules/naming"

  project       = var.project
  cloud         = "aws"
  env           = var.env
  dr_role       = "primary"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

data "aws_vpc" "this" {
  id = var.vpc_id
}

resource "aws_kms_key" "rds" {
  description             = "KMS key for RDS MySQL storage and Secrets Manager encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = merge(module.naming.tier_tags["db"], {
    Name = "${module.naming.prefix}-sec-db-kms-rds"
  })
}

resource "aws_kms_alias" "rds" {
  name          = module.naming.names.rds_kms_alias
  target_key_id = aws_kms_key.rds.key_id
}

resource "aws_db_subnet_group" "this" {
  name        = module.naming.names.rds_sng
  description = "Private DB subnets for VetCore RDS MySQL 8.4"
  subnet_ids  = var.private_db_subnet_ids

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.rds_sng
  })
}

# Security group without inline rules so separate roots (e.g., aws/was) can attach rules safely
resource "aws_security_group" "rds" {
  name        = module.naming.names.rds_sg
  description = "Security group for VetCore RDS MySQL 8.4"
  vpc_id      = data.aws_vpc.this.id

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.rds_sg
  })
}

resource "aws_vpc_security_group_ingress_rule" "from_gcp_psa" {
  count = var.gcp_psa_cidr != "" ? 1 : 0

  security_group_id = aws_security_group.rds.id
  description       = "MySQL 3306 from GCP PSA range for DMS continuous replication"
  ip_protocol       = "tcp"
  from_port         = 3306
  to_port           = 3306
  cidr_ipv4         = var.gcp_psa_cidr
}

resource "aws_vpc_security_group_ingress_rule" "from_eks" {
  count = var.eks_cluster_security_group_id != "" ? 1 : 0

  security_group_id            = aws_security_group.rds.id
  description                  = "MySQL 3306 from EKS cluster security group"
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
  referenced_security_group_id = var.eks_cluster_security_group_id
}

resource "aws_vpc_security_group_egress_rule" "vpc_internal" {
  security_group_id = aws_security_group.rds.id
  description       = "Allow outbound within VPC"
  ip_protocol       = "-1"
  cidr_ipv4         = data.aws_vpc.this.cidr_block
}

# MySQL 8.4 parameter group with DMS continuous replication requirements (governance 3.1)
resource "aws_db_parameter_group" "this" {
  name        = module.naming.names.rds_pg
  family      = "mysql8.4"
  description = "MySQL 8.4 parameter group with ROW/FULL binlog for GCP DMS"

  parameter {
    name  = "character_set_server"
    value = "utf8mb4"
  }

  parameter {
    name  = "collation_server"
    value = "utf8mb4_unicode_ci"
  }

  parameter {
    name  = "time_zone"
    value = "Asia/Seoul"
  }

  parameter {
    name  = "binlog_format"
    value = "ROW"
  }

  parameter {
    name  = "binlog_row_image"
    value = "FULL"
  }

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.rds_pg
  })
}

# Master password is managed by AWS Secrets Manager so no plaintext password enters Terraform state (governance 3.6).
# Post-apply runbook (governance 3.1): set binlog retention hours via mysql.rds_set_configuration
# and create least-privilege DMS replication user.
resource "aws_db_instance" "this" {
  identifier                 = module.naming.names.rds_mysql
  engine                     = "mysql"
  engine_version             = var.rds_engine_version
  auto_minor_version_upgrade = false
  instance_class             = var.rds_instance_class

  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id            = aws_kms_key.rds.arn

  db_name                       = var.rds_db_name
  username                      = var.rds_username
  manage_master_user_password   = true
  master_user_secret_kms_key_id = aws_kms_key.rds.arn

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  parameter_group_name   = aws_db_parameter_group.this.name

  publicly_accessible = false
  multi_az            = var.rds_multi_az
  port                = 3306

  backup_retention_period   = var.backup_retention_period
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${module.naming.names.rds_mysql}-final"

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.rds_mysql
  })
}

# Secret metadata shells for ESO (values populated out-of-band so no secrets are stored in state)
resource "aws_secretsmanager_secret" "db_app" {
  name        = module.naming.names.aws_secret_db_app
  description = "Application DB credentials for VetCore WAS (synced via ESO)"
  kms_key_id  = aws_kms_key.rds.arn

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.aws_secret_db_app
  })
}

resource "aws_secretsmanager_secret" "mail" {
  name        = module.naming.names.aws_secret_mail
  description = "Mail credentials for VetCore WAS (value entered in console; synced via ESO)"
  kms_key_id  = aws_kms_key.rds.arn

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.aws_secret_mail
  })
}

resource "aws_secretsmanager_secret" "db_repl" {
  name        = module.naming.names.aws_secret_db_repl
  description = "DMS replication account metadata for RDS MySQL (value entered in console)"
  kms_key_id  = aws_kms_key.rds.arn

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.aws_secret_db_repl
  })
}

resource "aws_secretsmanager_secret" "monitoring_remote_write" {
  name        = module.naming.names.aws_secret_monitoring_rw
  description = "Prometheus Agent remote_write credentials to central GCP VictoriaMetrics (value entered in console; synced via ESO)"
  kms_key_id  = aws_kms_key.rds.arn

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.aws_secret_monitoring_rw
  })
}

# IAM role placeholder for RDS dump / export workflow (naming-convention.md 3.1)
data "aws_iam_policy_document" "dump_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["rds.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "dump" {
  name               = module.naming.names.rds_dump_role
  assume_role_policy = data.aws_iam_policy_document.dump_assume.json

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.rds_dump_role
  })
}

# ---------- CloudWatch Alarms (RDS Managed Metrics) ----------
locals {
  rds_alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
}

resource "aws_cloudwatch_metric_alarm" "rds_cpu" {
  alarm_name          = module.naming.names.cw_rds_cpu
  alarm_description   = "RDS MySQL CPUUtilization exceeded threshold"
  namespace           = "AWS/RDS"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = var.rds_cpu_alarm_threshold
  comparison_operator = "GreaterThanOrEqualToThreshold"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.this.identifier
  }

  alarm_actions = local.rds_alarm_actions
  ok_actions    = local.rds_alarm_actions

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.cw_rds_cpu
  })
}

resource "aws_cloudwatch_metric_alarm" "rds_free_storage" {
  alarm_name          = module.naming.names.cw_rds_storage
  alarm_description   = "RDS MySQL FreeStorageSpace fell below threshold"
  namespace           = "AWS/RDS"
  metric_name         = "FreeStorageSpace"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = var.rds_free_storage_alarm_threshold_bytes
  comparison_operator = "LessThanThreshold"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.this.identifier
  }

  alarm_actions = local.rds_alarm_actions
  ok_actions    = local.rds_alarm_actions

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.cw_rds_storage
  })
}

resource "aws_cloudwatch_metric_alarm" "rds_connections" {
  alarm_name          = module.naming.names.cw_rds_connections
  alarm_description   = "RDS MySQL DatabaseConnections exceeded threshold"
  namespace           = "AWS/RDS"
  metric_name         = "DatabaseConnections"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = var.rds_connections_alarm_threshold
  comparison_operator = "GreaterThanOrEqualToThreshold"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.this.identifier
  }

  alarm_actions = local.rds_alarm_actions
  ok_actions    = local.rds_alarm_actions

  tags = merge(module.naming.tier_tags["db"], {
    Name = module.naming.names.cw_rds_connections
  })
}
