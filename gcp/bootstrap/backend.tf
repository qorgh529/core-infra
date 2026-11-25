# Bootstrap root:
# 1. 최초 1회는 로컬 state로 사람이 apply하여 state GCS 버킷과 WIF 풀/공급자를 생성한다.
# 2. 생성 완료 후 아래 backend 블록의 주석을 해제하고
#    `terraform init -migrate-state`로 사람이 원격 state로 이관한다.
# 3. 신규 프로젝트는 생성 전 조직 정책 `compute.skipDefaultNetworkCreation`을 적용하고,
#    기존 프로젝트는 Compute API 활성화 직후 `default` VPC 및 방화벽 규칙을 확인·삭제한다 (거버넌스 3.1).
#
# terraform {
#   backend "gcs" {
#     bucket = "vetcore-gcp-prod-sec-cmn-gcs-tfstate"
#     prefix = "gcp/bootstrap"
#   }
# }
