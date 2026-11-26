# `modules/aws/edge`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 1단계(④-1 최초 적용) → 7단계(⑲ `use_vpc_origin_sg = true` 재적용)
- **역할:** Route 53 퍼블릭 호스팅 영역(`prevent_destroy = true`), `origin.` 리전 ACM 인증서, ALB 보안 그룹(1차 CloudFront Managed Prefix List → 2차 VPC Origin SG 전환)
- **주의:** ⑲ 재적용 전 `plan`에서 `use_vpc_origin_sg`에 따른 SG 규칙 변경만 있는지 확인합니다.
