# VetCore Infrastructure (`core-infra`)

VetCore 최종 프로젝트의 Terraform 저장소입니다. 기존 **17개 독립 루트**를 **4개 루트 + Child Module** 구조로 재편했습니다. 리소스·보안 설정·출력값은 그대로 옮겼고, 루트 사이를 `tfvars`로 넘기던 동일 클라우드 값은 `envs/*-prod/main.tf` 안에서 `module.<name>.<output>`으로 직접 연결합니다.

> **`terraform apply`는 사람만 수동으로 실행합니다.** CI(`plan.yml`, `drift.yml`)와 `Makefile`은 읽기 전용 `plan`만 수행합니다.

## 관리 범위 판단 기준

1. **긴급 장애 대응:** 즉시 수동 변경/원복 → 유지하기로 하면 24시간 내 역반영 PR
2. **클러스터 수명주기(EKS·GKE 생성/업그레이드):** 수동 관리 (최초 콘솔 + 체크리스트, 이후 CloudShell CLI + 전후 `describe` 기록 → `docs/clusters/`)
3. **클러스터 내부 워크로드:** Argo CD · Helm (`gitops` 레포)
4. **DR 전환·재구축·리뷰·감사가 필요한 클라우드 리소스:** Terraform (이 레포, 4개 루트)

- 컨트롤러가 만드는 리소스(LBC의 ALB, GKE의 NEG)는 Terraform이 생성·수정하지 않고 `data` source로 조회만 합니다.
- 시크릿은 **항목(메타데이터)만** Terraform으로 만들고, 값은 콘솔에서 수동 입력하며 클러스터 동기화는 ESO가 담당합니다.

## 디렉토리 구조

```text
infra/
├── .github/
│   ├── pull_request_template.md     # 대상 루트·Phase, destroy/replace 경고, 리뷰어 지정 체크
│   └── workflows/
│       ├── plan.yml                 # PR 정적 검사(fmt·common vars·4루트 validate) + 변경 루트만 안전 plan
│       └── drift.yml                # 수동 드리프트 점검 (4루트 선택, -detailed-exitcode, Slack 알림)
├── .terraform-version               # 팀 공통 Terraform 버전 고정
├── .tflint.hcl
├── Makefile                         # check, validate, plan-aws/plan-gcp (PHASE=1|2), plan-bootstrap-*
├── docs/clusters/{eks.md,gke.md}    # 수동 클러스터 생성 체크리스트 및 CLI 변경 기록
├── tfvars/common.tfvars.example     # 공통 변수 예시 (실제 값은 state 버킷 tfvars/common.tfvars)
├── bootstrap/
│   ├── aws/                         # [Root 1] state S3(버전 관리·use_lockfile·prevent_destroy·force_destroy=false), KMS(prevent_destroy), GitHub OIDC, CI plan 역할
│   └── gcp/                         # [Root 2] state GCS(버전 관리·prevent_destroy·force_destroy=false), 필수 API, WIF 풀·GitHub 공급자, CI plan SA
├── envs/
│   ├── aws-prod/                    # [Root 3] modules/aws/* 9개 호출, backend s3 key = envs/aws-prod/terraform.tfstate
│   └── gcp-prod/                    # [Root 4] modules/gcp/* 6개 호출, backend gcs prefix = envs/gcp-prod
└── modules/
    ├── naming/                      # 네이밍·단축형·공통 태그(AWS)/라벨(GCP)
    ├── aws/
    │   ├── registry/                # ECR(vetcore/web, vetcore/was, IMMUTABLE), 수명주기, CI 푸시 역할
    │   ├── vpc/                     # VPC, 서브넷(internal-elb, karpenter.sh/discovery 태그), NAT, IGW, VGW, 관리 EC2(SSM), DNS Firewall
    │   ├── vpn/                     # CGW, Site-to-Site VPN(2/4 터널), 라우트 전파, TunnelState 알람
    │   ├── edge/                    # Route 53 호스팅 영역(prevent_destroy), origin. ACM, ALB SG(use_vpc_origin_sg)
    │   ├── iam/                     # EKS 클러스터·노드 역할, Karpenter 노드 역할·SQS·EventBridge
    │   ├── pod-identity/            # EKS Pod Identity 역할·연결(lbc/karpenter/eso/db_backup), Karpenter Access Entry  ← Phase 2
    │   ├── db/                      # RDS MySQL 8.4(manage_master_user_password=true, binlog ROW·FULL), Secrets Manager 항목, RDS 알람
    │   ├── cache/                   # ElastiCache Valkey(Redis 호환), engine valkey 8.0, 서브넷·SG, 시크릿 항목
    │   └── traffic/                 # CloudFront·VPC origin, Route 53 페일오버/헬스체크, us-east-1 알람(aws.us_east_1 alias), SNS
    └── gcp/
        ├── registry/                # Artifact Registry, CI 푸시 SA
        ├── vpc/                     # VPC, GKE 서브넷(+보조 대역), PSA, Cloud NAT, 방화벽, 관리 VM
        ├── vpn/                     # HA VPN, Cloud Router(BGP), 2단계 터널, 터널 상태 알람
        ├── iam/                     # GKE 노드 SA, eso·grafana GSA, Workload Identity
        ├── db/                      # Cloud SQL MySQL 8.4, DMS, 지연 알람, Secret Manager 항목, DR 덤프 버킷(prevent_destroy)·AWS WIF·dr-dbbackup GSA
        └── traffic/                 # 외부 LB(default_service ignore_changes), notice/ 정적 페이지 버킷+CDN, Cert Manager, Uptime, GKE NEG(data) ← Phase 2
```

### 루트 vs Child Module

| 구분 | 위치 | 보유 파일 | 직접 `init/plan/apply` |
| :--- | :--- | :--- | :---: |
| 루트(4) | `bootstrap/aws`, `bootstrap/gcp`, `envs/aws-prod`, `envs/gcp-prod` | `backend.tf`, `providers.tf`, `versions.tf`, `.terraform.lock.hcl`, `common_variables.tf`, `variables.tf`, `main.tf`, `outputs.tf`, `terraform.tfvars.example` | O |
| Child Module(16) | `modules/naming`, `modules/aws/*`(9), `modules/gcp/*`(6) | `versions.tf`(`required_providers`만, `provider {}` 블록 없음), `common_variables.tf`, `variables.tf`, `locals.tf`, `main.tf`, `outputs.tf`, `README.md` | X |

- `modules/aws/traffic`은 `us-east-1` 리소스를 위해 `configuration_aliases = [aws.us_east_1]`을 선언하고, `envs/aws-prod`가 `providers = { aws = aws, aws.us_east_1 = aws.us_east_1 }`로 넘깁니다.
- `common_variables.tf`는 루트·모듈 전체에서 바이트 단위로 동일해야 합니다 (`make check-common-vars`).
- `envs/*-prod`의 출력값은 `<모듈명>_<출력명>` 형식으로 모든 모듈 출력을 다시 내보냅니다 (예: `vpn_tunnel_addresses`, `traffic_external_lb_ip`).

### 모듈 간 직접 연결 (기존 루트 간 tfvars 전달 대체)

| 소비 모듈 | 입력 | 공급 |
| :--- | :--- | :--- |
| `aws/vpn` | `vpc_id`, `vpn_gateway_id`, `private_route_table_id`, `sns_topic_arn` | `module.vpc.*`, `module.traffic.sns_alert_topic_arn` |
| `aws/edge` | `vpc_id` | `module.vpc.vpc_id` |
| `aws/db` | `vpc_id`, `private_db_subnet_ids`, `sns_topic_arn` | `module.vpc.*`, `module.traffic.sns_alert_topic_arn` |
| `aws/cache` | `vpc_id`, `private_app_subnet_ids` | `module.vpc.*` |
| `aws/traffic` | `route53_zone_id` (기존 `data "aws_route53_zone"` 이름 조회 대체) | `module.edge.route53_zone_id` |
| `aws/pod-identity` | `karpenter_node_role_arn`, `karpenter_interruption_queue_arn` (기존 이름 기반 `data` 조회 대체) | `module.iam.*` |
| `gcp/vpn` | `vpc_name`, `notification_channels` | `module.vpc.vpc_name`, `module.traffic.notification_channel_ids` |
| `gcp/db` | `vpc_name`, `psa_range_name`, `notification_channels` | `module.vpc.*`, `module.traffic.notification_channel_ids` |

AWS↔GCP 사이 값(VPN 공인 IP·PSK, GCP LB IP, Cert DNS 인증 레코드, PSA CIDR, AWS 계정 ID 등)은 클라우드 간 State 결합을 피하려고 **계속 `tfvars`/`TF_VAR_`로 전달**합니다.

## 왜 4개 루트인가

1. **AWS↔GCP 장애 반경·인증 분리:** 클라우드별로 State·자격 증명을 분리해 AWS 서울 리전 장애 시에도 `envs/gcp-prod`는 AWS 자격 증명이나 AWS State 없이 `plan`/`apply`할 수 있습니다. 한쪽 클라우드 변경 실수가 다른 클라우드 State를 건드리지 않습니다.
2. **클라우드당 1회 apply로 단순화:** 17개 루트를 순서대로 돌며 출력값을 손으로 `tfvars`에 옮기던 과정을, 클라우드당 한 번의 `apply`와 모듈 간 직접 참조로 바꿉니다. Terraform이 의존 그래프로 순서를 정하므로 전달 누락·오타 위험이 줄어듭니다.
3. **bootstrap 격리:** state 버킷·KMS·OIDC/WIF는 다른 모든 루트의 전제이므로 별도 루트로 분리하고 `prevent_destroy = true` + `force_destroy = false`로 보호합니다. `envs/*`를 내려도(`destroy`) state 버킷은 남습니다.
4. **책임 경계는 모듈 단위로 유지:** 담당·부담당은 `modules/<cloud>/<area>` 기준으로 그대로 두고, PR 템플릿에서 변경 모듈과 Phase를 명시합니다.

> 트레이드오프: 클라우드별 State가 하나이므로 같은 클라우드 안에서는 동시에 한 명만 `apply`할 수 있습니다(S3 `use_lockfile` / GCS 잠금). 변경은 PR + plan 요약 리뷰 후 순차 적용합니다.

## 2-Phase 적용 순서 (`enable_cluster_resources`)

EKS·GKE는 Terraform 밖에서 수동으로 만듭니다. 클러스터가 없을 때 클러스터를 조회하는 리소스가 `plan`을 깨지 않도록 `envs/aws-prod`, `envs/gcp-prod`에 `enable_cluster_resources`(기본값 `false`) 토글을 둡니다.

| 루트 | `false` (Phase 1) | `true` (Phase 2) |
| :--- | :--- | :--- |
| `envs/aws-prod` | `module "pod_identity"`는 `count = 0` → `data "aws_eks_cluster"` 조회 없음. VPC·Registry·IAM·DB·Valkey Cache·VPN·Edge·Traffic 기본 리소스 생성 | `module "pod_identity"`(`count = 1`): Pod Identity 역할(`pods.eks.amazonaws.com` 신뢰) + `aws_eks_pod_identity_association`(`lbc`/`karpenter`/`eso`/`db_backup`) + Karpenter Access Entry(`EC2_LINUX`) |
| `envs/gcp-prod` | `module "traffic"`에 `enable_cluster_resources = false` 전달 → GKE NEG `data` 조회·헬스체크·백엔드 서비스 생성 안 함. VPC·Registry·IAM·DB+DMS+DR 백업·VPN·공지 버킷/LB 생성 | `gke_neg_name`이 채워져 있으면 NEG `data` 조회 + 헬스체크 + 백엔드 서비스(`EXTERNAL_MANAGED`) 생성. URL Map `default_service`는 `ignore_changes`라 DR 전환은 여전히 수동 |

```txt
[0] bootstrap/aws -> bootstrap/gcp          (최초 로컬 state로 apply 후 backend 주석 해제, init -migrate-state)
[1] envs/gcp-prod  Phase 1 (enable_cluster_resources=false, enable_tunnels=false)
      -> 출력 vpn_havpn_if0_ip(/if1) 를 aws-prod tfvars 의 gcp_havpn_interface_ips 로 전달
[2] envs/aws-prod  Phase 1 (enable_cluster_resources=false)
      -> 수동: Route 53 NS 위임, origin. ACM 검증 / CI 첫 이미지 푸시 / 시크릿 값 입력·DB 계정 생성
      -> 출력 vpn_tunnel_addresses, vpn_tunnel_psks(sensitive, TF_VAR 로만 전달) 를 gcp-prod 로 전달
[3] envs/gcp-prod  재적용 (enable_tunnels=true: VPN 터널·BGP 연결)
[4] 수동: EKS + MNG, GKE + 노드풀 생성 (docs/clusters/eks.md, gke.md 기록)
[5] envs/aws-prod  Phase 2 (enable_cluster_resources=true)  -> EKS Pod Identity 연결
[6] GitOps(Argo CD) 동기화 -> GKE Ingress 가 NEG 생성 -> gke_neg_name 기입
[7] envs/gcp-prod  Phase 2 (enable_cluster_resources=true)  -> GKE NEG 백엔드 연결, DMS(enable_dms=true) 시작
[8] envs/aws-prod  재적용 (enable_cloudfront / enable_failover_dns / use_vpc_origin_sg=true 등 트래픽 단계)
```

- 로컬 plan: `make plan-aws-phase1`, `make plan-aws-phase2`, `make plan-gcp-phase1`, `make plan-gcp-phase2` (`-var=enable_cluster_resources=...`로 tfvars 값을 덮어씀)
- **클러스터를 내리기 전**에는 tfvars를 `enable_cluster_resources = false`로 되돌리고 `plan`으로 Phase 2 리소스만 제거되는지 확인한 뒤 수동 apply 합니다.

## 팀 피드백 반영 사항 (유지)

- **EKS Pod Identity:** IRSA/OIDC 공급자 대신 `eks-pod-identity-agent` 애드온 + `pods.eks.amazonaws.com` 신뢰 정책 사용. 역할은 `lbc`, `karpenter`, `eso`, `db_backup` 4개이며 `monitoring`/`keda` 역할은 두지 않습니다(Prometheus Agent는 VPN으로 remote_write, KEDA는 CPU/Cron 스케일러만 사용).
- **DR 페일백 백업 (`modules/gcp/db`):** Cloud SQL 덤프 → GCS 덤프 버킷 → AWS RDS 복원. EKS `mysqldump` Job은 `db_backup` Pod Identity 역할 → `modules/gcp/db`의 WIF(AWS 공급자) → `dr-dbbackup` GSA(덤프 버킷 한정 `roles/storage.objectAdmin`) 경로로 접근하고 장기 JSON 키를 쓰지 않습니다. 덤프 버킷은 버전 관리 + 수명주기(기본 14일 보존·이전 버전 7일) + `force_destroy = false` + `prevent_destroy = true`라 `envs/gcp-prod`를 내려도 백업이 남습니다.
- **ElastiCache Valkey(Redis 호환):** `modules/aws/cache`는 엔진 `valkey` 8.0을 사용합니다.
- **RDS 마스터 비밀번호:** `manage_master_user_password = true`(Secrets Manager 관리), 앱 시크릿은 항목(shell)만 생성.
- **공지 페이지:** `modules/gcp/traffic/notice/`(`index.html`, `maintenance.html`, `README.md`) 유지, LB URL Map은 `ignore_changes = [default_service]`.

## EKS 접근 및 드리프트 점검 전제조건

1. **`Private Only` EKS 환경에서의 CloudShell CLI 제약:** AWS CloudShell은 퍼블릭 네트워크에서 실행되므로 `Private Only` EKS API 엔드포인트에 `kubectl`/`eksctl`로 직접 접속할 수 없습니다. `aws eks describe-*`/`update-*` 같은 AWS API 호출은 CloudShell에서 가능하고, `kubectl` 작업은 Bastion/VPN/SSM Session Manager(관리 EC2) 경유로 수행합니다. 최초 생성 시에는 엔드포인트를 임시로 `Public+Private`(허용 CIDR 제한)로 두고, 애드온·Phase 2 적용·Argo CD 설치 후 `Private Only`로 전환합니다(`docs/clusters/eks.md`).
2. **`drift.yml` 실행 전제조건 (클러스터 기동 상태):** state 버킷 tfvars가 `enable_cluster_resources = true`인 상태에서 클러스터(EKS/GKE)가 `destroy`되어 있으면 `envs/aws-prod`(`data "aws_eks_cluster"`)·`envs/gcp-prod`(GKE NEG `data`)의 plan이 실패합니다. 따라서 **`drift.yml`은 클러스터가 기동된 상태에서 실행**하거나, 클러스터를 내린 뒤에는 tfvars를 Phase 1(`false`)로 되돌린 후 실행합니다.

## 모니터링 역할 분담 (Grafana + VictoriaMetrics)

- **중앙 관측(GCP GKE `system` 노드):** VictoriaMetrics + Grafana를 GCP에 두어 AWS 서울 리전 장애 시에도 모니터링이 생존합니다.
- **클러스터 수집:** EKS·GKE의 Prometheus Agent + `mysqld_exporter`가 DR VPN 사설망으로 `remote_write`합니다.
- **클라우드 네이티브 알람:** Route 53 헬스체크(`us-east-1`), ALB 5xx, RDS, AWS/GCP VPN, DMS 지연, GCP DR Uptime Check는 CloudWatch(SNS)·Cloud Monitoring에서 독립 동작합니다.

## tfvars 보관 위치

| 루트 | 공통 | 루트 전용 |
| :--- | :--- | :--- |
| `bootstrap/aws` | `s3://<aws-state-bucket>/tfvars/common.tfvars` | `s3://<aws-state-bucket>/tfvars/bootstrap-aws/terraform.tfvars` |
| `envs/aws-prod` | 〃 | `s3://<aws-state-bucket>/tfvars/aws-prod/terraform.tfvars` |
| `bootstrap/gcp` | `gs://<gcp-state-bucket>/tfvars/common.tfvars` | `gs://<gcp-state-bucket>/tfvars/bootstrap-gcp/terraform.tfvars` |
| `envs/gcp-prod` | 〃 | `gs://<gcp-state-bucket>/tfvars/gcp-prod/terraform.tfvars` |

> [미검증] 기존 17개 루트의 `tfvars/<area>/terraform.tfvars`를 위 경로로 합치는 작업과, 기존 State(`aws/<area>/terraform.tfstate`, `gcp/<area>`)를 새 State로 옮기는 `terraform state mv`/`moved`·`import` 작업은 이 리팩터링에 포함되지 않았습니다. 이미 생성된 리소스가 있다면 첫 apply 전에 반드시 이관 계획을 세우고 plan에서 `create`가 중복으로 잡히지 않는지 확인해야 합니다.

## 공개 레포 보안 및 CI

- `CODEOWNERS`는 두지 않으며 PR 작성자가 부담당(파괴적 변경 시 추가 승인자 포함)을 직접 리뷰어로 지정합니다.
- **`plan.yml`:** `pull_request`(main) 트리거, `pull_request_target` 금지. 정적 검사(`fmt -check`, `check-common-vars`, 4루트 `validate`) 후 변경된 루트만 읽기 전용 역할 + `-lock=false`로 plan 하고, 요약·리소스 주소/동작 목록만 출력합니다(plan Artifact 업로드 금지). 변경 감지 규칙:
  - `envs/aws-prod` ← `envs/aws-prod/**`, `modules/aws/**`, `modules/naming/**`
  - `envs/gcp-prod` ← `envs/gcp-prod/**`, `modules/gcp/**`, `modules/naming/**`
  - `bootstrap/aws`·`bootstrap/gcp` ← 자기 폴더, `modules/naming/**`
- **`drift.yml`:** `workflow_dispatch`로 4개 루트 중 하나를 골라 인프라 내리기 직전/올린 직후 수동 실행, 루트별 `concurrency`. `SLACK_WEBHOOK_URL` 존재 여부는 `if:`가 아니라 `run:` 안에서 검사합니다(`if:`에서 `secrets.*` 사용 금지).

## 로컬 검증 명령 (`terraform apply` 금지)

```sh
make check                 # fmt-check, common_variables 해시 일치, 4루트 validate, tflint
make plan-aws PHASE=1      # envs/aws-prod 읽기 전용 plan (enable_cluster_resources=false)
make plan-gcp PHASE=2      # envs/gcp-prod 읽기 전용 plan (enable_cluster_resources=true)
make clean                 # .terraform/ 정리
```
