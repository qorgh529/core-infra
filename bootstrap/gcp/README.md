# `bootstrap/gcp`

- **담당:** CI/CD / **리뷰(부담당):** 네트워크·DR
- **적용 단계:** 0단계(②)
- **역할:** Terraform 원격 state GCS 버킷, 필수 GCP API 활성화, Workload Identity Federation 풀·GitHub 공급자, 읽기 전용 PR plan SA
- **참고:** 최초 1회는 로컬 state로 생성한 뒤 사람이 `backend.tf` 주석을 해제해 원격 state로 이관합니다.
