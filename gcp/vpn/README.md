# `gcp/vpn`

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 2단계(⑤ 1차 `enable_tunnels = false` → `aws/vpn` → ⑦ 2차 `enable_tunnels = true`)
- **역할:** HA VPN 게이트웨이, Cloud Router(BGP, PSA 대역 커스텀 광고), 외부 피어·터널(2/4)·BGP 피어, 터널 상태 Cloud Monitoring 알람
