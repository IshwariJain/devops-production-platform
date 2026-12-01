resource "aws_security_group" "rds" {
  name        = "devops-rds-security-group"
  description = "Restricted network access for PostgreSQL RDS"
  vpc_id      = data.aws_vpc.main.id

  tags = {
    Name = "devops-rds-security-group"
  }
}
