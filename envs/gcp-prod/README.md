# `envs/gcp-prod`

- **적용 단계:** 본환경 — `bootstrap/gcp` 완료 후, VPN 2-Stage(`enable_tunnels`) + 클러스터 2-Phase(`enable_cluster_resources`)로 사람이 수동 apply
- **역할:** VetCore **Pilot Light DR(GCP)** 인프라 전체를 `modules/gcp/*` 호출로 조립하는 단일 env 루트

---

## 1. 루트 개요 & 목적

GCP는 평시에는 최소 비용으로 "불씨"만 유지하다가 AWS 장애 시 승격되는 **Pilot Light DR(standby)** 사이트입니다.

- 평시 유지: VPC/PSA, HA VPN(AWS와 BGP), Cloud SQL(DMS로 AWS RDS 복제 대상), DB 덤프 버킷, 점검 공지 페이지용 외부 LB, Artifact Registry, Workload Identity용 SA.
- 관리 VM은 기본 `TERMINATED` 상태로 생성해 비용 최소화.
- **관측은 Cloud Monitoring만 사용**합니다(알림 채널, 업타임 체크, DMS 지연·VPN 알람). 별도 모니터링 스택을 GCP에 두지 않습니다.
- **GKE 클러스터와 NEG는 Terraform이 만들지 않습니다.** 수동 생성된 GKE Ingress NEG를 Phase 2에서 data source로 조회해 LB 백엔드에 붙입니다.

| 호출 모듈 | 경로 | 비고 |
|---|---|---|
| `naming` | `modules/naming` | `cloud="gcp"`, `dr_role="standby"` |
| `registry` | `modules/gcp/registry` | Artifact Registry + 앱 레포 CI push SA(WIF) |
| `vpc` | `modules/gcp/vpc` | VPC, 앱 서브넷(+GKE 보조 범위), PSA 범위, 관리 VM |
| `vpn` | `modules/gcp/vpn` | HA VPN GW, Cloud Router, (Stage 2) 터널/BGP |
| `iam` | `modules/gcp/iam` | GKE 노드 SA, ESO·Grafana SA + Workload Identity 바인딩 |
| `db` | `modules/gcp/db` | Cloud SQL, DMS, 덤프 버킷, Secret Manager, AWS→GCP 백업용 WIF |
| `traffic` | `modules/gcp/traffic` | 외부 LB/IP, 공지 버킷, Certificate Manager, 알림 채널, 업타임 체크 |

(`modules/gcp/gke`, `modules/gcp/platform`은 README만 있고 이 루트에서 호출하지 않습니다.)

## 2. 파일별 상세 설명

| 파일 | 한 줄 요약 |
|---|---|
| `versions.tf` | Terraform `>= 1.11`, `google ~> 8.0` |
| `backend.tf` | `backend "gcs"` partial (`prefix = "envs/gcp-prod"`) |
| `providers.tf` | `google` 프로바이더 + `default_labels` |
| `common_variables.tf` | 공통 변수 7개 (모든 루트·모듈과 해시 동일) |
| `variables.tf` | 모듈 간 배선되지 않는 모든 입력의 합집합 |
| `main.tf` | naming + 6개 GCP child module 호출과 배선 |
| `outputs.tf` | 모듈 출력을 `<모듈>_<출력>` 이름으로 재노출 (AWS 루트 입력용 포함) |

> 이 루트에는 `locals.tf`가 없습니다. `terraform.tfvars.example`(비-`.tf`)은 CIDR·ASN·WIF 풀 이름 형식·Stage 토글 예시만 담습니다.

### `versions.tf`
- **내용:** `required_version >= 1.11`, `hashicorp/google ~> 8.0`.
- **왜:** bootstrap/gcp와 동일 버전 정책. 프로바이더 메이저 변경 방지.

### `backend.tf`
- **내용:** `backend "gcs" { prefix = "envs/gcp-prod" }`, `bucket` 미지정.
- **왜:** **Partial Backend** — `bootstrap/gcp`의 `state_bucket_name`을 `-backend-config="bucket=<STATE_BUCKET>"`로 주입. GCS 자체 잠금 사용.

### `providers.tf`
- **내용:** `provider "google"` { `project = var.gcp_project_id`, `region = var.gcp_region`, `default_labels = module.naming.default_labels` }.
- **왜:** 공통 라벨 자동 부여. 단일 리전(서울)만 쓰므로 별칭 프로바이더 없음.

### `common_variables.tf`
- **내용:** `project`, `env`, `team`, `owner`, `cost_center`, `managed_by`, `lifecycle_tag`.
- **왜:** **바이트 동일 유지**, `make check-common-vars`로 검증.

### `variables.tf`
| 그룹 | 주요 변수 (기본값) | 비고 |
|---|---|---|
| 토글 | `enable_cluster_resources` (false), `enable_tunnels` (false), `enable_mgmt_vm` (true), `enable_workload_identity_bindings` (true), `enable_dms` (false), `enable_https_cert` (false), `enable_uptime_check` (false) | 단계별 스위치 |
| 공통 | `gcp_project_id` (**필수**), `gcp_region` (`asia-northeast3`), `gcp_zone` (`asia-northeast3-a`) | |
| registry | `wif_pool_name` (**필수**, bootstrap/gcp 출력), `github_org`, `app_repo_name` (`app`), `keep_image_count` (20) | |
| vpc | `app_subnet_cidr`, `gke_pods_cidr`, `gke_services_cidr`, `psa_cidr` (**필수**), `mgmt_vm_machine_type` (e2-micro), `mgmt_vm_desired_status` (`TERMINATED`) | |
| vpn | `gcp_asn`, `aws_asn` (**필수**), `vpn_tunnel_count` (2), `tunnel_inside_cidrs`, `aws_tunnel_addresses`, `aws_tunnel_psks` (**sensitive**) | Stage 2 입력은 aws-prod 출력 |
| iam | `eso_k8s_subject` (`external-secrets/external-secrets`), `grafana_k8s_subject` (`monitoring/grafana`) | |
| db | `cloudsql_tier` (db-custom-1-3840), `cloudsql_disk_size_gb` (20), `deletion_protection` (true), `dump_bucket_suffix`, `rds_source_host`/`port` (3306), `dms_source_username` (`dms_repl`), `dms_source_password` (**sensitive**), `dms_lag_threshold_seconds` (300), `dump_retention_days` (14), `dump_noncurrent_retention_days` (7), `aws_account_id` (`""` → 백업 WIF 비활성), `eks_backup_role_name` | |
| traffic | `notice_bucket_suffix`, `domain_name`, `gke_neg_name` (조회 전용), `alert_email_addresses`, `uptime_check_host`, `uptime_check_path` (`/`) | |

- **왜:** 비밀값(`aws_tunnel_psks`, `dms_source_password`)은 `sensitive = true`이며 tfvars가 아닌 `TF_VAR_*`로만 전달합니다. `aws_account_id`가 비어 있으면 AWS EKS 백업 Job용 WIF 풀/공급자를 만들지 않습니다.

### `main.tf`
| 모듈 | 주요 배선 | 설계 의도 |
|---|---|---|
| `naming` | `dr_role="standby"` | DR 역할이 이름·라벨에 반영 |
| `registry` | `wif_pool_name`, `github_org`, `app_repo_name` | 앱 레포 CI가 키 없이 GAR에 push |
| `vpc` | CIDR·zone·관리 VM | PSA 범위는 Cloud SQL Private IP 및 AWS→GCP DMS 경로용 |
| `vpn` | `vpc_name` ← vpc, `notification_channels` ← traffic | **2-Stage:** Stage 1(`enable_tunnels=false`)은 HA VPN GW·Router만 → 공인 IP를 AWS에 전달 / Stage 2(`true`)는 AWS 터널 주소·PSK로 터널·BGP 생성 |
| `iam` | `enable_workload_identity_bindings`, K8s subject | GKE 워크로드가 키 없이 Secret Manager·Monitoring 접근 |
| `db` | `vpc_name`, `psa_range_name` ← vpc, `notification_channels` ← traffic | Cloud SQL + DMS(RDS→Cloud SQL 연속 복제), 지연 알람, 덤프 버킷 수명주기, Secret Manager, AWS 백업 WIF |
| `traffic` | `enable_cluster_resources`, `gke_neg_name` | 외부 LB 고정 IP + 공지 버킷(장애 시 공지 페이지), Certificate Manager DNS 인증, 이메일 알림 채널, DR 업타임 체크. Phase 2에서 `enable_cluster_resources && gke_neg_name != ""`일 때만 GKE NEG를 백엔드로 연결 |

- **왜 알림 채널이 traffic에 있는가:** Cloud Monitoring 알림 채널을 한 곳에서 만들고 vpn·db가 `module.traffic.notification_channel_ids`를 공유합니다.

### `outputs.tf`
- **registry:** `registry_repository_url`, `registry_ci_push_sa_email`
- **vpc:** `vpc_vpc_name`, `vpc_vpc_id`, `vpc_app_subnet_name`, `vpc_psa_range_name`, `vpc_mgmt_vm_name`
- **vpn:** `vpn_havpn_if0_ip`, `vpn_havpn_if1_ip` (→ aws-prod `gcp_havpn_interface_ips`), `vpn_vpn_router_name`
- **iam:** `iam_gke_node_sa_email`, `iam_eso_sa_email`, `iam_grafana_sa_email`
- **db:** `db_cloudsql_instance_name`, `db_cloudsql_private_ip`, `db_dump_bucket_name`, `db_db_app_secret_id`, `db_mail_secret_id`, `db_monitoring_grafana_secret_id`, `db_dr_backup_service_account_email`, `db_aws_backup_wif_provider_name`
- **traffic:** `traffic_external_lb_ip` (→ aws-prod `secondary_lb_ip`), `traffic_notice_bucket_name`, `traffic_url_map_name`, `traffic_cert_dns_auth_record` (→ aws-prod `gcp_cert_dns_auth_record_name/value`), `traffic_notification_channel_ids`, `traffic_dr_uptime_check_id`

## 3. 실행 흐름 & 주의사항

### 순서 (aws-prod와 교차)
1. `bootstrap/gcp` 완료, `wif_pool_name` 확보
2. **Stage 1 / Phase 1:** `enable_tunnels = false`, `enable_cluster_resources = false` → `vpn_havpn_if0_ip` 등 출력
3. `envs/aws-prod` Phase 1 apply → `vpn_tunnel_addresses`, `vpn_tunnel_psks`
4. **Stage 2:** `enable_tunnels = true`, `aws_tunnel_addresses`, `tunnel_inside_cidrs` 입력, `export TF_VAR_aws_tunnel_psks='[...]'`
5. DMS 준비 후 `enable_dms = true`, `rds_source_host`, `export TF_VAR_dms_source_password=...`
6. GKE 수동 생성 + Ingress NEG 생성 → `gke_neg_name` 입력 후 **Phase 2** (`enable_cluster_resources = true`)
7. 인증서 CNAME을 aws-prod에 넘기고 `enable_https_cert`, `enable_uptime_check` 전환

### 명령
```bash
cd infra
make plan-gcp PHASE=1        # -var=enable_cluster_resources=false
make plan-gcp PHASE=2        # -var=enable_cluster_resources=true

# apply(수동)
cd envs/gcp-prod
terraform init -backend-config="bucket=<STATE_BUCKET>"
gcloud storage cp gs://<STATE_BUCKET>/tfvars/gcp-common.tfvars ./gcp-common.tfvars
gcloud storage cp gs://<STATE_BUCKET>/tfvars/gcp-prod/terraform.tfvars ./terraform.tfvars
terraform plan -out=plan.tfplan \
  -var-file=../../tfvars/common.tfvars -var-file=gcp-common.tfvars -var-file=terraform.tfvars \
  -var=enable_cluster_resources=false
terraform apply plan.tfplan
rm -f gcp-common.tfvars terraform.tfvars plan.tfplan
```

### ⚠️ 주의사항
- **토글 역전 주의:** Stage 2 이후 `enable_tunnels = false`로 apply하면 VPN 터널이 삭제되어 DMS 복제가 끊깁니다. Phase 2 이후 `PHASE=1`로 plan하면 LB 백엔드 연결이 제거 대상이 됩니다.
- **`gke_neg_name`은 조회 전용**: NEG는 GKE가 관리합니다. Terraform으로 만들거나 지우지 마세요.
- **Cloud SQL `deletion_protection = true`** 유지.
- **비밀값**(`aws_tunnel_psks`, `dms_source_password`)은 `TF_VAR_*`로만. tfvars·커밋·로그 금지.
- **Cloud Monitoring 전용 원칙**: GCP 쪽 알람은 `module.traffic` 알림 채널 기반으로만 추가.
- **`common_variables.tf` 해시 동기화** (`make check-common-vars`).
- 프로젝트 ID·번호·도메인·이메일은 문서에 실값 대신 `<GCP_PROJECT_ID>`, `<DOMAIN>` 사용.
