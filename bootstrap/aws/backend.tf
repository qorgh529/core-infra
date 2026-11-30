# Bootstrap root (partial backend: bucket is injected with -backend-config="bucket=<state bucket>").
# 1. 최초 1회: 아래 backend 블록을 임시로 주석 처리하고 로컬 state로 사람이 apply하여 state S3 버킷과 KMS 키를 생성한다.
# 2. 생성 완료 후 주석을 원복하고
#    `terraform init -migrate-state -backend-config="bucket=<state bucket>"`로 원격 state로 이관한다.

terraform {
  backend "s3" {
    key          = "bootstrap/aws/terraform.tfstate"
    region       = "ap-northeast-2"
    encrypt      = true
    use_lockfile = true
  }
}
