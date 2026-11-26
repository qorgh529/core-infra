variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "vpc_id" {
  description = "Existing AWS VPC ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

variable "private_app_subnet_ids" {
  description = "Private app subnet IDs for ElastiCache subnet group (wired from module.vpc in envs/aws-prod)"
  type        = list(string)
}

variable "eks_cluster_security_group_id" {
  description = "EKS cluster/node security group ID allowed to access Redis 6379"
  type        = string
  default     = ""
}

variable "redis_node_type" {
  description = "ElastiCache Valkey(Redis 호환) node type"
  type        = string
  default     = "cache.t3.micro"
}

variable "redis_num_cache_clusters" {
  description = "Number of cache nodes in the replication group"
  type        = number
  default     = 1
}

variable "redis_engine_version" {
  description = "ElastiCache Valkey(Redis 호환) engine version"
  type        = string
  default     = "8.0"
}
