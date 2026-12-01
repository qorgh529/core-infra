# `modules/gcp/vpn`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 2단계(⑤ 1차 `enable_tunnels = false` → `modules/aws/vpn` → ⑦ 2차 `enable_tunnels = true`)
- **역할:** HA VPN 게이트웨이, Cloud Router(BGP, PSA 대역 커스텀 광고), 외부 피어·터널(2/4)·BGP 피어, 터널 상태 Cloud Monitoring 알람

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | root_name 로컬 (naming은 main.tf) |
| `main.tf` | VPC 조회, HA VPN GW, BGP 라우터(1단계), 외부 피어 GW·터널·라우터 인터페이스·BGP 피어(2단계), 터널 다운 알림 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- 2단계 적용입니다. `enable_tunnels = false`로 GW 인터페이스 IP를 먼저 만들고, AWS VPN을 만든 뒤 `true`로 다시 적용합니다.
- AWS 터널 PSK는 `TF_VAR_aws_tunnel_psks`로만 넣습니다.
