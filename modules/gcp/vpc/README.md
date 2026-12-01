# `modules/gcp/vpc`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 1단계(③)
- **역할:** 커스텀 VPC, GKE 서브넷(+보조 대역 `pods`/`services`), PSA(Cloud SQL 피어링·커스텀 라우트 전파), Cloud NAT, 방화벽(IAP SSH·GCP LB 헬스체크 대역), 관리 VM(평소 중지)

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | root_name 로컬 (naming은 main.tf) |
| `main.tf` | 커스텀 VPC, GKE 서브넷(보조 대역), PSA 주소·피어링·경로 교환, NAT 라우터·Cloud NAT, 방화벽(IAP SSH·LB 헬스체크), 관리 VM |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- SSH는 IAP 대역에서만 허용하는 것이 유일한 예외입니다. 관리 VM은 평소 `TERMINATED` 상태로 둡니다.
