# [providers.tf] 프로바이더 설정 — 리전/프로젝트와 기본 태그(라벨)를 모든 리소스에 자동 적용

# AWS 프로바이더: 리전 지정 + default_tags로 모든 리소스에 공통 태그 자동 부착
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = module.naming.default_tags
  }
}

# Route 53 헬스체크 CloudWatch 메트릭은 us-east-1에만 게시됨 (modules/aws/traffic에 전달)
# AWS 프로바이더: 리전 지정 + default_tags로 모든 리소스에 공통 태그 자동 부착
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = module.naming.default_tags
  }
}
