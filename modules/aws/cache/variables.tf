# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# AWS 리전
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

# 기존 VPC ID (module.vpc에서 배선)
variable "vpc_id" {
  description = "Existing AWS VPC ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

# 프라이빗 앱 서브넷 ID 목록 (module.vpc에서 배선)
variable "private_app_subnet_ids" {
  description = "Private app subnet IDs for ElastiCache subnet group (wired from module.vpc in envs/aws-prod)"
  type        = list(string)
}

# RDS/Redis 접근을 허용할 EKS 클러스터 보안그룹 ID (선택)
variable "eks_cluster_security_group_id" {
  description = "EKS cluster/node security group ID allowed to access Redis 6379"
  type        = string
  default     = ""
}

# Valkey 노드 타입
variable "redis_node_type" {
  description = "ElastiCache Valkey(Redis 호환) node type"
  type        = string
  default     = "cache.t3.micro"
}

# 복제 그룹 내 캐시 노드 수
variable "redis_num_cache_clusters" {
  description = "Number of cache nodes in the replication group"
  type        = number
  default     = 1
}

# Valkey 엔진 버전
variable "redis_engine_version" {
  description = "ElastiCache Valkey(Redis 호환) engine version"
  type        = string
  default     = "8.0"
}
