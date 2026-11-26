terraform {
  backend "s3" {
    bucket       = "vetcore-aws-prod-sec-cmn-s3-tfstate"
    key          = "aws/pod-identity/terraform.tfstate"
    region       = "ap-northeast-2"
    encrypt      = true
    use_lockfile = true
  }
}
