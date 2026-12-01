# `modules/aws/vpn`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 2단계(⑥ `modules/gcp/vpn` 1차 이후)
- **역할:** Customer Gateway, Site-to-Site VPN(기본 2터널, 변수 2/4), VGW 라우트 전파, VPN `TunnelState` CloudWatch 알람

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | root_name 로컬 (naming은 main.tf) |
| `main.tf` | VPC·VGW·라우트 테이블 조회, Customer Gateway, PSK(random_password), Site-to-Site VPN, VGW 경로 전파, TunnelState 알람 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- PSK가 state에 저장되고 `tunnel_psks`(sensitive) 출력으로 GCP 2단계에 전달됩니다. 커밋하지 마세요.
- `vpn_tunnel_count`(2/4)에 따라 CGW·VPN 연결 수가 `count / 2`로 정해집니다.
