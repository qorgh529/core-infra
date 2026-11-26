# `aws/iam`

- **담당:** EKS / **리뷰(부담당):** CI/CD
- **적용 단계:** 4단계(⑨ 클러스터 수동 생성 전)
- **역할:** EKS 클러스터 IAM 역할, MNG 노드 역할, Karpenter 노드 역할·인스턴스 프로파일·인터럽션 SQS 큐·EventBridge 규칙
- **후속 작업:** 적용 후 `docs/clusters/eks.md` 체크리스트에 따라 EKS 클러스터를 수동 생성하고 `aws/pod-identity`를 적용합니다.
