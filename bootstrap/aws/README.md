# `bootstrap/aws`

- **담당:** CI/CD / **리뷰(부담당):** 네트워크·DR
- **적용 단계:** 0단계(①)
- **역할:** Terraform 원격 state S3 버킷(`use_lockfile`), KMS 키, GitHub OIDC 공급자, 읽기 전용 PR plan IAM 역할
- **참고:** 최초 1회는 로컬 state로 생성한 뒤 사람이 `backend.tf` 주석을 해제해 원격 state로 이관합니다.
