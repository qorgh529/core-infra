# `modules/gcp/vpc`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 1단계(③)
- **역할:** 커스텀 VPC, GKE 서브넷(+보조 대역 `pods`/`services`), PSA(Cloud SQL 피어링·커스텀 라우트 전파), Cloud NAT, 방화벽(IAP SSH·GCP LB 헬스체크 대역), 관리 VM(평소 중지)
