# `modules/aws/db`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 데이터 / **리뷰(부담당):** 앱·GKE
- **적용 단계:** 6단계(⑭)
- **역할:** RDS MySQL 8.4(`manage_master_user_password = true`, `binlog_format = ROW`, `binlog_row_image = FULL`), 파라미터·서브넷 그룹, GCP PSA → RDS SG 3306 규칙, Secrets Manager 항목(`db/app`, `db/repl`, `mail`, `monitoring/remote-write` — 실제 값은 콘솔 입력), RDS CloudWatch 알람
