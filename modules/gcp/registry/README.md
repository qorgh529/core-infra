# `modules/gcp/registry`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** CI/CD / **리뷰(부담당):** 네트워크·DR
- **적용 단계:** 3단계(⑧)
- **역할:** Artifact Registry Docker 리포지토리(불변 태그·클린업 정책), GitHub WIF CI 푸시 SA
