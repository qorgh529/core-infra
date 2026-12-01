# `modules/aws/edge`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 1단계(④-1 최초 적용) → 7단계(⑲ `use_vpc_origin_sg = true` 재적용)
- **역할:** Route 53 퍼블릭 호스팅 영역(`prevent_destroy = true`), `origin.` 리전 ACM 인증서, ALB 보안 그룹(1차 CloudFront Managed Prefix List → 2차 VPC Origin SG 전환)
- **주의:** ⑲ 재적용 전 `plan`에서 `use_vpc_origin_sg`에 따른 SG 규칙 변경만 있는지 확인합니다.

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | naming 모듈 호출, `origin_domain` 로컬 |
| `main.tf` | 데이터 조회(VPC, CloudFront Prefix List), Route 53 Hosted Zone, origin ACM 인증서·DNS 검증, ALB SG 2종(CloudFront용·Route 53 헬스체크용) |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- Hosted Zone은 `prevent_destroy`라 destroy가 차단됩니다.
- `use_vpc_origin_sg` 값에 따라 ALB 443 인바운드 소스가 Prefix List ↔ VPC Origin SG로 바뀝니다.
