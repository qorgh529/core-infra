# `modules/aws/traffic`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 7단계(⑱ `modules/gcp/traffic` 직후, `modules/aws/edge` 2차 재적용 직전)
- **역할:** CloudFront, CloudFront VPC Origin(내부 ALB), `us-east-1` ACM 인증서, Route 53 페일오버 레코드·헬스체크·GCP 인증 CNAME, SNS 알림 토픽, Route 53(`us-east-1`) 및 ALB 5xx CloudWatch 알람

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | naming 모듈 호출, root_name 로컬 |
| `main.tf` | us-east-1 ACM, CloudFront VPC Origin·배포, GCP 인증 CNAME, Route 53 헬스체크·페일오버/DR 레코드, SNS 토픽 2개(리전·us-east-1), CloudWatch 알람 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- `aws.us_east_1` 프로바이더 별칭을 받아야 합니다. CloudFront 인증서와 Route 53 헬스체크 메트릭이 us-east-1에만 있기 때문입니다.
- `enable_cloudfront`·`enable_failover_dns`·`enable_alb_5xx_alarm`으로 단계적으로 켭니다.
