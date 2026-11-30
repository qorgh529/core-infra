data "aws_vpc" "this" {
  id = var.vpc_id
}

resource "aws_elasticache_subnet_group" "this" {
  name        = module.naming.names.redis_sng
  description = "Private subnets for VetCore ElastiCache Valkey (Redis-compatible)"
  subnet_ids  = var.private_app_subnet_ids

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.redis_sng
  })
}

resource "aws_security_group" "redis" {
  name        = module.naming.names.redis_sg
  description = "Allow Redis 6379 strictly from EKS security group"
  vpc_id      = data.aws_vpc.this.id

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.redis_sg
  })
}

resource "aws_vpc_security_group_ingress_rule" "from_eks" {
  count = var.eks_cluster_security_group_id != "" ? 1 : 0

  security_group_id            = aws_security_group.redis.id
  description                  = "Redis 6379 from EKS cluster/node security group"
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  referenced_security_group_id = var.eks_cluster_security_group_id
}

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
resource "aws_secretsmanager_secret" "redis" {
  name        = module.naming.names.aws_secret_redis
  description = "ElastiCache Valkey (Redis-compatible) connection metadata for VetCore WAS (value entered in console)"

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.aws_secret_redis
  })
}
