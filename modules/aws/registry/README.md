# `modules/aws/registry`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** CI/CD / **리뷰(부담당):** 네트워크·DR
- **적용 단계:** 3단계(⑧)
- **역할:** ECR 리포지토리(`vetcore/web`, `vetcore/was`, 불변 태그), 수명주기 정책, GitHub OIDC CI 푸시 역할

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | root_name 로컬 (naming은 main.tf) |
| `main.tf` | ECR 저장소(was, web; 태그 불변·푸시 시 스캔), 수명주기 정책, GitHub OIDC 공급자 조회, CI 푸시 역할·정책 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- OIDC 공급자는 `bootstrap/aws`가 만듭니다. 여기서는 조회만 합니다.
