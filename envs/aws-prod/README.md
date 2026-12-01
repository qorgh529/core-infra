# `envs/aws-prod`

- **적용 단계:** 본환경 — `bootstrap/aws` 완료 후, **2-Phase**(`enable_cluster_resources`)로 사람이 수동 apply
- **역할:** VetCore **Primary(AWS)** 서비스 인프라 전체를 `modules/aws/*` 호출로 조립하는 단일 env 루트

---

## 1. 루트 개요 & 목적

VetCore는 AWS를 운영(Primary), GCP를 Pilot Light DR(standby)로 쓰는 멀티클라우드 구조입니다. 이 루트는 AWS 쪽의 네트워크·VPN·엣지·IAM·DB·캐시·트래픽(CloudFront/Route 53/알림)을 한 state(`envs/aws-prod/terraform.tfstate`)로 관리합니다.

- **EKS 클러스터 자체는 Terraform으로 만들지 않습니다.** 클러스터는 수동 생성하고, 이 루트는 클러스터용 IAM 역할을 먼저 만든 뒤(Phase 1), 클러스터가 존재할 때 Pod Identity·Karpenter 접근 항목을 연결합니다(Phase 2).
- 리소스 정의는 전부 child module에 있고, 이 루트는 **변수 전달과 모듈 간 배선(wiring)**만 담당합니다.

| 호출 모듈 | 경로 | 조건 |
|---|---|---|
| `naming` | `modules/naming` | 항상 |
| `registry` | `modules/aws/registry` | 항상 |
| `vpc` | `modules/aws/vpc` | 항상 |
| `vpn` | `modules/aws/vpn` | `enable_vpn = true` (기본) |
| `edge` | `modules/aws/edge` | 항상 |
| `iam` | `modules/aws/iam` | 항상 |
| `pod_identity` | `modules/aws/pod-identity` | `enable_cluster_resources = true` (Phase 2) |
| `db` | `modules/aws/db` | 항상 |
| `cache` | `modules/aws/cache` | 항상 |
| `traffic` | `modules/aws/traffic` | 항상 (`aws.us_east_1` 별칭 전달) |

## 2. 파일별 상세 설명

| 파일 | 한 줄 요약 |
|---|---|
| `versions.tf` | Terraform `>= 1.11`, `aws ~> 5.80`, `random ~> 3.6` |
| `backend.tf` | `backend "s3"` partial (key `envs/aws-prod/terraform.tfstate`, `use_lockfile`, `encrypt` 생략 → 버킷 기본 SSE-KMS) |
| `providers.tf` | 기본 `aws` + `aws.us_east_1` 별칭 프로바이더 |
| `common_variables.tf` | 공통 변수 7개 (모든 루트·모듈과 해시 동일) |
| `variables.tf` | 모듈 간 배선되지 않는 모든 입력의 합집합 (토글·CIDR·DB·캐시·트래픽 등) |
| `main.tf` | naming + 9개 AWS child module 호출과 배선 |
| `outputs.tf` | 모듈 출력을 `<모듈>_<출력>` 이름으로 재노출 (GCP 루트·K8s 매니페스트 입력용) |

> 이 루트에는 `locals.tf`가 없습니다. `terraform.tfvars.example`(비-`.tf`)은 Phase·CIDR·ASN·도메인·교차 클라우드 입력 예시만 담습니다.

### `versions.tf`
- **내용:** `required_version >= 1.11`, `hashicorp/aws ~> 5.80`, `hashicorp/random ~> 3.6`.
- **왜:** `random`은 child module(DB/캐시 비밀번호 등 생성)에서 쓰이므로 루트에서 버전을 고정합니다. S3 `use_lockfile` 사용을 위해 Terraform 1.11+.

### `backend.tf`
- **내용:** `backend "s3"` { `key = "envs/aws-prod/terraform.tfstate"`, `region = "ap-northeast-2"`, `use_lockfile = true` }, `bucket` 미지정. `encrypt`는 일부러 넣지 않음.
- **왜:** **Partial Backend** — 버킷은 `bootstrap/aws` 출력(`state_bucket_name`)을 `-backend-config="bucket=<STATE_BUCKET>"`로 주입. DynamoDB 없이 S3 네이티브 잠금 사용.
- **`encrypt` 생략 이유:** `kms_key_id` 없이 `encrypt = true`를 넣으면 Terraform이 업로드 시 `AES256` 헤더를 강제해 버킷 기본 SSE-KMS 암호화를 덮어씁니다. 생략하면 S3 버킷 기본 암호화(`bootstrap/aws`가 만든 KMS 키)가 자동 적용됩니다.

### `providers.tf`
- **내용:**
  - 기본 `provider "aws"` (`region = var.aws_region`, `default_tags = module.naming.default_tags`)
  - `provider "aws" { alias = "us_east_1", region = "us-east-1" }` (동일 `default_tags`)
- **왜:** **CloudFront용 ACM 인증서와 Route 53 Health Check의 CloudWatch 지표·알람은 `us-east-1`에만 존재**합니다. 그래서 `module.traffic`에 `providers = { aws = aws, aws.us_east_1 = aws.us_east_1 }`로 별칭을 넘깁니다. 별칭을 지우면 traffic 모듈이 동작하지 않습니다.

### `common_variables.tf`
- **내용:** `project`, `env`, `team`, `owner`, `cost_center`, `managed_by`, `lifecycle_tag`.
- **왜:** 모든 child module이 같은 7개 변수를 받아 태그·이름을 일관되게 만듭니다. **바이트 동일 유지**, `make check-common-vars`로 검증.

### `variables.tf`
"모듈 사이에서 배선되지 않는(=사람이 값을 줘야 하는) 입력"만 모았습니다. 실값은 state 버킷의 tfvars에 있고 커밋하지 않습니다.

| 그룹 | 주요 변수 (기본값) | 비고 |
|---|---|---|
| 2-Phase/토글 | `enable_cluster_resources` (false), `enable_vpn` (true), `enable_mgmt_ec2` (true), `enable_cloudfront` (false), `enable_failover_dns` (false), `enable_alb_5xx_alarm` (false), `use_vpc_origin_sg` (false) | 단계별 전환 스위치 |
| 공통 | `aws_region` (`ap-northeast-2`), `availability_zones` (2a, 2c) | |
| registry | `image_retention_count` (20), `github_org`, `app_repo_name` (`app`) | 앱 레포 CI 이미지 push OIDC |
| vpc | `vpc_cidr`, `public_subnet_cidrs`, `private_app_subnet_cidrs`, `private_db_subnet_cidrs`, `amazon_side_asn` (**필수**), `mgmt_instance_type` (t3.micro), `dns_firewall_blocked_domains` | CIDR은 하드코딩 금지 |
| vpn | `vpn_tunnel_count` (2 또는 4만 허용), `gcp_asn`, `gcp_havpn_interface_ips` (1~2개), `tunnel_inside_cidrs` (2 또는 4개) | validation 블록으로 검증 |
| edge | `domain_name` (**필수**), `vpc_origin_security_group_id` | |
| pod-identity | `eks_cluster_name`, `pod_identity_service_accounts` (lbc/karpenter/eso/db_backup/monitoring/fluent_bit 키 필수, `ns:sa` 형식) | validation으로 6개 키 강제 |
| db | `gcp_psa_cidr`, `eks_cluster_security_group_id`, `rds_engine_version` (8.4.11), `rds_instance_class` (db.t3.small), 스토리지 20/50GiB, `rds_multi_az` (false), `backup_retention_period` (7, **≥1 강제**), `deletion_protection` (true), `skip_final_snapshot` (false), 알람 임계값 3종 | |
| cache | `redis_node_type` (cache.t3.micro), `redis_num_cache_clusters` (1), `redis_engine_version` (Valkey 8.0) | |
| traffic | `internal_alb_arn`, `health_check_path` (`/dr-health`), `primary_lb_dns_name`/`zone_id`, `secondary_lb_ip`, `gcp_cert_dns_auth_record_name/value`, `alert_email_endpoints`, `alb_arn_suffix`, `alb_5xx_threshold` (5) | |

- **왜 이렇게:**
  - `backup_retention_period >= 1`: RDS binlog가 켜져 있어야 GCP DMS 연속 복제가 가능.
  - `rds_engine_version` 명시: 거버넌스 3.1에 따라 자동 마이너 업그레이드를 끄고 버전을 고정.
  - `use_vpc_origin_sg`: 4-1단계에선 CloudFront prefix list, 19단계 재적용 시 VPC Origin SG로 엄격화.

### `main.tf`
| 모듈 | 주요 배선 | 설계 의도 |
|---|---|---|
| `naming` | `cloud="aws"`, `dr_role="primary"` | 이름·`default_tags` 생성 |
| `registry` | `github_org`, `app_repo_name` | ECR(was/web) + 앱 레포 CI push 역할 |
| `vpc` | CIDR·AZ·ASN·관리 EC2·DNS Firewall | VPC, 서브넷 3계층, VGW, SSM 전용 관리 EC2, DR 리허설용 DNS Firewall 룰 그룹(기본 미연결) |
| `vpn` | `vpc_id`, `vpn_gateway_id`, `private_route_table_id` ← vpc / `sns_topic_arn` ← traffic | **`count = var.enable_vpn ? 1 : 0`** — AWS 단독 테스트 시 VPN을 끌 수 있음 |
| `edge` | `vpc_id`, `domain_name`, VPC Origin SG 토글 | Route 53 호스티드 존, origin용 리전 ACM, ALB용 SG |
| `iam` | — | EKS 클러스터/노드 역할, Karpenter 노드 역할·인스턴스 프로파일·중단 처리 SQS |
| `pod_identity` | `karpenter_node_role_arn`, `karpenter_interruption_queue_arn` ← iam | **`count = var.enable_cluster_resources ? 1 : 0`** — `data.aws_eks_cluster` 조회가 필요해 클러스터 생성 전에는 plan이 실패하므로 Phase 2에서만 생성 |
| `db` | `private_db_subnet_ids` ← vpc, `sns_topic_arn` ← traffic | RDS MySQL 8.4, KMS, Secrets Manager(앱/메일/DMS 복제/remote_write), CloudWatch 알람, GCP PSA CIDR→3306 허용(DMS) |
| `cache` | `private_app_subnet_ids` ← vpc | ElastiCache Valkey(Redis 호환) + 접속 정보 Secret |
| `traffic` | `route53_zone_id` ← edge, `providers` 별칭 | CloudFront + VPC Origin(내부 LBC ALB), us-east-1 ACM, Route 53 Health Check·failover 레코드, SNS 알림(리전 + us-east-1), GCP Certificate Manager 검증 CNAME |

- **왜 SNS가 traffic에 있는가:** 알림 토픽을 한 곳(traffic)에서 만들고 vpn·db가 `module.traffic.sns_alert_topic_arn`을 받아 씁니다.

### `outputs.tf`
모든 출력은 `<모듈명>_<원래 출력명>` 규칙입니다.
- **registry:** `registry_repository_urls`, `registry_ci_push_role_arn`
- **vpc:** `vpc_vpc_id`, `vpc_public_subnet_ids`, `vpc_private_app_subnet_ids`, `vpc_private_db_subnet_ids`, `vpc_private_route_table_id`, `vpc_vpn_gateway_id`, `vpc_mgmt_ec2_instance_id`, `vpc_dns_firewall_rule_group_id`
- **vpn:** `vpn_vpn_connection_ids`, `vpn_tunnel_addresses`, `vpn_tunnel_psks` (**`sensitive = true`**) — `enable_vpn = false`면 `[]`
- **edge:** `edge_route53_zone_id`, `edge_route53_name_servers`(등록기관 NS 위임용), `edge_origin_acm_certificate_arn`, `edge_alb_cf_security_group_id`, `edge_alb_r53hc_security_group_id`
- **iam:** `iam_eks_cluster_role_arn`, `iam_eks_node_role_arn`, `iam_karpenter_node_role_arn`, `iam_karpenter_node_instance_profile_name`, `iam_karpenter_interruption_queue_name`, `iam_karpenter_interruption_queue_arn`
- **pod_identity:** `pod_identity_pod_identity_role_arns`, `pod_identity_pod_identity_association_ids`, `pod_identity_karpenter_access_entry_arn`, `pod_identity_monitoring_role_arn`, `pod_identity_fluent_bit_role_arn` — Phase 1에선 `try(..., null)`로 `null`
- **db:** `db_rds_identifier`, `db_rds_endpoint`, `db_rds_address`, `db_rds_port`, `db_rds_security_group_id`, `db_rds_kms_key_arn`, `db_db_app_secret_arn`, `db_mail_secret_arn`, `db_db_repl_secret_arn`, `db_monitoring_remote_write_secret_arn`
- **cache:** `cache_redis_primary_endpoint`, `cache_redis_port`, `cache_redis_security_group_id`, `cache_redis_secret_arn`
- **traffic:** `traffic_cloudfront_acm_certificate_arn`, `traffic_cloudfront_distribution_domain_name`, `traffic_cloudfront_vpc_origin_id`, `traffic_primary_health_check_id`, `traffic_sns_alert_topic_arn`, `traffic_sns_alert_topic_us_east_1_arn`
- **왜:** `vpn_tunnel_addresses`/`vpn_tunnel_psks`는 `envs/gcp-prod`의 `aws_tunnel_addresses`/`aws_tunnel_psks`로, IAM·Pod Identity ARN은 EKS 수동 생성·Helm 값으로 넘어갑니다. 조건부 모듈 출력은 `[]`/`null`로 처리해 Phase 1에서도 `terraform output`이 깨지지 않게 했습니다.

## 3. 실행 흐름 & 주의사항

### 전체 순서 (교차 클라우드)
1. `bootstrap/aws` → `bootstrap/gcp` (계정/프로젝트당 1회)
2. `envs/gcp-prod` Stage 1 (`enable_tunnels = false`) → 출력 `vpn_havpn_if0_ip`(/`if1`) 확보
3. **`envs/aws-prod` Phase 1** (`enable_cluster_resources = false`), `gcp_havpn_interface_ips`에 2의 IP 입력 → `vpn_tunnel_addresses`, `vpn_tunnel_psks` 확보
4. `envs/gcp-prod` Stage 2 (`enable_tunnels = true`, PSK는 `TF_VAR_aws_tunnel_psks`)
5. EKS 클러스터 **수동 생성** (`iam_eks_cluster_role_arn` 등 사용)
6. **`envs/aws-prod` Phase 2** (`enable_cluster_resources = true`) → Pod Identity, Karpenter access entry
7. 이후 단계에서 `enable_cloudfront`, `enable_failover_dns`, `use_vpc_origin_sg` 등을 순차 전환

### 명령
```bash
cd infra
make plan-aws PHASE=1     # = plan-aws-phase1 → -var=enable_cluster_resources=false
make plan-aws PHASE=2     # = plan-aws-phase2 → -var=enable_cluster_resources=true

# apply(수동)
cd envs/aws-prod
terraform init -backend-config="bucket=<STATE_BUCKET>"
aws s3 cp s3://<STATE_BUCKET>/tfvars/aws-common.tfvars ./aws-common.tfvars
aws s3 cp s3://<STATE_BUCKET>/tfvars/aws-prod/terraform.tfvars ./terraform.tfvars
terraform plan -out=plan.tfplan \
  -var-file=../../tfvars/common.tfvars -var-file=aws-common.tfvars -var-file=terraform.tfvars \
  -var=enable_cluster_resources=false
terraform apply plan.tfplan
rm -f aws-common.tfvars terraform.tfvars plan.tfplan
```

### ⚠️ 주의사항
- **Phase 토글을 되돌리지 마세요:** 운영 중 `enable_cluster_resources = false`로 plan하면 Pod Identity·Karpenter access entry가 **destroy** 대상이 됩니다. Makefile `PHASE` 기본값은 1이므로 Phase 2 이후에는 반드시 `PHASE=2`.
- **`enable_vpn = false`**는 VPN 연결과 터널 전부를 삭제합니다(DR 복제 끊김). AWS 단독 테스트 용도로만.
- **RDS 보호:** `deletion_protection = true`, `skip_final_snapshot = false`를 운영에서 바꾸지 마세요.
- **민감 출력:** `vpn_tunnel_psks`는 `terraform output -json`으로만 꺼내 `TF_VAR`로 전달하고 파일·채팅·커밋에 남기지 마세요.
- **`us_east_1` 별칭** 삭제 금지 (CloudFront ACM·Route 53 HC 알람).
- **`common_variables.tf` 해시 동기화** (`make check-common-vars`).
- 실제 도메인·계정 ID·이메일은 tfvars(버킷)에만. 문서에는 `<DOMAIN>`, `<AWS_ACCOUNT_ID>` 사용.
