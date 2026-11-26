# `modules/gcp/traffic`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 7단계(⑰ `modules/aws/traffic` 직전; Certificate Manager 인증서는 ⑱ DNS CNAME 반영 후 ACTIVE)
- **역할:** 외부 LB(기본 경로 `default_service`에 `lifecycle { ignore_changes }` 적용), 공지 페이지 GCS 버킷 + Cloud CDN, Certificate Manager, GKE NEG(`data` 조회) 백엔드 서비스, Cloud Monitoring Notification Channel·Uptime Check
