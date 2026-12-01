# `modules/aws/pod-identity`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** EKS / **리뷰(부담당):** CI/CD
- **적용 단계:** 5단계(⑬ EKS 수동 생성 후)
- **역할:** EKS 클러스터 `data` 조회, EKS Pod Identity 역할(`lbc`, `karpenter`, `eso`, `db_backup`, `monitoring`, `fluent_bit` — 신뢰 주체 `pods.eks.amazonaws.com`, `sts:AssumeRole`·`sts:TagSession`) 및 `aws_eks_pod_identity_association`, Karpenter 노드 역할 Access Entry(`EC2_LINUX`)
- **전제:** EKS 관리형 애드온 `eks-pod-identity-agent` 설치 필요. OIDC 공급자 불필요.
- **v0.5 추가/제외:** `monitoring`(Grafana CloudWatch 데이터소스, 읽기 전용)과 `fluent_bit`(앱 로그 → CloudWatch Logs) 역할을 추가했습니다. `keda`는 CPU·웹 요청 스케일러만 쓰므로 역할을 두지 않습니다.
- **주의:** 클러스터가 `destroy`된 상태에서는 `data.aws_eks_cluster` 조회 실패로 `plan`이 실패합니다(`drift.yml`은 클러스터 기동 상태에서 실행).
- **`db_backup`:** AWS 권한 정책 없음. `mysqldump` CronJob/복원 Job이 이 역할 자격 증명으로 `modules/gcp/db` WIF(AWS 공급자)를 통해 GCS 덤프 버킷에 접근합니다.

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | naming 모듈 호출, 컴포넌트 → 역할 이름 매핑 |
| `main.tf` | EKS 클러스터 조회, Karpenter 노드 Access Entry, 컴포넌트별 Pod Identity 역할·연결, 컴포넌트별 인라인 정책(eso/karpenter/lbc/monitoring/fluent_bit) |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- Phase 2(`enable_cluster_resources = true`)에서만 호출됩니다. 클러스터가 없으면 `data.aws_eks_cluster` 조회가 실패합니다.
- `db_backup` 역할에는 AWS 권한이 없습니다. GCP WIF로 페더레이션하는 데만 씁니다.
