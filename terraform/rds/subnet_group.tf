resource "aws_db_subnet_group" "main" {
  name        = "devops-rds-subnet-group"
  description = "Private subnet group for PostgreSQL RDS"

  subnet_ids = [
    data.aws_subnet.private_a.id,
    data.aws_subnet.private_b.id
  ]

  tags = {
    Name = "devops-rds-subnet-group"
  }
}
