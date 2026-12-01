# [locals.tf] naming 모듈 호출 및 파일 전반에서 쓰는 로컬 값 (이름·태그 규칙 단일화 목적)

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
module "naming" {
  source = "../../naming"

  project       = var.project
  cloud         = "gcp"
  env           = var.env
  dr_role       = "standby"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

# 공지 버킷명(충돌 시 접미사) 및 GKE NEG 연결 여부(Phase 2 + NEG 이름 지정 시)
locals {
  root_name          = "gcp/traffic"
  notice_bucket_name = var.notice_bucket_suffix != "" ? "${module.naming.names.gcp_notice_bucket}-${var.notice_bucket_suffix}" : module.naming.names.gcp_notice_bucket
}

# Phase 2 전용: GKE NEG는 컨트롤러 소유라 수동 GKE 생성 + Ingress 배포 후에만 존재
locals {
  # Phase 2 only: GKE NEG is controller-owned and exists only after manual GKE creation + Ingress deploy
  attach_gke_neg = var.enable_cluster_resources && var.gke_neg_name != ""
}
