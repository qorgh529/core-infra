# `gcp/traffic`

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 7단계(⑰ `aws/traffic` 직전; Certificate Manager 인증서는 ⑱ DNS CNAME 반영 후 ACTIVE)
- **역할:** 외부 LB(기본 경로 `default_service`에 `lifecycle { ignore_changes }` 적용), 공지 페이지 GCS 버킷 + Cloud CDN, Certificate Manager, GKE NEG(`data` 조회) 백엔드 서비스, Cloud Monitoring Notification Channel·Uptime Check
