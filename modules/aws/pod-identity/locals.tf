# [locals.tf] naming 모듈 호출 및 파일 전반에서 쓰는 로컬 값 (이름·태그 규칙 단일화 목적)

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
module "naming" {
  source = "../../naming"

  project       = var.project
  cloud         = "aws"
  env           = var.env
  dr_role       = "primary"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

# 컴포넌트 키 → 표준 역할 이름 매핑 (naming 모듈 출력 사용)
locals {
  pod_identity_role_names = {
    lbc        = module.naming.names.pod_identity_lbc
    karpenter  = module.naming.names.pod_identity_karpenter
    eso        = module.naming.names.pod_identity_eso
    db_backup  = module.naming.names.pod_identity_db_backup
    monitoring = module.naming.names.pod_identity_monitoring
    fluent_bit = module.naming.names.pod_identity_fluent_bit
  }
}
