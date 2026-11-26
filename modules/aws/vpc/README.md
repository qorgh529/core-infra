# `modules/aws/vpc`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 1단계(④)
- **역할:** VPC, 퍼블릭·프라이빗 앱(`internal-elb`, `karpenter.sh/discovery` 태그)·프라이빗 DB 서브넷, IGW, NAT, 라우트 테이블, VGW, 관리 EC2(SSM 전용), DR 장애 주입용 Route 53 DNS Firewall 규칙 그룹
