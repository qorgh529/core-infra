# `aws/irsa`

- **담당:** EKS / **리뷰(부담당):** CI/CD
- **적용 단계:** 5단계(⑬ EKS 수동 생성 후)
- **역할:** EKS OIDC `data` 조회, IRSA 역할(`lbc`, `keda`, `karpenter`, `eso`, `monitoring` — Grafana/CloudWatch 읽기 전용), Karpenter 노드 역할 Access Entry(`EC2_LINUX`)
