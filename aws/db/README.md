# `aws/db`

- **담당:** 데이터 / **리뷰(부담당):** 앱·GKE
- **적용 단계:** 6단계(⑭)
- **역할:** RDS MySQL 8.4(`manage_master_user_password = true`, `binlog_format = ROW`, `binlog_row_image = FULL`), 파라미터·서브넷 그룹, GCP PSA → RDS SG 3306 규칙, Secrets Manager 항목(`db/app`, `db/repl`, `mail`, `monitoring/remote-write` — 실제 값은 콘솔 입력), RDS CloudWatch 알람
