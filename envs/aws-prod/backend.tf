terraform {
  backend "s3" {
    bucket       = "vetcore-aws-prod-sec-cmn-s3-tfstate"
    key          = "envs/aws-prod/terraform.tfstate"
    region       = "ap-northeast-2"
    encrypt      = true
    use_lockfile = true
  }
}
