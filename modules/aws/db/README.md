# `modules/aws/db`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 데이터 / **리뷰(부담당):** 앱·GKE
- **적용 단계:** 6단계(⑭)
- **역할:** RDS MySQL 8.4(`manage_master_user_password = true`, `binlog_format = ROW`, `binlog_row_image = FULL`), 파라미터·서브넷 그룹, GCP PSA → RDS SG 3306 규칙, Secrets Manager 항목(`db/app`, `db/repl`, `mail`, `monitoring/remote-write` — 실제 값은 콘솔 입력), RDS CloudWatch 알람

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | root_name 로컬 (naming은 main.tf) |
| `main.tf` | KMS 키, RDS MySQL 8.4, 파라미터·서브넷 그룹, RDS SG(GCP PSA·EKS → 3306), 시크릿 껍데기 4종, 덤프 IAM 역할, CloudWatch 알람 3종 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- 마스터 비밀번호는 `manage_master_user_password`로 Secrets Manager가 관리해 state에 평문이 남지 않습니다.
- apply 후 런북: binlog 보존 시간 설정, 최소 권한 DMS 복제 계정 생성 (거버넌스 3.1).
