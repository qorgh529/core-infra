# =============================================================================
# common_variables.tf — 모든 루트·Child Module 공통 변수 (공통 태그 값)
# - 이 파일은 루트·Child Module·modules/naming 의 모든 common_variables.tf 에 바이트 단위로 같은 내용으로 둡니다.
#   한 곳을 고치면 전부 똑같이 복사하세요 (make check-common-vars 가 sha256 해시로 검사).
# - 왜 공유하나: 모든 리소스의 이름 접두사·태그가 같은 값에서 나와야 비용 집계·소유자 추적이 어긋나지 않음
# - 값은 modules/naming 으로 넘겨 default_tags·tier_tags·names 를 만드는 데 쓰입니다.
# =============================================================================

# 프로젝트 식별자 → 이름 접두사(<project>-<cloud>-<env>)·project 태그
variable "project" {
  description = "Project identifier"
  type        = string
  default     = "vetcore"
}

# 환경 식별자. 클라우드 리소스는 prod 로 통일 (naming-convention.md)
variable "env" {
  description = "Cloud resource environment identifier (prod by default per naming-convention.md)"
  type        = string
  default     = "prod"
}

# 리소스를 맡는 팀 → team 태그 (태그 값이므로 소문자)
variable "team" {
  description = "Owning team identifier"
  type        = string
  default     = "aws2-core"
}

# 관리 책임 주체 → owner 태그 (개인 실명 대신 역할·그룹 이름)
variable "owner" {
  description = "Default owner identifier for this root (lowercase)"
  type        = string
  default     = "platform"
}

# 비용 정산 단위 → cost_center 태그 (비용 리포트 집계 기준)
variable "cost_center" {
  description = "Cost center identifier"
  type        = string
  default     = "aws-team2-core"
}

# 프로비저닝 도구 → managed_by 태그 (콘솔 수동 생성 리소스와 구분)
variable "managed_by" {
  description = "Provisioning tool identifier"
  type        = string
  default     = "terraform"
}

# 수명주기 → lifecycle 태그 (persistent: 상시 유지, test: 정리 대상)
# - lifecycle 은 Terraform 예약어라 변수명은 lifecycle_tag, 태그 키는 lifecycle
variable "lifecycle_tag" {
  description = "Default lifecycle tag value (persistent or test)"
  type        = string
  default     = "persistent"
}
