# [backend.tf] 원격 state 백엔드 설정 (버킷명은 -backend-config로 주입, 코드에 하드코딩하지 않음)
# Bootstrap root (partial backend: bucket is injected with -backend-config="bucket=<state bucket>").
# 1. 최초 1회: 아래 backend 블록을 임시로 주석 처리하고 로컬 state로 사람이 apply하여 state GCS 버킷과 WIF 풀/공급자를 생성한다.
# 2. 생성 완료 후 주석을 원복하고
#    `terraform init -migrate-state -backend-config="bucket=<state bucket>"`로 원격 state로 이관한다.
# 3. 신규 프로젝트는 생성 전 조직 정책 `compute.skipDefaultNetworkCreation`을 적용하고,
#    기존 프로젝트는 Compute API 활성화 직후 `default` VPC 및 방화벽 규칙을 확인·삭제한다 (거버넌스 3.1).

# Terraform 최소 버전과 프로바이더 소스·버전 제약 (major 업그레이드는 plan 검증 후에만 상향)
terraform {
  backend "gcs" {
    prefix = "bootstrap/gcp"
  }
}
