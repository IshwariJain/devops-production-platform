resource "aws_security_group" "rds" {
  name        = "devops-rds-security-group"
  description = "Restricted network access for PostgreSQL RDS"
  vpc_id      = data.aws_vpc.main.id

  tags = {
    Name = "devops-rds-security-group"
  }
}

data "aws_eks_cluster" "main" {
  name = "devops-production-eks"
}

resource "aws_vpc_security_group_ingress_rule" "eks_to_rds" {
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = data.aws_eks_cluster.main.vpc_config[0].cluster_security_group_id

  description = "Allow PostgreSQL access from EKS workers"
  ip_protocol = "tcp"
  from_port   = 5432
  to_port     = 5432
}
