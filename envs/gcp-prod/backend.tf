# [backend.tf] 원격 state 백엔드 설정 (버킷명은 -backend-config로 주입, 코드에 하드코딩하지 않음)
# Partial backend: bucket is injected with -backend-config="bucket=<state bucket>".
terraform {
  backend "gcs" {
    prefix = "envs/gcp-prod"
  }
}
