# `bootstrap/gcp`

- **담당:** CI/CD / **리뷰(부담당):** 네트워크·DR
- **적용 단계:** 0단계(②) — GCP 프로젝트당 **최초 1회**, 사람이 수동 apply
- **역할:** Terraform 원격 state GCS 버킷, 필수 GCP API 활성화, Workload Identity Federation 풀·GitHub 공급자, 읽기 전용 PR plan SA
- **참고:** 최초 1회는 로컬 state로 생성한 뒤 사람이 `backend.tf` 주석을 해제해 원격 state로 이관합니다.

---

## 1. 루트 개요 & 목적

VetCore의 GCP는 **Pilot Light DR(standby)** 사이트입니다. 이 루트는 `envs/gcp-prod`가 동작하기 위한 토대(state 저장소, API, 키 없는 CI 인증)를 만듭니다.

| 항목 | 내용 |
|---|---|
| 관리 대상 | 필수 API 13종 활성화, state GCS 버킷, WIF 풀 + GitHub OIDC 공급자, 읽기 전용 CI plan 서비스 계정 및 IAM 바인딩 |
| 관리하지 않는 것 | VPC·VPN·Cloud SQL·LB 등 (→ `envs/gcp-prod`) |
| 실행 시점 | 프로젝트 최초 세팅 시 1회 (`bootstrap/aws` 다음 순서) |
| 의존 관계 | 출력 `wif_pool_name`이 `envs/gcp-prod`의 `wif_pool_name` 입력으로 사용됨 |
| 네이밍 | `module.naming`(`cloud = "gcp"`, `dr_role = "standby"`) |

## 2. 파일별 상세 설명

| 파일 | 한 줄 요약 |
|---|---|
| `versions.tf` | Terraform `>= 1.11`, `hashicorp/google ~> 8.0` |
| `backend.tf` | `backend "gcs"` partial 설정 (`prefix = "bootstrap/gcp"`) |
| `providers.tf` | `google` 프로바이더 + `default_labels` |
| `common_variables.tf` | 모든 루트·모듈 공통 변수 7개 (해시 동일 유지) |
| `variables.tf` | 이 루트 전용 입력 5개 (`gcp_project_id` 필수) |
| `locals.tf` | `root_name = "gcp/bootstrap"` |
| `main.tf` | naming 모듈 + API/GCS/WIF/SA 리소스 전부 |
| `outputs.tf` | state 버킷명, WIF 풀/공급자 이름, CI plan SA 이메일 |

> `terraform.tfvars.example`은 값 예시 파일(비-`.tf`). 실제 `terraform.tfvars`는 커밋 금지.

### `versions.tf`
- **내용:** `required_version = ">= 1.11"`, `google ~> 8.0`.
- **왜:** `default_labels` 등 최신 google 프로바이더 기능과 팀 표준 Terraform 버전 고정. AWS 루트와 Terraform 최소 버전을 맞춤.

### `backend.tf`
- **내용:** `backend "gcs" { prefix = "bootstrap/gcp" }`. **`bucket` 미지정.**
- **역할/왜:**
  - **Partial Backend:** 버킷명은 `-backend-config="bucket=<STATE_BUCKET>"`로 주입 (프로젝트·충돌 여부에 따라 이름이 다름).
  - GCS backend는 자체 잠금을 지원하므로 별도 잠금 리소스가 없음.
  - **최초 1회**: 블록 주석 처리 → 로컬 apply → 원복 → `terraform init -migrate-state -backend-config="bucket=<STATE_BUCKET>"`.
  - **거버넌스 3.1:** 신규 프로젝트는 생성 전 조직 정책 `compute.skipDefaultNetworkCreation`을 적용하고, 기존 프로젝트는 Compute API 활성화 직후 `default` VPC·방화벽 규칙을 확인·삭제 (파일 주석에 명시).

### `providers.tf`
- **내용:** `provider "google"` { `project = var.gcp_project_id`, `region = var.gcp_region`, `default_labels = module.naming.default_labels` }.
- **왜:** AWS `default_tags`와 동일하게 공통 라벨 자동 부여.

### `common_variables.tf`
- **내용:** `project`, `env`, `team`, `owner`, `cost_center`, `managed_by`, `lifecycle_tag` (기본값은 `bootstrap/aws`와 동일).
- **왜:** 모든 `common_variables.tf`는 **바이트 동일**해야 하며 `make check-common-vars`가 sha256으로 검증합니다.

### `variables.tf`
| 변수 | 기본값 | 설명 |
|---|---|---|
| `gcp_project_id` | (없음, **필수**) | `TF_VAR_gcp_project_id` 또는 tfvars로 주입, 커밋 금지 → `<GCP_PROJECT_ID>` |
| `gcp_region` | `asia-northeast3` | 서울 리전 |
| `state_bucket_suffix` | `""` | GCS 버킷명 전역 충돌 시 접미사 |
| `github_org` | `bespin-CORE` | WIF `attribute_condition` 대상 조직 |
| `infra_repo_name` | `infra` | 읽기 전용 plan 허용 레포 |

### `locals.tf`
- **내용:** `root_name = "gcp/bootstrap"`. naming 모듈은 `main.tf`에 위치.

### `main.tf`
1. **`module "naming"`** (`cloud="gcp"`, `dr_role="standby"`): `names.tfstate_gcs`, `names.gcp_wif_pool`, `names.gcp_wif_github`, `names.gcp_sa_ci_plan`, `tier_tags["cmn"]`, `default_labels`.
2. **`google_project_service.apis`** (`for_each`): `artifactregistry`, `certificatemanager`, `compute`, `container`, `datamigration`, `iam`, `iamcredentials`, `iap`, `monitoring`, `secretmanager`, `servicenetworking`, `sqladmin`, `sts`.
   - **왜:** `envs/gcp-prod`의 모든 모듈(GAR, GKE, DMS, Cloud SQL, PSA, Cloud Monitoring 등)이 필요로 하는 API를 한 곳에서 선활성화. `disable_on_destroy = false`로 이 루트를 지워도 API가 꺼져 본환경이 깨지지 않게 함. DR 관측은 **Cloud Monitoring만** 사용하므로 `monitoring` API 포함.
3. **`google_storage_bucket.tfstate`**: 균일 버킷 수준 액세스, `public_access_prevention = "enforced"`, 버전 관리, `force_destroy = false`, **`prevent_destroy = true`**, `depends_on` API.
4. **WIF:** `google_iam_workload_identity_pool.github` + `..._provider.github`
   - issuer `https://token.actions.githubusercontent.com`
   - attribute mapping: `google.subject=assertion.sub`, `attribute.repository`, `attribute.ref`, `attribute.actor`
   - **`attribute_condition = "assertion.repository_owner == '<github_org>'"`** — 조직 외 레포 토큰 차단.
   - **왜:** SA 키 파일(장기 자격증명) 없이 GitHub Actions 인증.
5. **CI plan SA:** `google_service_account.ci_plan` → 프로젝트 `roles/viewer` 부여 → `roles/iam.workloadIdentityUser`를 `principalSet://.../attribute.repository/<org>/<infra_repo_name>`에만 부여.
   - **왜:** 거버넌스 1.2·3.5 — CI는 읽기 전용 plan만, 특정 레포만 SA를 가장할 수 있음.

### `outputs.tf`
| 출력 | 용도 |
|---|---|
| `state_bucket_name` | `-backend-config`, Makefile `GCP_STATE_BUCKET` |
| `wif_pool_name` | `envs/gcp-prod`의 `wif_pool_name` (GAR CI push SA 바인딩) |
| `wif_provider_name` | GitHub Actions `google-github-actions/auth`의 `workload_identity_provider` |
| `ci_plan_sa_email` | GitHub Actions `service_account` |

## 3. 실행 흐름 & 주의사항

### 최초 1회
```bash
cd infra/bootstrap/gcp
# 1) backend.tf 의 backend "gcs" 블록 임시 주석 처리
export TF_VAR_gcp_project_id=<GCP_PROJECT_ID>
terraform init
terraform apply -var-file=../../tfvars/common.tfvars -var-file=gcp-common.tfvars -var-file=terraform.tfvars
# 2) default VPC/방화벽 확인·삭제 (거버넌스 3.1)
# 3) 주석 원복 후 이관
terraform init -migrate-state -backend-config="bucket=<STATE_BUCKET>"
gcloud storage cp gcp-common.tfvars gs://<STATE_BUCKET>/tfvars/gcp-common.tfvars
gcloud storage cp terraform.tfvars  gs://<STATE_BUCKET>/tfvars/bootstrap-gcp/terraform.tfvars
```

### 이후 (읽기 전용 plan)
```bash
cd infra && make plan-bootstrap-gcp   # GCP_STATE_BUCKET=<STATE_BUCKET> 로 덮어쓰기 가능
```

### ⚠️ 주의사항
- **`prevent_destroy`**: state 버킷 삭제 불가. 삭제하면 `envs/gcp-prod` state도 함께 사라집니다.
- **API는 끄지 않음**: `disable_on_destroy = false`는 의도된 설정입니다. 바꾸지 마세요.
- **`common_variables.tf` 해시 동기화**: 수정 시 전 파일 동시 수정 + `make check-common-vars`.
- WIF 조건이 `repository_owner` 기반이므로 레포를 다른 조직으로 옮기면 `github_org`를 반드시 갱신.
- `gcp_project_id`, 프로젝트 번호, 버킷명은 문서·커밋에 실값을 넣지 말고 `<GCP_PROJECT_ID>`, `<STATE_BUCKET>` 사용.
