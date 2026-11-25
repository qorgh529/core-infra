# Bootstrap root:
# 1. 최초 1회는 로컬 state로 사람이 apply하여 state S3 버킷과 KMS 키를 생성한다.
# 2. 생성 완료 후 아래 backend 블록의 주석을 해제하고
#    `terraform init -migrate-state`로 사람이 원격 state로 이관한다.
#
# terraform {
#   backend "s3" {
#     bucket       = "vetcore-aws-prod-sec-cmn-s3-tfstate"
#     key          = "aws/bootstrap/terraform.tfstate"
#     region       = "ap-northeast-2"
#     encrypt      = true
#     use_lockfile = true
#   }
# }
