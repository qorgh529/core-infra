# Partial backend: bucket is injected with -backend-config="bucket=<state bucket>".
terraform {
  backend "s3" {
    key          = "envs/aws-prod/terraform.tfstate"
    region       = "ap-northeast-2"
    encrypt      = true
    use_lockfile = true
  }
}
