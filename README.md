# VetCore Infrastructure (`bespin-CORE/infra`)

VetCore 최종 프로젝트의 **2회차 멘토링 피드백(17개 루트 + 수동 클러스터 + 공개 레포 보안)** 및 **Grafana + VictoriaMetrics(GCP 중앙) 통합 모니터링** 기준에 맞춘 Terraform 저장소입니다.

## 관리 범위 판단 기준

1. **긴급 장애 대응:** 즉시 수동 변경/원복 후 유지 결정 시 24시간 내 역반영 PR
2. **클러스터 수명주기(EKS·GKE 생성/업그레이드):** 수동 관리 (최초 콘솔 + 체크리스트, 이후 CloudShell CLI + 전후 `describe` 기록 → `docs/clusters/`)
3. **클러스터 내부 워크로드:** Argo CD · Helm (`bespin-CORE/gitops`)
4. **DR 전환·인프라 재구축·리뷰·감사가 필요한 클라우드 리소스:** Terraform (17개 독립 루트)

- 컨트롤러가 만드는 리소스(LBC의 ALB, GKE의 NEG)는 Terraform이 생성·수정하지 않고 `data` source로 조회만 합니다.
- 시크릿은 **항목(메타데이터)만** Terraform으로 생성하고, 실제 값은 콘솔에서 수동 입력하며 클러스터 동기화는 ESO가 담당합니다.

## 전체 디렉토리 구조 (`infra/`)

```text
infra/
├── .terraform-version              # 팀 공통 Terraform 버전 고정 (1.11.4)
├── .gitignore                      # .terraform/, *.tfstate*, *.tfvars(.json), *.tfplan(.json), crash*.log, *override.tf(.json) 차단
├── .tflint.hcl                     # tflint 규칙 (aws_resource_missing_tags 활성화)
├── Makefile                        # check, fmt, check-common-vars, validate-all, plan(DIR=, OUT=), plan-downstream
├── README.md
├── .github/
│   ├── pull_request_template.md    # destroy/replace 경고 체크, 부담당·추가 승인자 리뷰어 지정 체크
│   └── workflows/
│       ├── plan.yml                # PR 정적 검사 + 안전 plan (-lock=false, 요약·동작 목록만 출력, Artifact 금지)
│       └── drift.yml               # 수동 드리프트 점검 (workflow_dispatch, -detailed-exitcode, Slack 알림, 루트별 concurrency)
├── docs/
│   └── clusters/                   # Terraform 밖 수동 클러스터 생성 체크리스트 및 CLI 변경 기록
│       ├── eks.md                  # EKS + MNG + 관리형 애드온 체크리스트 및 전후 describe 기록
│       └── gke.md                  # GKE + system/app 노드풀 체크리스트 및 전후 describe 기록
├── tfvars/
│   └── common.tfvars.example       # 공통 변수 예시 (실제 값은 state 버킷 tfvars/common.tfvars 보관)
├── modules/
│   └── naming/                     # 네이밍·단축형·공통 태그(AWS)/라벨(GCP) 규칙 모듈
├── aws/                            # AWS Primary 독립 루트 10개 (ap-northeast-2)
│   ├── bootstrap/                  # state S3(use_lockfile · 객체 버전 관리(tfstate 백업) · prevent_destroy 보호), KMS, GitHub OIDC, 읽기 전용 plan 역할
│   ├── registry/                   # ECR(vetcore/web, vetcore/was), 수명주기, CI 푸시 역할
│   ├── vpc/                        # VPC, 서브넷(+internal-elb, karpenter.sh/discovery), NAT, IGW, VGW, 관리 EC2, DNS Firewall
│   ├── vpn/                        # CGW, Site-to-Site VPN(2/4 터널), 라우트 전파, TunnelState 알람
│   ├── edge/                       # Route 53 호스팅 영역(prevent_destroy), origin. ACM, ALB SG(use_vpc_origin_sg 1차/2차)
│   ├── iam/                        # (클러스터 전) EKS 클러스터·노드 역할, Karpenter 노드 역할·SQS·EventBridge
│   ├── pod-identity/               # (클러스터 후) EKS Pod Identity 역할·연결(lbc/karpenter/eso/db_backup), Karpenter Access Entry
│   ├── db/                         # RDS MySQL 8.4(binlog ROW·FULL), GCP PSA→RDS SG, 시크릿 항목, RDS 알람
│   ├── cache/                      # ElastiCache Valkey(Redis 호환)(세션·캐시), 서브넷·보안 그룹, 시크릿 항목
│   └── traffic/                    # CloudFront, VPC origin, Route 53 페일오버·헬스체크, us-east-1 ACM·알람, SNS 토픽
└── gcp/                            # GCP Pilot Light DR 독립 루트 7개 (asia-northeast3)
    ├── bootstrap/                  # state GCS(객체 버전 관리(tfstate 백업) · prevent_destroy 보호), 필수 API, WIF 풀·GitHub 공급자, 읽기 전용 plan SA
    ├── registry/                   # Artifact Registry, CI 푸시 SA
    ├── vpc/                        # VPC, GKE 서브넷(+보조 대역), PSA, Cloud NAT, 방화벽(IAP·LB 헬스체크), 관리 VM
    ├── vpn/                        # HA VPN, Cloud Router(BGP), 2단계 적용, 터널 상태 알람
    ├── iam/                        # GKE 노드 SA, eso·grafana(roles/monitoring.viewer) GSA, Workload Identity
    ├── db/                         # Cloud SQL MySQL 8.4, DMS, 지연 알람, Secret Manager 항목, DR 덤프 버킷(prevent_destroy)·EKS 백업 WIF
    └── traffic/                    # 외부 LB(default_service ignore_changes), 공지 버킷+CDN, Certificate Manager, Uptime Check, GKE NEG(data)
```

## 17개 독립 루트 구조 (AWS 10 + GCP 7)

### 독립 루트(Independent Root Module)란?
`aws/`(10개) 및 `gcp/`(7개) 하위의 각 폴더는 자체 `backend.tf`, `providers.tf`, `versions.tf`, `.terraform.lock.hcl`을 보유하며 **개별적으로 `terraform init / plan / apply`를 수행하는 독립 루트 모듈**입니다. 모든 리소스를 하나의 거대한 State에 넣지 않고 17개 독립 루트로 분리한 이유는 다음과 같습니다.

1. **장애 반경 격리 (Blast Radius Isolation):** 트래픽(`traffic`)이나 캐시(`cache`) 설정 변경 중 실수가 발생해도 `vpc`·`db` 같은 핵심 기반 리소스나 다른 영역의 State에 영향을 주지 않습니다.
2. **5인 병렬 협업 및 State Lock 충돌 방지:** 네트워크·DR, EKS, 앱·GKE, 데이터, CI/CD 담당자가 각자 소유한 루트에서 동시에 `plan`/`apply`를 수행해도 State 잠금(Lock)이 충돌하지 않으며, PR 리뷰와 책임 경계가 명확해집니다.
3. **AWS 장애 시 GCP DR 독립 실행 및 수명주기 분리:** AWS 서울 리전이 장애가 나더라도 GCP 루트는 AWS 자격 증명이나 AWS State에 의존하지 않고 독립적으로 `plan`/`apply`할 수 있으며, `bootstrap`/`registry`/`vpc`처럼 거의 바뀌지 않는 계층과 `traffic`/`pod-identity`처럼 자주 바뀌는 계층의 수명주기를 분리할 수 있습니다.

| 클라우드 | 루트 | 담당 | 리뷰(부담당) | 주요 리소스 |
| :--- | :--- | :--- | :--- | :--- |
| AWS | `aws/bootstrap` | CI/CD | 네트워크·DR | state S3(`use_lockfile` · 객체 버전 관리(tfstate 백업) · `prevent_destroy` 보호), KMS(`prevent_destroy`), GitHub OIDC, 읽기 전용 plan 역할 |
| AWS | `aws/registry` | CI/CD | 네트워크·DR | ECR(`vetcore/web`, `vetcore/was`), 수명주기, CI 푸시 역할 |
| AWS | `aws/vpc` | 네트워크·DR | EKS | VPC, 서브넷(`internal-elb`, `karpenter.sh/discovery`), NAT, IGW, VGW, 관리 EC2(SSM), DNS Firewall |
| AWS | `aws/vpn` | 네트워크·DR | EKS | CGW, Site-to-Site VPN(2/4 터널), 라우트 전파, `TunnelState` 알람 |
| AWS | `aws/edge` | 네트워크·DR | EKS | Route 53 호스팅 영역(`prevent_destroy`), `origin.` ACM, ALB SG(`use_vpc_origin_sg` 1차/2차 분기) |
| AWS | `aws/iam` | EKS | CI/CD | (클러스터 전) EKS 클러스터/노드 역할, Karpenter 노드 역할·SQS·EventBridge |
| AWS | `aws/pod-identity` | EKS | CI/CD | (클러스터 후) EKS Pod Identity 역할(`pods.eks.amazonaws.com` 신뢰) + `aws_eks_pod_identity_association`(`lbc`, `karpenter`, `eso`, `db_backup`), Karpenter Access Entry |
| AWS | `aws/db` | 데이터 | 앱·GKE | RDS MySQL 8.4(`manage_master_user_password=true`, binlog ROW·FULL), GCP PSA→RDS SG, 시크릿 항목, RDS 알람 |
| AWS | `aws/cache` | 데이터 | 앱·GKE | ElastiCache Valkey(Redis 호환)(세션·캐시), 서브넷/보안 그룹, 시크릿 항목 |
| AWS | `aws/traffic` | 네트워크·DR | EKS | CloudFront, VPC origin, Route 53 페일오버/헬스체크, `us-east-1` ACM·알람, SNS 토픽 |
| GCP | `gcp/bootstrap` | CI/CD | 네트워크·DR | state GCS(객체 버전 관리(tfstate 백업) · `prevent_destroy` 보호), WIF 풀·GitHub 공급자, API 활성화 |
| GCP | `gcp/registry` | CI/CD | 네트워크·DR | Artifact Registry, CI 푸시 SA |
| GCP | `gcp/vpc` | 네트워크·DR | EKS | VPC, GKE 서브넷(+보조 대역), PSA, Cloud NAT, 방화벽(IAP·LB 헬스체크), 관리 VM |
| GCP | `gcp/vpn` | 네트워크·DR | EKS | HA VPN, Cloud Router(BGP), 2단계 적용, 터널 상태 알람 |
| GCP | `gcp/iam` | 앱·GKE | 데이터 | GKE 노드 SA, `eso`·`grafana`(`roles/monitoring.viewer`) GSA, Workload Identity |
| GCP | `gcp/db` | 데이터 | 앱·GKE | Cloud SQL MySQL 8.4, DMS, DMS 지연 알람, Secret Manager 항목, DR 페일백 덤프 GCS 버킷(버전 관리·수명주기·`prevent_destroy`), AWS EKS `mysqldump`용 WIF 풀·AWS 공급자·백업 SA |
| GCP | `gcp/traffic` | 네트워크·DR | EKS | 외부 LB(`default_service` `ignore_changes`), 공지 버킷, Certificate Manager, Cloud CDN, Uptime Check, GKE NEG(`data` 조회) |

### 각 루트 내부 공통 파일 (11개 통일)

17개 독립 루트(`aws/*`, `gcp/*`)는 모두 아래 11개 파일로 구성을 통일합니다.

| 파일 | 역할 | 커밋 여부 |
| :--- | :--- | :---: |
| `versions.tf` | `required_version = ">= 1.11"` 및 Provider 버전 제약(`~>`) 선언 | O |
| `providers.tf` | 클라우드 Provider 설정 및 `module.naming` 기반 `default_tags` / `default_labels` 적용 | O |
| `backend.tf` | 원격 state backend 설정 (AWS S3 `use_lockfile = true`, GCP GCS; `bootstrap`은 최초 로컬 생성 후 이관) | O |
| `common_variables.tf` | 모든 루트에서 바이트 단위로 동일한 공통 메타 변수 선언 (`make check-common-vars` 해시 검증) | O |
| `variables.tf` | 해당 루트 전용 입력 변수 및 유효성 검증 규칙 선언 (실제 CIDR·IP·계정 ID·시크릿 하드코딩 금지) | O |
| `locals.tf` | `module.naming` 호출 및 루트 내부 공통 계산식(`locals`) 정의 | O |
| `main.tf` | 해당 루트가 소유하는 클라우드 리소스 및 동일 클라우드 `data` source 조회 정의 | O |
| `outputs.tf` | 다른 루트 `tfvars` 전달 또는 수동 운영(체크리스트·런북)에 필요한 출력값 정의 | O |
| `terraform.tfvars.example` | 실제 값이 아닌 예시/플레이스홀더만 담은 변수 파일 템플릿 | O |
| `.terraform.lock.hcl` | Provider 의존성 해시 잠금 파일 (팀원·CI 간 동일한 Provider 바이너리 보장) | O |
| `README.md` | 해당 루트의 담당·부담당, 적용 단계, 주요 역할 및 주의사항 안내 | O |

## 적용 순서 (0~7단계)

```txt
[0단계] aws/bootstrap -> gcp/bootstrap
[1단계] gcp/vpc -> aws/vpc -> aws/edge -> (수동: NS 위임 및 origin. ACM 검증)
[2단계] gcp/vpn(1차) -> aws/vpn -> gcp/vpn(2차)
[3단계] aws/registry, gcp/registry -> (CI 첫 이미지 푸시)
[4단계] aws/iam, gcp/iam -> (수동: EKS + MNG, GKE + 노드풀 생성 및 docs/clusters/ 기록)
[5단계] aws/pod-identity
[6단계] aws/db -> aws/cache -> gcp/db -> (수동: 시크릿 값 입력, DB 계정 생성)
        -> (GitOps Argo CD 동기화 -> DMS 복제 시작)
[7단계] gcp/traffic -> aws/traffic -> aws/edge 재적용(use_vpc_origin_sg = true)
```

## DR 페일백 백업 (`gcp/db`)

- 별도 루트를 추가하지 않고 `gcp/db`에 통합하여 **17개 루트를 유지**합니다.
- 흐름: **Cloud SQL 덤프 → GCS 덤프 버킷 → AWS RDS 복원** (AWS 복구 후 페일백).
- AWS EKS `mysqldump` CronJob/복원 Job은 `aws/pod-identity`의 `db_backup` 역할 → `gcp/db` WIF(AWS 공급자) → 백업 SA(덤프 버킷 한정 `roles/storage.objectAdmin`) 경로로 접근하며 장기 JSON 키를 쓰지 않습니다.
- 덤프 버킷은 `force_destroy = false` + `lifecycle { prevent_destroy = true }`로 `gcp/db` 내리기 시에도 백업이 삭제되지 않습니다(버전 관리, 기본 14일 보존·이전 버전 7일 정리).

## EKS 접근 및 드리프트 점검 전제조건

1. **`Private Only` EKS 환경에서의 CloudShell CLI 제약:** AWS CloudShell은 퍼블릭 네트워크에서 실행되므로 `Private Only` EKS API 엔드포인트에 직접 `kubectl`/`eksctl` 접속이 불가합니다. 운영 시에는 Bastion/VPN/SSM Session Manager(관리 EC2) 경유로 접근합니다. `aws eks describe-*`/`update-*` 같은 AWS API 호출은 CloudShell에서도 가능합니다. 초기 클러스터 생성 시에는 엔드포인트를 임시로 `Public+Private`(허용 CIDR 제한)로 두고 부트스트랩(애드온·`aws/pod-identity` 적용·Argo CD 설치) 완료 후 `Private Only`로 전환합니다(`docs/clusters/eks.md` 참고).
2. **`drift.yml` 실행 전제조건:** 클러스터(EKS/GKE)가 `destroy`된 상태에서는 라이브 클러스터 리소스(EKS 클러스터 / GKE NEG)를 `data`로 조회하는 루트(`aws/pod-identity`, `gcp/traffic`)의 `terraform plan`이 실패합니다. 따라서 **`drift.yml`은 클러스터가 기동된 상태에서 실행해야 합니다.**

## 모니터링 역할 분담 (Grafana + VictoriaMetrics)

- **중앙 관측(GCP GKE `system` 노드):** VictoriaMetrics + Grafana를 GCP `system` 노드에 배치하여 AWS 서울 리전 장애 시에도 모니터링이 생존합니다.
- **클러스터 수집:** EKS·GKE에서 Prometheus Agent + `mysqld_exporter`가 기존 DR VPN 사설망으로 VictoriaMetrics에 `remote_write`합니다.
- **클라우드 네이티브 알람:** Route 53 헬스체크(`us-east-1`), ALB 5xx, RDS, AWS/GCP VPN, Cloud SQL DMS 지연, GCP DR Uptime Check는 CloudWatch(SNS) 및 Cloud Monitoring에서 독립 동작합니다.

## 공개 레포 보안 및 CI

- `CODEOWNERS`는 두지 않으며 PR 작성자가 부담당(파괴적 변경 시 추가 승인자 포함)을 직접 리뷰어로 지정합니다.
- PR CI(`.github/workflows/plan.yml`)는 `-lock=false` + 읽기 전용 역할로 실행하며, `terraform show -json`에서 추출한 요약·리소스 주소/동작 목록만 출력합니다. plan Artifact 업로드 및 `pull_request_target`은 금지합니다.
- 드리프트 점검(`.github/workflows/drift.yml`)은 `workflow_dispatch`로 인프라 내리기 직전/올린 직후 수동 실행하며 루트별 `concurrency`를 적용합니다. 단, `aws/pod-identity`·`gcp/traffic`은 클러스터 `data` 조회에 의존하므로 **클러스터 기동 상태에서만** 실행합니다.

## 로컬 검증 명령 (`terraform apply` 금지)

```sh
make check              # fmt-check, 17개 루트 common_variables.tf 해시 일치, validate-all, tflint
make plan DIR=aws/vpc   # state 버킷 tfvars 기반 읽기 전용 plan
```
