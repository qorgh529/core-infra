# [main.tf] 이 디렉터리의 핵심 리소스 정의

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
module "naming" {
  source = "../../naming"

  project       = var.project
  cloud         = "gcp"
  env           = var.env
  dr_role       = "standby"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

# AWS 백업 WIF 활성 여부(계정·역할 둘 다 있을 때), 신뢰할 assumed-role ARN, 덤프 버킷명(충돌 시 접미사)
locals {
  enable_aws_backup_wif   = var.aws_account_id != "" && var.eks_backup_role_name != ""
  eks_backup_assumed_role = "arn:aws:sts::${var.aws_account_id}:assumed-role/${var.eks_backup_role_name}"
  dump_bucket_name        = var.dump_bucket_suffix != "" ? "${module.naming.names.gcp_dump_bucket}-${var.dump_bucket_suffix}" : module.naming.names.gcp_dump_bucket
}

# module.vpc가 만든 VPC를 이름으로 조회
data "google_compute_network" "this" {
  name = var.vpc_name
}

# Empty Cloud SQL MySQL 8.4 standby instance for DMS continuous replication (governance 3.1).
# Note: Once DMS demotes this instance into a replica, do not re-apply this root while replicating.
# DR 대기(Pilot Light) Cloud SQL MySQL 8.4 — DMS 복제 대상, 복제 중 재apply 금지
resource "google_sql_database_instance" "this" {
  name                = module.naming.names.gcp_sql_mysql
  database_version    = "MYSQL_8_4"
  region              = var.gcp_region
  deletion_protection = var.deletion_protection

  settings {
    edition           = "ENTERPRISE"
    tier              = var.cloudsql_tier
    availability_type = "ZONAL"
    disk_size         = var.cloudsql_disk_size_gb
    user_labels       = module.naming.tier_tags["db"]

    ip_configuration {
      ipv4_enabled       = false
      private_network    = data.google_compute_network.this.id
      allocated_ip_range = var.psa_range_name
    }

    # Disabled prior to DMS demotion; restore backup/PITR settings post-promotion per runbook (governance 2.3)
    backup_configuration {
      enabled = false
    }
  }
}

# DR failback dump bucket: Cloud SQL dump -> GCS -> AWS RDS restore (EKS mysqldump CronJob / restore Job).
# prevent_destroy keeps backups even when this root is destroyed to save cost.
# DR 페일백용 DB 덤프 버킷 (prevent_destroy, 버전관리·수명주기 규칙)
resource "google_storage_bucket" "dump" {
  name                        = local.dump_bucket_name
  location                    = var.gcp_region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false
  labels                      = module.naming.tier_tags["db"]

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      age        = var.dump_retention_days
      with_state = "LIVE"
    }
    action {
      type = "Delete"
    }
  }

  lifecycle_rule {
    condition {
      days_since_noncurrent_time = var.dump_noncurrent_retention_days
      with_state                 = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

# ---------- DR Backup: AWS EKS -> GCS via Workload Identity Federation (no JSON keys) ----------
# AWS EKS 덤프/복원 Job이 WIF로 가장할 GCP 서비스 계정
resource "google_service_account" "dr_backup" {
  account_id   = "${var.project}-dr-dbbackup"
  display_name = "VetCore DR DB backup (AWS EKS mysqldump via WIF)"
}

# 백업 SA에 덤프 버킷 객체 관리 권한 부여 (버킷 범위 한정)
resource "google_storage_bucket_iam_member" "dr_backup_object_admin" {
  bucket = google_storage_bucket.dump.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.dr_backup.email}"
}

# AWS 자격증명을 GCP로 페더레이션하는 WIF 풀 (aws_account_id 비면 미생성)
resource "google_iam_workload_identity_pool" "aws_backup" {
  count = local.enable_aws_backup_wif ? 1 : 0

  workload_identity_pool_id = "${var.project}-aws-eks-backup"
  display_name              = "VetCore AWS EKS backup"
  description               = "AWS EKS mysqldump/restore jobs federating into GCP for DR dump bucket access"
}

# AWS 공급자: 지정 계정·역할만 토큰 교환 허용
resource "google_iam_workload_identity_pool_provider" "aws_backup" {
  count = local.enable_aws_backup_wif ? 1 : 0

  workload_identity_pool_id          = google_iam_workload_identity_pool.aws_backup[0].workload_identity_pool_id
  workload_identity_pool_provider_id = "aws-${var.aws_account_id}"
  display_name                       = "AWS ${var.aws_account_id}"
  attribute_mapping = {
    "google.subject"     = "assertion.arn"
    "attribute.aws_role" = "assertion.arn.contains('assumed-role') ? assertion.arn.extract('{account_arn}assumed-role/') + 'assumed-role/' + assertion.arn.extract('assumed-role/{role_name}/') : assertion.arn"
  }
  attribute_condition = "attribute.aws_role == '${local.eks_backup_assumed_role}'"

  aws {
    account_id = var.aws_account_id
  }
}

# 지정 AWS 역할 주체만 백업 SA를 가장하도록 허용
resource "google_service_account_iam_member" "dr_backup_wif" {
  count = local.enable_aws_backup_wif ? 1 : 0

  service_account_id = google_service_account.dr_backup.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.aws_backup[0].name}/attribute.aws_role/${local.eks_backup_assumed_role}"
}

# Secret Manager shells for ESO (write credentials are populated only upon DR promotion per governance 2.2)
# 앱 DB 계정 시크릿 껍데기 (값은 DR 승격 시 입력)
resource "google_secret_manager_secret" "db_app" {
  secret_id = module.naming.names.gcp_secret_db_app
  labels    = module.naming.tier_tags["db"]

  replication {
    auto {}
  }
}

# 메일 계정 시크릿 껍데기
resource "google_secret_manager_secret" "mail" {
  secret_id = module.naming.names.gcp_secret_mail
  labels    = module.naming.tier_tags["db"]

  replication {
    auto {}
  }
}

# 중앙 Grafana 관리자·데이터소스 자격증명 시크릿 껍데기
resource "google_secret_manager_secret" "monitoring_grafana" {
  secret_id = module.naming.names.gcp_secret_monitoring_grafana
  labels    = module.naming.tier_tags["cmn"]

  replication {
    auto {}
  }
}

# ---------- Optional DMS Source Profile & Continuous Migration Job ----------
# (enable_dms) DMS 소스 프로파일: VPN 경유 AWS RDS
resource "google_database_migration_service_connection_profile" "rds_source" {
  count = var.enable_dms ? 1 : 0

  location              = var.gcp_region
  connection_profile_id = module.naming.names.gcp_dms_src_rds
  display_name          = module.naming.names.gcp_dms_src_rds
  labels                = module.naming.tier_tags["db"]

  mysql {
    host     = var.rds_source_host
    port     = var.rds_source_port
    username = var.dms_source_username
    password = var.dms_source_password
  }
}

# (enable_dms) DMS 대상 프로파일: Cloud SQL 대기 인스턴스
resource "google_database_migration_service_connection_profile" "cloudsql_dest" {
  count = var.enable_dms ? 1 : 0

  location              = var.gcp_region
  connection_profile_id = module.naming.names.gcp_dms_dst_sql
  display_name          = module.naming.names.gcp_dms_dst_sql
  labels                = module.naming.tier_tags["db"]

  mysql {
    host         = google_sql_database_instance.this.private_ip_address
    port         = 3306
    cloud_sql_id = google_sql_database_instance.this.name
    username     = "root"
    password     = var.dms_source_password
  }
}

# (enable_dms) RDS → Cloud SQL 연속(CONTINUOUS) 마이그레이션 작업
resource "google_database_migration_service_migration_job" "this" {
  count = var.enable_dms ? 1 : 0

  location         = var.gcp_region
  migration_job_id = module.naming.names.gcp_dms_job
  display_name     = module.naming.names.gcp_dms_job
  type             = "CONTINUOUS"
  source           = google_database_migration_service_connection_profile.rds_source[0].name
  destination      = google_database_migration_service_connection_profile.cloudsql_dest[0].name
  labels           = module.naming.tier_tags["db"]

  vpc_peering_connectivity {
    vpc = data.google_compute_network.this.id
  }
}

# ---------- Cloud Monitoring: DMS Replication Lag Alert ----------
# DMS 복제 지연(seconds_behind_master) 임계치 초과 알림
resource "google_monitoring_alert_policy" "dms_replication_lag" {
  display_name          = module.naming.names.gcp_alert_dms_lag
  combiner              = "OR"
  notification_channels = var.notification_channels
  user_labels           = module.naming.tier_tags["db"]

  conditions {
    display_name = "Cloud SQL DMS replication lag exceeded threshold"

    condition_threshold {
      filter          = "metric.type=\"cloudsql.googleapis.com/database/mysql/replication/seconds_behind_master\" AND resource.type=\"cloudsql_database\" AND resource.labels.database_id=\"${var.gcp_project_id}:${google_sql_database_instance.this.name}\""
      comparison      = "COMPARISON_GT"
      threshold_value = var.dms_lag_threshold_seconds
      duration        = "300s"

      aggregations {
        alignment_period   = "60s"
        per_series_aligner = "ALIGN_MAX"
      }
    }
  }
}
