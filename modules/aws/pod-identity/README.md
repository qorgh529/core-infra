# `modules/aws/pod-identity`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** EKS / **리뷰(부담당):** CI/CD
- **적용 단계:** 5단계(⑬ EKS 수동 생성 후)
- **역할:** EKS 클러스터 `data` 조회, EKS Pod Identity 역할(`lbc`, `karpenter`, `eso`, `db_backup` — 신뢰 주체 `pods.eks.amazonaws.com`, `sts:AssumeRole`·`sts:TagSession`) 및 `aws_eks_pod_identity_association`, Karpenter 노드 역할 Access Entry(`EC2_LINUX`)
- **전제:** EKS 관리형 애드온 `eks-pod-identity-agent` 설치 필요. OIDC 공급자 불필요.
- **제외:** `monitoring`(Prometheus Agent → VPN `remote_write`, AWS API 미사용), `keda`(CPU/Cron 스케일러만 사용) 역할은 v3 결정에 따라 제거.
- **주의:** 클러스터가 `destroy`된 상태에서는 `data.aws_eks_cluster` 조회 실패로 `plan`이 실패합니다(`drift.yml`은 클러스터 기동 상태에서 실행).
- **`db_backup`:** AWS 권한 정책 없음. `mysqldump` CronJob/복원 Job이 이 역할 자격 증명으로 `modules/gcp/db` WIF(AWS 공급자)를 통해 GCS 덤프 버킷에 접근합니다.
