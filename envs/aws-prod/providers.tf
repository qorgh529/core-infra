provider "aws" {
  region = var.aws_region

  default_tags {
    tags = module.naming.default_tags
  }
}

# Route 53 Health Check CloudWatch metrics are published exclusively in us-east-1 (passed to modules/aws/traffic)
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = module.naming.default_tags
  }
}
