# Terraform (/infra) v0.5

> VetCore Infrastructure (core-infra). v0.4 변경: EKS/GKE 클러스터와 플랫폼 애드온(Argo CD·ESO·LBC·KEDA·Karpenter·Prometheus·mysqld_exporter·Grafana)을 Terraform으로 생성하도록 결정(11/28, 류강사님 피드백 — 모듈은 구현 예정), 앱(web·was)은 gitops 레포 + Argo CD로 배포, 모니터링 v4 확정안, Terraform 운영 프로세스 추가.

VetCore 최종 프로젝트의 Terraform 저장소입니다. 기존 **17개 독립 루트**를 **4개 루트 + Child Module** 구조로 재편했습니다. 리소스·보안 설정·출력값은 그대로 옮겼고, 루트 사이를 `tfvars`로 넘기던 동일 클라우드 값은 `envs/*-prod/main.tf` 안에서 `module.<name>.<output>`으로 직접 연결합니다.

> **`terraform apply`는 사람만 수동으로 실행합니다.** CI(`plan.yml`, `drift.yml`)와 `Makefile`은 읽기 전용 `plan`만 수행합니다.

## 관리 범위 판단 기준

1. **긴급 장애 대응:** 즉시 수동 변경/원복 → 유지하기로 하면 24시간 내 역반영 PR
2. **클러스터와 플랫폼 애드온: Terraform — EKS + ng-system MNG + 관리형 애드온(modules/aws/eks), GKE + system·app 노드풀(modules/gcp/gke), Helm 릴리스 Argo CD·ESO·LBC·KEDA·Karpenter·Prometheus·mysqld_exporter·Grafana(modules/aws/platform) / Argo CD·ESO·KEDA(modules/gcp/platform) — 류강사님 피드백 반영 (11/28 금 결정)**
3. 앱 워크로드와 앱별 설정: gitops 레포 + Argo CD — ECR·Artifact Registry에 올라온 web·was 이미지 배포(Deployment), 앱 노드용 Karpenter NodePool/EC2NodeClass/Disruption Budget, PDB, KEDA ScaledObject(웹 요청 수 / WAS CPU), Ingress(ALB 드레이닝, GKE NEG), ESO ExternalSecret, Prometheus 수집 대상·Grafana 대시보드/알림 규칙
4. **DR 전환·재구축·리뷰·감사가 필요한 클라우드 리소스:** Terraform (이 레포, 4개 루트)

### Terraform (`infra`) vs GitOps (`gitops`) 책임 경계


| 대상        | Terraform (`infra`)                                                                                                                       | GitOps (`gitops` + Argo CD)                                 |
| --------- | ----------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| 클러스터·플랫폼  | EKS 클러스터·관리형 애드온, GKE 클러스터, 플랫폼 Helm 릴리스(EKS: Argo CD·ESO·LBC·KEDA·Karpenter·Prometheus·mysqld\_exporter·Grafana / GKE: Argo CD·ESO·KEDA) | —                                                           |
| 고정 시스템 노드 | `ng-system MNG, GKE system 노드풀·app 노드풀(평시 0대, DR 시 오토스케일러)`                                                                               | —                                                           |
| 동적 노드     | Karpenter 노드 역할·SQS·EventBridge (`modules/aws/iam`)                                                                                       | Karpenter `NodePool`·`EC2NodeClass`·Disruption Budget       |
| 권한        | Pod Identity 역할·연결, GKE Workload Identity GSA                                                                                             | ServiceAccount                                              |
| 시크릿       | Secrets Manager / Secret Manager 항목(값 제외, RDS 마스터 비밀번호는 RDS 관리형 시크릿)                                                                      | ESO `ExternalSecret`                                        |
| 트래픽       | Route 53, CloudFront, GCP 외부 LB, NEG `data` 조회                                                                                            | Ingress(ALB 생성·드레이닝 설정), GKE Ingress(NEG 생성)                |
| 스케일링·가용성  | KEDA 설치(Helm, modules/\*/platform)                                                                                                        | KEDA ScaledObject(웹 요청 수 / WAS CPU), PDB                    |
| 워크로드·관측   | Prometheus·mysqld\_exporter·Grafana 설치(Helm, modules/aws/platform)                                                                        | 앱 Deployment(web·was, ECR/AR 이미지), 수집 대상·Grafana 대시보드/알림 규칙 |


- 컨트롤러가 만드는 리소스(LBC의 ALB, GKE의 NEG)는 Terraform이 생성·수정하지 않고 `data` source로 조회만 합니다.
- 원칙: 시크릿 값은 Terraform 코드·tfvars·State 어디에도 두지 않습니다. Terraform은 항목(메타데이터)만 만들고, 값은 apply 후 콘솔에서 수동 입력하며, 클러스터 동기화는 ESO가 담당합니다. ① RDS 마스터 비밀번호: manage_master_user_password=true로 RDS가 직접 만들고 보관하는 관리형 시크릿을 쓰며, Terraform은 같은 용도의 항목을 따로 만들지 않습니다(앱 DB 계정 항목만 생성). ② Valkey AUTH 토큰: auth_token 인수를 쓰지 않고 transit 암호화만 켜서 생성한 뒤, AWS CLI modify-replication-group의 auth-token 옵션으로 토큰을 설정하고 같은 값을 Secrets Manager 항목에 수동 입력합니다. ③ Cloud SQL 사용자: Terraform으로 만들지 않고 수동 생성 후 Secret Manager에 입력합니다. ④ 예외: VPN PSK는 AWS가 생성해 State에 sensitive로 남으므로 State 버킷 접근 통제(KMS·IAM)로 보호합니다.

## 디렉토리 구조

```
infra/
├── .github/
│   ├── pull_request_template.md     # 대상 루트·Phase, destroy/replace 경고, 리뷰어 지정 체크
│   └── workflows/
│       ├── plan.yml                 # PR 정적 검사(fmt·common vars·4루트 validate) + 변경 루트만 안전 plan
│       └── drift.yml                # 수동 드리프트 점검 (4루트 선택, -detailed-exitcode, Slack 알림)
├── .terraform-version               # 팀 공통 Terraform 버전 고정
├── .tflint.hcl
├── Makefile                         # check, validate, plan-aws/plan-gcp (PHASE=1|2), plan-bootstrap-*
├── docs/clusters/{eks.md,gke.md}    # 클러스터 사양·접근 체크리스트 (생성은 Terraform eks·gke·platform 모듈, 구현 전까지 CLI 절차 기록)
├── tfvars/common.tfvars.example     # 두 클라우드 공통·공개 가능 값 예시 (실제 값은 레포 tfvars/common.tfvars, 클라우드별 값은 state 버킷 aws-common/gcp-common)
├── bootstrap/
│   ├── aws/                         # [Root 1] state S3(버전 관리·use_lockfile·prevent_destroy·force_destroy=false), KMS(prevent_destroy), GitHub OIDC, CI plan 역할
│   └── gcp/                         # [Root 2] state GCS(버전 관리·prevent_destroy·force_destroy=false), 필수 API, WIF 풀·GitHub 공급자, CI plan SA
├── envs/
│   ├── aws-prod/                    # [Root 3] modules/aws/* 11개 호출, backend s3 key = envs/aws-prod/terraform.tfstate
│   └── gcp-prod/                    # [Root 4] modules/gcp/* 8개 호출, backend gcs prefix = envs/gcp-prod
└── modules/
    ├── naming/                      # 네이밍·단축형·공통 태그(AWS)/라벨(GCP)
    ├── aws/
    │   ├── registry/                # ECR(vetcore/web, vetcore/was, IMMUTABLE), 수명주기, CI 푸시 역할
    │   ├── vpc/                     # VPC, 서브넷(internal-elb, karpenter.sh/discovery 태그), NAT, IGW, VGW, 관리 EC2(SSM), DNS Firewall
    │   ├── vpn/                     # CGW, Site-to-Site VPN(2/4 터널), 라우트 전파, TunnelState 알람
    │   ├── edge/                    # Route 53 호스팅 영역(prevent_destroy), origin. ACM, ALB SG(use_vpc_origin_sg)
    │   ├── iam/                     # EKS 클러스터·노드 역할, Karpenter 노드 역할·SQS·EventBridge
    │   ├── eks/                     # EKS 클러스터, ng-system MNG(m6i.large, AL2023, 2a/2c, node-role=system taint), 관리형 애드온 — 현하님 담당  [구현 예정]
    │   ├── platform/                # Helm: Argo CD·ESO·LBC·KEDA·Karpenter·Prometheus·mysqld_exporter·Grafana (ng-system 노드 배치)  [구현 예정]
    │   ├── pod-identity/            # EKS Pod Identity 역할·연결(lbc/karpenter/eso/db_backup/monitoring/fluent_bit 6개), Karpenter Access Entry  ← Phase 2
    │   ├── db/                      # RDS MySQL 8.4(manage_master_user_password=true, binlog ROW·FULL), Secrets Manager 항목, RDS 알람
    │   ├── cache/                   # ElastiCache Valkey(Redis 호환), engine valkey 8.0, 서브넷·SG, 시크릿 항목
    │   └── traffic/                 # CloudFront·VPC origin, Route 53 페일오버/헬스체크, us-east-1 알람(aws.us_east_1 alias), SNS
    └── gcp/
        ├── registry/                # Artifact Registry, CI 푸시 SA
        ├── vpc/                     # VPC, GKE 서브넷(+보조 대역), PSA, Cloud NAT, 방화벽, 관리 VM
        ├── vpn/                     # HA VPN, Cloud Router(BGP), 2단계 터널, 터널 상태 알람
        ├── iam/                     # GKE 노드 SA, eso GSA, Workload Identity
        ├── gke/                     # GKE 클러스터, system 노드풀(Argo CD·ESO·KEDA), app 노드풀(평시 0대, DR 시 오토스케일러)  [구현 예정]
        ├── platform/                # Helm: Argo CD·ESO·KEDA (system 노드풀 배치)  [구현 예정]
        ├── db/                      # Cloud SQL MySQL 8.4, DMS(enable_dms, VPN 연결 후 생성), 지연 알람, Secret Manager 항목, DR 덤프 버킷(prevent_destroy)·AWS WIF·dr-dbbackup GSA
        └── traffic/                 # 외부 LB(default_service ignore_changes), notice/ 정적 페이지 버킷+CDN, Cert Manager, Uptime, GKE NEG(data) ← Phase 2

```

### 루트 vs Child Module


| 구분               | 위치                                                                 | 보유 파일                                                                                                                                                                                                                                                                                                                 | 직접 `init/plan/apply` |
| ---------------- | ------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------- |
| 루트(4)            | `bootstrap/aws`, `bootstrap/gcp`, `envs/aws-prod`, `envs/gcp-prod` | `backend.tf`, `providers.tf`, `versions.tf`, `.terraform.lock.hcl`, `common_variables.tf`, `variables.tf`, `main.tf`, `outputs.tf`, `terraform.tfvars.example` | O                    |
| Child Module(20) | `modules/naming`, `modules/aws/*(11), modules/gcp/*(8)`            | `versions.tf`(`required_providers`만, `provider {}` 블록 없음), `common_variables.tf`, `variables.tf`, `locals.tf`, `main.tf`, `outputs.tf`, `README.md`                | X                    |


- `modules/aws/traffic`은 `us-east-1` 리소스를 위해 `configuration_aliases = [aws.us_east_1]`을 선언하고, `envs/aws-prod`가 `providers = { aws = aws, aws.us_east_1 = aws.us_east_1 }`로 넘깁니다.
- `common_variables.tf`는 루트·모듈 전체에서 바이트 단위로 동일해야 합니다 (`make check-common-vars`).
- `envs/*-prod`의 출력값은 `<모듈명>_<출력명>` 형식으로 모든 모듈 출력을 다시 내보냅니다 (예: `vpn_tunnel_addresses`, `traffic_external_lb_ip`).

### 폴더별 담당 · 리뷰(부담당)

위 4개 루트와 20개 Child Module의 메인 담당과 서브(리뷰) 담당입니다. 메인 담당이 변경을 작성하고, 서브 담당이 PR을 리뷰합니다. `[구현 예정]` 모듈은 아직 코드가 없으며 담당만 먼저 정합니다.

| 구분 | 경로 | 메인 담당 | 서브(리뷰) 담당 | 주요 리소스 / 역할 |
| :--- | :--- | :--- | :--- | :--- |
| **Root (AWS)** | `bootstrap/aws` | CI/CD | 네트워크·DR | state S3(`use_lockfile`·버전관리·`prevent_destroy`), KMS(`prevent_destroy`), GitHub OIDC, CI plan 역할 |
| **Root (GCP)** | `bootstrap/gcp` | CI/CD | 네트워크·DR | state GCS(버전관리·`prevent_destroy`), 필수 API, WIF 풀·GitHub 공급자, CI plan SA |
| **Root (AWS)** | `envs/aws-prod` | CI/CD | 변경 모듈 담당 | `modules/aws/*` 호출·출력 연결, 2-Phase(`enable_cluster_resources`)·`enable_vpn` 조합 |
| **Root (GCP)** | `envs/gcp-prod` | CI/CD | 변경 모듈 담당 | `modules/gcp/*` 호출·출력 연결, 2-Phase(`enable_cluster_resources`)·`enable_tunnels`/`enable_dms` 조합 |
| **공통 모듈** | `modules/naming` | CI/CD | 네트워크·DR | 네이밍·단축형·공통 태그(AWS)/라벨(GCP) 규칙 |
| **AWS 모듈** | `modules/aws/registry` | CI/CD | 네트워크·DR | ECR(`vetcore/web`, `vetcore/was`, `IMMUTABLE`), 수명주기, CI 푸시 역할 |
| **AWS 모듈** | `modules/aws/vpc` | 네트워크·DR | EKS | VPC, 서브넷(`internal-elb`, `karpenter.sh/discovery`), NAT, IGW, VGW, 관리 EC2(SSM), DNS Firewall |
| **AWS 모듈** | `modules/aws/vpn` | 네트워크·DR | EKS | CGW, Site-to-Site VPN(2/4 터널), 라우트 전파, `TunnelState` 알람 |
| **AWS 모듈** | `modules/aws/edge` | 네트워크·DR | EKS | Route 53 호스팅 영역(`prevent_destroy`), `origin.` ACM, ALB SG(`use_vpc_origin_sg`) |
| **AWS 모듈** | `modules/aws/iam` | EKS | CI/CD | EKS 클러스터·노드 역할, Karpenter 노드 역할·SQS·EventBridge |
| **AWS 모듈** | `modules/aws/eks` `[구현 예정]` | EKS | CI/CD | EKS 클러스터, `ng-system` MNG(`m6i.large`, `AL2023`, `2a/2c`, `node-role=system` taint), 관리형 애드온 |
| **AWS 모듈** | `modules/aws/platform` `[구현 예정]` | EKS | CI/CD | Helm 릴리스(Argo CD·ESO·LBC·KEDA·Karpenter·Prometheus·`mysqld_exporter`·Grafana·Fluent Bit) |
| **AWS 모듈** | `modules/aws/pod-identity` | EKS | CI/CD | EKS Pod Identity 6개 역할·연결(`lbc`/`karpenter`/`eso`/`db_backup`/`monitoring`/`fluent_bit`), Karpenter Access Entry |
| **AWS 모듈** | `modules/aws/db` | 데이터 | 앱·GKE | RDS MySQL 8.4(`manage_master_user_password=true`, binlog ROW·FULL), Secrets Manager 항목, RDS 알람 |
| **AWS 모듈** | `modules/aws/cache` | 데이터 | 앱·GKE | ElastiCache Valkey(Redis 호환, `valkey` 8.0), 서브넷·SG, 시크릿 항목 |
| **AWS 모듈** | `modules/aws/traffic` | 네트워크·DR | EKS | CloudFront·VPC origin(`X-Forwarded-*` 헤더), `/gra` CloudFront Functions, Route 53 페일오버/헬스체크, `us-east-1` 알람, SNS |
| **GCP 모듈** | `modules/gcp/registry` | CI/CD | 네트워크·DR | Artifact Registry, CI 푸시 SA |
| **GCP 모듈** | `modules/gcp/vpc` | 네트워크·DR | EKS | VPC, GKE 서브넷(+보조 대역), PSA, Cloud NAT, 방화벽, 관리 VM |
| **GCP 모듈** | `modules/gcp/vpn` | 네트워크·DR | EKS | HA VPN, Cloud Router(BGP), 2단계 터널, 터널 상태 알람 |
| **GCP 모듈** | `modules/gcp/iam` | 앱·GKE | 데이터 | GKE 노드 SA, `eso` GSA, Workload Identity |
| **GCP 모듈** | `modules/gcp/gke` `[구현 예정]` | 앱·GKE | 데이터 | GKE 클러스터, `system` 노드풀, `app` 노드풀(평시 0대, DR 오토스케일러) |
| **GCP 모듈** | `modules/gcp/platform` `[구현 예정]` | 앱·GKE | CI/CD | Helm 릴리스(Argo CD·ESO·KEDA) |
| **GCP 모듈** | `modules/gcp/db` | 데이터 | 앱·GKE | Cloud SQL MySQL 8.4, DMS, 지연 알람, Secret Manager 항목, DR 덤프 버킷(`prevent_destroy`)·AWS WIF·`dr-dbbackup` GSA |
| **GCP 모듈** | `modules/gcp/traffic` | 네트워크·DR | EKS | 외부 LB(`default_service` `ignore_changes`), `notice/` 정적 페이지 버킷+CDN, Cert Manager, Uptime Check(`bespin-core.cloud`), GKE NEG(`data`) |

### 모듈 간 직접 연결 (기존 루트 간 tfvars 전달 대체)


| 소비 모듈              | 입력                                                                                                   | 공급                                                               |
| ------------------ | ---------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------- |
| `aws/vpn`          | `vpc_id`, `vpn_gateway_id`, `private_route_table_id`, `sns_topic_arn`                                | `module.vpc.*`, `module.traffic.sns_alert_topic_arn`             |
| `aws/edge`         | `vpc_id`                                                                                             | `module.vpc.vpc_id`                                              |
| `aws/db`           | `vpc_id`, `private_db_subnet_ids`, `sns_topic_arn`                                                   | `module.vpc.*`, `module.traffic.sns_alert_topic_arn`             |
| `aws/cache`        | `vpc_id`, `private_app_subnet_ids`                                                                   | `module.vpc.*`                                                   |
| `aws/traffic`      | `route53_zone_id` (기존 `data "aws_route53_zone"` 이름 조회 대체)                                            | `module.edge.route53_zone_id`                                    |
| `aws/eks [구현 예정]`  | `vpc_id`, `private_app_subnet_ids`, `cluster_role_arn`, `node_role_arn`                              | `module.vpc.*`, `module.iam.*`                                   |
| `aws/pod-identity` | `cluster_name, karpenter_node_role_arn, karpenter_interruption_queue_arn (data 조회 없이 모듈 출력으로 직접 연결)` | `module.eks.cluster_name`, `module.iam.*`                        |
| `gcp/vpn`          | `vpc_name`, `notification_channels`                                                                  | `module.vpc.vpc_name`, `module.traffic.notification_channel_ids` |
| `gcp/gke [구현 예정]`  | `vpc_name`, GKE 서브넷·보조 대역, `node_service_account`                                                    | `module.vpc.*`, `module.iam.*`                                   |
| `gcp/db`           | `vpc_name`, `psa_range_name`, `notification_channels`                                                | `module.vpc.*`, `module.traffic.notification_channel_ids`        |


platform 모듈: aws/platform은 module.eks(cluster\_name·endpoint·CA)로 helm·kubernetes provider를 구성하고 module.pod\_identity의 역할 ARN을 차트 values에 넣습니다. gcp/platform은 module.gke와 module.iam(eso GSA)을 같은 방식으로 연결합니다. AWS↔GCP 사이 값(VPN 공인 IP·PSK, GCP LB IP, Cert DNS 인증 레코드, PSA CIDR, AWS 계정 ID 등)은 클라우드 간 State 결합을 피하려고 **계속** `tfvars`**/**`TF_VAR_`**로 전달**합니다.

## 왜 4개 루트인가

1. **AWS↔GCP 장애 반경·인증 분리:** 클라우드별로 State·자격 증명을 분리해 AWS 서울 리전 장애 시에도 `envs/gcp-prod`는 AWS 자격 증명이나 AWS State 없이 `plan`/`apply`할 수 있습니다. 한쪽 클라우드 변경 실수가 다른 클라우드 State를 건드리지 않습니다.
2. **클라우드당 1회 apply로 단순화:** 17개 루트를 순서대로 돌며 출력값을 손으로 `tfvars`에 옮기던 과정을, 클라우드당 한 번의 `apply`와 모듈 간 직접 참조로 바꿉니다. Terraform이 의존 그래프로 순서를 정하므로 전달 누락·오타 위험이 줄어듭니다.
3. **bootstrap 격리:** state 버킷·KMS·OIDC/WIF는 다른 모든 루트의 전제이므로 별도 루트로 분리하고 `prevent_destroy = true` + `force_destroy = false`로 보호합니다. `envs/*`를 내려도(`destroy`) state 버킷은 남습니다.
4. **책임 경계는 모듈 단위로 유지:** 담당·부담당은 `modules/<cloud>/<area>` 기준으로 그대로 두고, PR 템플릿에서 변경 모듈과 Phase를 명시합니다.

> 트레이드오프: 클라우드별 State가 하나이므로 같은 클라우드 안에서는 동시에 한 명만 `apply`할 수 있습니다(S3 `use_lockfile` / GCS 잠금). 변경은 PR + plan 요약 리뷰 후 순차 적용합니다.

## 2-Phase 적용 순서 (`enable_cluster_resources`)

v0.4부터 EKS·GKE와 플랫폼 애드온은 Terraform(modules/aws/eks·platform, modules/gcp/gke·platform)으로 생성합니다. enable_cluster_resources(기본값 false)는 클러스터·애드온을 만들지 여부를 정하는 스위치입니다. Phase 1(false)은 네트워크·DB 등 기반만, Phase 2(true)는 클러스터 → Pod Identity → Helm 애드온 순서로 만듭니다. pod_identity·platform은 module.eks(gke) 출력에 직접 연결되므로 data 조회가 없습니다. 단, helm·kubernetes provider는 클러스터 엔드포인트가 있어야 plan이 가능하므로, Phase 2 첫 apply는 -target=module.eks(GCP는 module.gke)로 클러스터를 먼저 만든 뒤 전체 apply 합니다. GitOps가 만드는 GKE NEG는 토글이 아니라 gke_neg_name 값이 채워졌을 때만 조회합니다.


| 루트              | `false` (Phase 1)                                                                                                                                                                    | `true` (Phase 2)                                                                                                                                                                                                                                                                                                                                                   |
| --------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `envs/aws-prod` | `module "eks"·"pod_identity"·"platform" 모두 count = 0 (클러스터 없음). VPC·Registry·IAM·DB·Valkey Cache·VPN·Edge·Traffic 기본 리소스 생성`                                                         | ① module “eks”: EKS + ng-system MNG + 관리형 애드온 → ② module “pod\_identity”: Pod Identity 역할(pods.eks.amazonaws.com 신뢰) + aws\_eks\_pod\_identity\_association(lbc/karpenter/eso/db\_backup/monitoring/fluent\_bit 6개) + Karpenter Access Entry(EC2\_LINUX) → ③ module “platform”: Argo CD·ESO·LBC·KEDA·Karpenter·Prometheus·mysqld\_exporter·Grafana Helm 릴리스 |
| `envs/gcp-prod` | `module "gke"·"platform" count = 0, module "traffic"은 NEG data 조회·헬스체크·백엔드 서비스 생성 안 함. VPC·Registry·IAM·Cloud SQL·DR 백업 버킷·VPN·공지 버킷/LB 생성 (DMS는 enable_dms=false로 보류, VPN 연결 후 생성)` | ① module “gke”: GKE + system 노드풀 + app 노드풀(평시 0대) → ② module “platform”: Argo CD·ESO·KEDA Helm 릴리스. gke\_neg\_name이 채워져 있으면 NEG data 조회 + 헬스체크 + 백엔드 서비스(EXTERNAL\_MANAGED) 생성. URL Map default\_service는 ignore\_changes라 DR 전환은 여전히 수동                                                                                                                           |


```
[0] bootstrap/aws -> bootstrap/gcp          (최초 backend 임시 주석 처리 후 로컬 apply → 원복, init -migrate-state -backend-config="bucket=<state bucket>")
[1] envs/gcp-prod  Phase 1 (enable_cluster_resources=false, enable_tunnels=false, enable_dms=false)
      -> 출력 vpn_havpn_if0_ip(/if1) 를 aws-prod tfvars 의 gcp_havpn_interface_ips 로 전달
[2] envs/aws-prod  Phase 1 (enable_cluster_resources=false)
      -> 수동: Route 53 NS 위임, origin. ACM 검증 / CI 첫 이미지 푸시(ECR·AR) / 시크릿 값 입력·DB 계정 생성
      -> 출력 vpn_tunnel_addresses, vpn_tunnel_psks(sensitive, TF_VAR 로만 전달) 를 gcp-prod 로 전달
[3] envs/gcp-prod  재적용 (enable_tunnels=true: VPN 터널·BGP 연결) -> 터널 Up 확인 후 enable_dms=true 재적용 (DMS: AWS RDS -> Cloud SQL 복제 시작)
[4] envs/aws-prod  Phase 2 (enable_cluster_resources=true): apply -target=module.eks (EKS + ng-system MNG + 관리형 애드온)
      -> 전체 apply: module.pod_identity + module.platform (Argo CD·ESO·LBC·KEDA·Karpenter·Prometheus·mysqld_exporter·Grafana)  ※ 모듈 구현 전까지는 docs/clusters/ 절차로 대체
[5] envs/gcp-prod  Phase 2 (enable_cluster_resources=true): apply -target=module.gke (GKE + system·app 노드풀) -> 전체 apply: module.platform (Argo CD·ESO·KEDA)
[6] Argo CD 가 gitops 레포 동기화 -> ECR/AR 이미지로 web·was 배포, Karpenter NodePool 로 앱 노드 생성, ALB·GKE NEG 생성 -> gke_neg_name 기입
[7] envs/gcp-prod  재적용 (gke_neg_name 기입) -> GKE NEG 백엔드 연결
[8] envs/aws-prod  재적용 (enable_cloudfront / enable_failover_dns / use_vpc_origin_sg=true 등 트래픽 단계)

```

- 로컬 plan: `make plan-aws-phase1`, `make plan-aws-phase2`, `make plan-gcp-phase1`, `make plan-gcp-phase2` (`-var=enable_cluster_resources=...`로 tfvars 값을 덮어씀)
- **클러스터를 내리기 전**에는 tfvars를 `enable_cluster_resources = false`로 되돌리고 `plan`으로 Phase 2 리소스만 제거되는지 확인한 뒤 수동 apply 합니다.

## 팀 피드백 반영 사항 (유지)

- **EKS Pod Identity:** IRSA/OIDC 공급자 대신 `eks-pod-identity-agent` 애드온 + `pods.eks.amazonaws.com` 신뢰 정책 사용. 역할은 6개(v0.5, `modules/aws/pod-identity`): `lbc`, `karpenter`, `eso`, `db_backup`, `monitoring`(Grafana CloudWatch 데이터소스 ReadOnly), `fluent_bit`(CloudWatch Logs 쓰기, `/aws/eks/*/application*` 한정). `keda` IAM 역할은 두지 않습니다(KEDA는 웹 요청 수 / WAS CPU 스케일러만 사용, CloudWatch/SQS 미사용).
- **DR 페일백 백업 (**`modules/gcp/db`**):** Cloud SQL 덤프 → GCS 덤프 버킷 → AWS RDS 복원. EKS `mysqldump` Job은 `db_backup` Pod Identity 역할 → `modules/gcp/db`의 WIF(AWS 공급자) → `dr-dbbackup` GSA(덤프 버킷 한정 `roles/storage.objectAdmin`) 경로로 접근하고 장기 JSON 키를 쓰지 않습니다. 덤프 버킷은 버전 관리 + 수명주기(기본 14일 보존·이전 버전 7일) + `force_destroy = false` + `prevent_destroy = true`라 `envs/gcp-prod`를 내려도 백업이 남습니다.
- **ElastiCache Valkey(Redis 호환):** `modules/aws/cache`는 엔진 `valkey` 8.0을 사용합니다.
- **RDS 마스터 비밀번호:** `manage_master_user_password = true`(Secrets Manager 관리), 앱 시크릿은 항목(shell)만 생성.
- **공지 페이지:** `modules/gcp/traffic/notice/`(`index.html`, `maintenance.html`, `README.md`) 유지, LB URL Map은 `ignore_changes = [default_service]`.

## EKS 접근 및 드리프트 점검 전제조건

1. **`Private Only` EKS 환경에서의 CloudShell CLI 제약:** AWS CloudShell은 퍼블릭 네트워크에서 실행되므로 `Private Only` EKS API 엔드포인트에 `kubectl`/`eksctl`로 직접 접속할 수 없습니다. `aws eks describe-*`/`update-*` 같은 AWS API 호출은 CloudShell에서 가능하고, `kubectl` 작업은 Bastion/VPN/SSM Session Manager(관리 EC2) 경유로 수행합니다. 최초 생성 시에는 엔드포인트를 임시로 `Public+Private`(허용 CIDR 제한)로 두고, 애드온·Phase 2 적용·Argo CD 설치 후 `Private Only`로 전환합니다(`docs/clusters/eks.md`).
2. **`drift.yml` 실행 전제조건 (클러스터 기동 상태):** state 버킷 tfvars가 `enable_cluster_resources = true`인 상태에서 클러스터(EKS/GKE)가 `destroy`되어 있으면 `envs/aws-prod`(`data "aws_eks_cluster"`)·`envs/gcp-prod`(GKE NEG `data`)의 plan이 실패합니다. 따라서 **`drift.yml`은 클러스터가 기동된 상태에서 실행**하거나, 클러스터를 내린 뒤에는 tfvars를 Phase 1(`false`)로 되돌린 후 실행합니다.

## 모니터링 역할 분담 (v0.5 확정안)

v3(GCP GKE `system` 노드 중앙 관측 + VPN `remote_write`)와 v4(EKS 내부 Prometheus 단독)를 대체합니다.

| 영역 | 구성 | 알림 경로 |
| --- | --- | --- |
| AWS Primary (`ap-northeast-2`) | EKS `Prometheus Agent + VictoriaMetrics + vmalert + Grafana` + `mysqld_exporter`(`.my.cnf`는 ESO 템플릿으로 주입) + `Fluent Bit`(`aws-for-fluent-bit` DaemonSet → CloudWatch Logs, 보존 14~30일, `fluent_bit` Pod Identity). Grafana는 `/gra`·`/gra/*` 경로로 기존 CloudFront + ALB 경유 노출, CloudFront Functions 회사 IP allowlist(WAF 미사용). Grafana CloudWatch ReadOnly 데이터소스(`ap-northeast-2`, `us-east-1`, `monitoring` Pod Identity). VPN `remote_write` 없음(클라우드 간 Egress `$0`) | vmalert → Slack, CloudWatch(ALB 5xx, RDS, VPN TunnelState) → SNS → Slack |
| AWS Global (`us-east-1`) | CloudFront Alarm + Route 53 Health Check (`modules/aws/traffic`, `aws.us_east_1`) | `us-east-1` SNS → AWS Chatbot → Slack (서울 리전 장애와 독립 감지) |
| GCP Pilot Light DR (`asia-northeast3`) | 평시 앱 Pod 0 → **GCP Cloud Monitoring 단독**: `https://bespin-core.cloud` Uptime Check, DMS 상태·Cloud SQL 복제 지연(RPO) 알람, DR 전환 시 GKE·Cloud SQL·LB 관측 | Cloud Monitoring → Slack |

- Prometheus Agent·VictoriaMetrics·vmalert·Grafana·mysqld_exporter·Fluent Bit 설치는 Terraform(`modules/aws/platform`, Helm) 소관이고, 수집 대상·대시보드·알림 규칙은 gitops 레포에서 관리합니다. SNS·CloudWatch 알람·Cloud Monitoring 알람/Uptime Check·알림 채널도 Terraform이 관리합니다. GCP는 Cloud Monitoring 단독이라 Grafana용 GSA는 두지 않습니다.

## Terraform 운영 프로세스 (멘토 피드백 반영)

1. **실행 위치: apply는 로컬 PC에서 수행하되, 한 번에 한 명(이번 작업의 apply 담당)만 실행합니다. 동시 실행은 State 잠금(S3 use_lockfile, GCS 기본 잠금)이 막고, 버전 차이는 .terraform-version과 .terraform.lock.hcl로 맞춥니다. 실행 전 main 최신 커밋을 받고, 인증은 각자 계정(AWS SSO 임시 자격 증명, gcloud ADC)으로 하여 감사 로그에 실행자가 남게 합니다. CI는 plan만 합니다.**
2. **PR 리뷰·승인:** 모든 변경은 PR + `plan.yml` 결과 확인 후 머지합니다. PR 템플릿에 대상 루트·Phase를 적고, `destroy`/`replace`가 있으면 부담당 외 추가 승인자를 지정합니다.
3. **실행 이력 추적:** `apply` 전 `plan` 요약과 실행자·시각·커밋 SHA·대상 루트를 PR 코멘트로 남겨 PR ↔ apply를 1:1로 연결합니다.
4. **드리프트 점검:** 인프라를 내리기 직전/올린 직후 `drift.yml`을 수동 실행하고, 차이가 있으면 원인 파악 후 역반영 PR 또는 원복합니다.
5. **감사:** CloudTrail(AWS)·Cloud Audit Logs(GCP)로 실제 API 호출 주체를 확인해 PR 이력과 대조합니다. [미검증] CloudTrail·Cloud Audit Logs 대조 절차는 아직 운영해 보지 않았습니다.

## tfvars 보관 위치


| 루트              | 공통 (레포 tfvars/common.tfvars + 클라우드별 공통)            | 루트 전용                                                           |
| --------------- | -------------------------------------------------- | --------------------------------------------------------------- |
| `bootstrap/aws` | `s3://<aws-state-bucket>/tfvars/aws-common.tfvars` | `s3://<aws-state-bucket>/tfvars/bootstrap-aws/terraform.tfvars` |
| `envs/aws-prod` | 〃                                                  | `s3://<aws-state-bucket>/tfvars/aws-prod/terraform.tfvars`      |
| `bootstrap/gcp` | `gs://<gcp-state-bucket>/tfvars/gcp-common.tfvars` | `gs://<gcp-state-bucket>/tfvars/bootstrap-gcp/terraform.tfvars` |
| `envs/gcp-prod` | 〃                                                  | `gs://<gcp-state-bucket>/tfvars/gcp-prod/terraform.tfvars`      |


> 공통 값은 역할을 나눠 한 값이 한 곳에만 있게 합니다. ① 레포 tfvars/common.tfvars: 두 클라우드가 함께 쓰는 공개 가능 값(project, env, owner, 팀 태그)만 커밋하며 common\_variables.tf도 이 변수만 선언합니다. ② aws-common / gcp-common: 그 클라우드에서만 쓰는 값(AWS 계정 ID·리전 / GCP 프로젝트 ID·리전)을 해당 State 버킷에만 둡니다. 두 버킷에 같은 값이 중복으로 있지 않으므로 서로 어긋날 일이 없습니다. [미검증] 기존 17개 루트의 `tfvars/<area>/terraform.tfvars`를 위 경로로 합치는 작업과, 기존 State(`aws/<area>/terraform.tfstate`, `gcp/<area>`)를 새 State로 옮기는 `terraform state mv`/`moved`·`import` 작업은 이 리팩터링에 포함되지 않았습니다. 이미 생성된 리소스가 있다면 첫 apply 전에 반드시 이관 계획을 세우고 plan에서 `create`가 중복으로 잡히지 않는지 확인해야 합니다.

## 공개 레포 보안 및 CI

- `CODEOWNERS`는 두지 않으며 PR 작성자가 부담당(파괴적 변경 시 추가 승인자 포함)을 직접 리뷰어로 지정합니다.
- **`plan.yml`:** `pull_request`(main) 트리거, `pull_request_target` 금지. 정적 검사(`fmt -check`, `check-common-vars`, 4루트 `validate`) 후 변경된 루트만 읽기 전용 역할 + `-lock=false`로 plan 하고, 요약·리소스 주소/동작 목록만 출력합니다(plan Artifact 업로드 금지). 변경 감지 규칙:
  - `envs/aws-prod` ← `envs/aws-prod/**`, `modules/aws/**`, `modules/naming/**`
  - `envs/gcp-prod` ← `envs/gcp-prod/**`, `modules/gcp/**`, `modules/naming/**`
  - `bootstrap/aws`·`bootstrap/gcp` ← 자기 폴더, `modules/naming/**`
- **`drift.yml`:** `workflow_dispatch`로 4개 루트 중 하나를 골라 인프라 내리기 직전/올린 직후 수동 실행, 루트별 `concurrency`. `SLACK_WEBHOOK_URL` 존재 여부는 `if:`가 아니라 `run:` 안에서 검사합니다(`if:`에서 `secrets.*` 사용 금지).

## 로컬 검증 명령 (`terraform apply` 금지)

```bash
make check                 # fmt-check, common_variables 해시 일치, 4루트 validate, tflint (v0.4 재확인: exit 0 — eks·gke·platform 모듈 구현 전 기준, 구현 후 재확인 필요)
make plan-aws PHASE=1      # envs/aws-prod 읽기 전용 plan (enable_cluster_resources=false)
make plan-gcp PHASE=1      # envs/gcp-prod 읽기 전용 plan (enable_cluster_resources=false, PHASE=2면 true)
make clean                 # .terraform/ 정리
```

> `make plan`은 버킷에서 받아온 임시 tfvars(`<cloud>-common.tfvars`, `terraform.tfvars`)를 종료·실패 시 `trap`으로 자동 삭제합니다(`SKIP_FETCH=1`이면 다운로드를 생략하고 로컬 파일을 보존).