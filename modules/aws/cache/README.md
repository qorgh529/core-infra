# `modules/aws/cache`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 데이터 / **리뷰(부담당):** 앱·GKE
- **적용 단계:** 6단계(⑭ `modules/aws/db` 직후)
- **역할:** ElastiCache Valkey(Redis 호환)(세션·캐시, `engine = "valkey"`), 서브넷 그룹, 보안 그룹(EKS SG 체이닝), Secrets Manager 항목(`vetcore/prod/redis`, 실제 값은 콘솔 입력)

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | naming 모듈 호출 |
| `main.tf` | ElastiCache Valkey 복제 그룹·서브넷 그룹·Redis SG(EKS SG에서만 6379)·접속 정보 시크릿 껍데기 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- 저장·전송 암호화 활성. 접근은 `eks_cluster_security_group_id` 하나로만 허용합니다.
- 시크릿 값(엔드포인트·토큰)은 Terraform이 쓰지 않습니다. 콘솔에서 입력하고 ESO로 동기화합니다.
