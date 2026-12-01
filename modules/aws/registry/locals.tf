# [locals.tf] 모듈 식별용 root_name 로컬 값 (naming 모듈 호출은 main.tf에 있음)
# Root-level locals (naming module lives in main.tf)
locals {
  root_name = "modules/aws/registry"
}
