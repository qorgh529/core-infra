# `modules/gcp/vpn`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 2단계(⑤ 1차 `enable_tunnels = false` → `modules/aws/vpn` → ⑦ 2차 `enable_tunnels = true`)
- **역할:** HA VPN 게이트웨이, Cloud Router(BGP, PSA 대역 커스텀 광고), 외부 피어·터널(2/4)·BGP 피어, 터널 상태 Cloud Monitoring 알람
