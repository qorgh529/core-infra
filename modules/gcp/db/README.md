# `modules/gcp/db`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 데이터 / **리뷰(부담당):** 앱·GKE
- **적용 단계:** 6단계(⑭)
- **역할:** Cloud SQL MySQL 8.4(비어 있는 대기 인스턴스), DMS 연결 프로필·작업, DR 페일백 덤프 GCS 버킷(버전 관리·수명주기·`prevent_destroy`), AWS EKS `mysqldump` 백업용 WIF 풀·AWS 공급자·백업 SA(`roles/storage.objectAdmin`, 버킷 한정), DMS 복제 지연 알람, Secret Manager 항목(`db-app`, `mail`, `monitoring-grafana` — 실제 값은 콘솔 입력)
- **DR 페일백:** Cloud SQL 덤프 → GCS 덤프 버킷 → AWS RDS 복원. AWS EKS의 `mysqldump` CronJob/복원 Job은 `modules/aws/pod-identity`의 `db_backup` 역할 자격 증명으로 WIF를 통해 백업 SA를 가장합니다(JSON 키 미사용). `aws_account_id`가 비어 있으면 WIF 풀/공급자는 생성되지 않습니다.
- **주의:** 덤프 버킷은 `prevent_destroy = true`이므로 이 루트를 `destroy`하려면 버킷을 state에서 제외(`terraform state rm`)하거나 의도적으로 해제해야 합니다.

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | root_name 로컬 (naming은 main.tf) |
| `main.tf` | Cloud SQL 대기 인스턴스, 덤프 GCS 버킷, DR 백업 SA·WIF(AWS 공급자), Secret Manager 껍데기 3종, DMS 프로필·작업(선택), 복제 지연 알림 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- DMS가 인스턴스를 replica로 강등한 뒤에는 복제가 끝날 때까지 이 루트를 다시 apply하지 마세요.
- 덤프 버킷은 `prevent_destroy`라 destroy하려면 의도적으로 해제해야 합니다.
