# `modules/aws/registry`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** CI/CD / **리뷰(부담당):** 네트워크·DR
- **적용 단계:** 3단계(⑧)
- **역할:** ECR 리포지토리(`vetcore/web`, `vetcore/was`, 불변 태그), 수명주기 정책, GitHub OIDC CI 푸시 역할
