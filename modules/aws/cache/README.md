# `modules/aws/cache`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 데이터 / **리뷰(부담당):** 앱·GKE
- **적용 단계:** 6단계(⑭ `modules/aws/db` 직후)
- **역할:** ElastiCache Valkey(Redis 호환)(세션·캐시, `engine = "valkey"`), 서브넷 그룹, 보안 그룹(EKS SG 체이닝), Secrets Manager 항목(`vetcore/prod/redis`, 실제 값은 콘솔 입력)
