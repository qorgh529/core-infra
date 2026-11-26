# `modules/aws/traffic`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 7단계(⑱ `modules/gcp/traffic` 직후, `modules/aws/edge` 2차 재적용 직전)
- **역할:** CloudFront, CloudFront VPC Origin(내부 ALB), `us-east-1` ACM 인증서, Route 53 페일오버 레코드·헬스체크·GCP 인증 CNAME, SNS 알림 토픽, Route 53(`us-east-1`) 및 ALB 5xx CloudWatch 알람
