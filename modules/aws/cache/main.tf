# [main.tf] 이 디렉터리의 핵심 리소스 정의

# 모듈 입력 vpc_id로 기존 VPC를 조회 (CIDR 등 속성 참조용, 생성하지 않음)
data "aws_vpc" "this" {
  id = var.vpc_id
}

# 캐시 노드를 프라이빗 앱 서브넷에만 배치하기 위한 서브넷 그룹
resource "aws_elasticache_subnet_group" "this" {
  name        = module.naming.names.redis_sng
  description = "Private subnets for VetCore ElastiCache Valkey (Redis-compatible)"
  subnet_ids  = var.private_app_subnet_ids

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.redis_sng
  })
}

# Redis 전용 보안그룹 (인라인 규칙 없이 별도 rule 리소스로 관리)
resource "aws_security_group" "redis" {
  name        = module.naming.names.redis_sg
  description = "Allow Redis 6379 strictly from EKS security group"
  vpc_id      = data.aws_vpc.this.id

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.redis_sg
  })
}

# EKS 보안그룹에서 오는 트래픽만 허용 (최소 권한)
resource "aws_vpc_security_group_ingress_rule" "from_eks" {
  count = var.eks_cluster_security_group_id != "" ? 1 : 0

  security_group_id            = aws_security_group.redis.id
  description                  = "Redis 6379 from EKS cluster/node security group"
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  referenced_security_group_id = var.eks_cluster_security_group_id
}

# Valkey 복제 그룹: 세션·애플리케이션 캐시 (전송/저장 암호화 설정 포함)
resource "aws_elasticache_replication_group" "this" {
  replication_group_id       = module.naming.names.redis_session
  description                = "VetCore session and application cache"
  engine                     = "valkey"
  engine_version             = var.redis_engine_version
  node_type                  = var.redis_node_type
  num_cache_clusters         = var.redis_num_cache_clusters
  port                       = 6379
  subnet_group_name          = aws_elasticache_subnet_group.this.name
  security_group_ids         = [aws_security_group.redis.id]
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.redis_session
  })
}

# Secret metadata entry only (actual endpoint/token populated in console; synced via ESO)
# 접속 정보 시크릿 껍데기만 생성 — 값은 콘솔 입력 후 ESO로 동기화 (state에 비밀값 미저장)
resource "aws_secretsmanager_secret" "redis" {
  name        = module.naming.names.aws_secret_redis
  description = "ElastiCache Valkey (Redis-compatible) connection metadata for VetCore WAS (value entered in console)"

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.aws_secret_redis
  })
}
