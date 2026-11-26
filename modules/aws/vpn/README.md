# `modules/aws/vpn`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 2단계(⑥ `modules/gcp/vpn` 1차 이후)
- **역할:** Customer Gateway, Site-to-Site VPN(기본 2터널, 변수 2/4), VGW 라우트 전파, VPN `TunnelState` CloudWatch 알람
