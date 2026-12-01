# [backend.tf] 원격 state 백엔드 설정 (버킷명은 -backend-config로 주입, 코드에 하드코딩하지 않음)
# Partial backend: bucket is injected with -backend-config="bucket=<state bucket>".
# [encrypt 를 일부러 쓰지 않는 이유 — SSE-KMS 유지]
# - kms_key_id 없이 encrypt = true 를 넣으면 Terraform 이 업로드 때 AES256(SSE-S3) 헤더를 강제해
#   버킷 기본 암호화(SSE-KMS, bootstrap/aws 가 만든 KMS 키)를 덮어씀
# - encrypt 를 생략하면 S3 버킷 기본 암호화가 자동 적용돼 state·.tflock 모두 우리 KMS 키로 암호화됨
terraform {
  backend "s3" {
    key          = "envs/aws-prod/terraform.tfstate"
    region       = "ap-northeast-2"
    use_lockfile = true
  }
}
