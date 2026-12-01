# =============================================================================
# bootstrap/aws — AWS provider 설정
# =============================================================================

# [기본 provider] 서울 리전(var.aws_region)에 state 버킷·KMS·IAM 리소스를 생성
# - default_tags: modules/naming 의 공통 태그 8개(project·env·cloud·dr_role·team·owner·cost_center·managed_by)를
#   이 루트의 모든 AWS 리소스에 자동 부착 → 리소스마다 태그를 반복하지 않고 누락을 막음
# - 나머지 필수 태그 tier·lifecycle 은 main.tf 에서 module.naming.tier_tags["cmn"] 으로 리소스마다 붙임
#   (합계 필수 태그 10개, .tflint.hcl 의 aws_resource_missing_tags 목록과 같음)
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = module.naming.default_tags
  }
}
