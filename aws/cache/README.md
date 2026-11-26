# `aws/cache`

- **담당:** 데이터 / **리뷰(부담당):** 앱·GKE
- **적용 단계:** 6단계(⑭ `aws/db` 직후)
- **역할:** ElastiCache Valkey(Redis 호환)(세션·캐시, `engine = "valkey"`), 서브넷 그룹, 보안 그룹(EKS SG 체이닝), Secrets Manager 항목(`vetcore/prod/redis`, 실제 값은 콘솔 입력)
