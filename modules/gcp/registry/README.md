# `modules/gcp/registry`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** CI/CD / **리뷰(부담당):** 네트워크·DR
- **적용 단계:** 3단계(⑧)
- **역할:** Artifact Registry Docker 리포지토리(불변 태그·클린업 정책), GitHub WIF CI 푸시 SA

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | root_name 로컬 (naming은 main.tf) |
| `main.tf` | Artifact Registry Docker 저장소(태그 불변·정리 정책), CI 푸시 SA, 저장소 writer 권한, WIF 가장 권한 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- WIF 풀은 `bootstrap/gcp`가 만들고 `wif_pool_name`으로 전달받습니다.
