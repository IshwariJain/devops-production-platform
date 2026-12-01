output "rds_identifier" {
  description = "RDS instance identifier"
  value       = aws_db_instance.postgres.identifier
}

output "rds_endpoint" {
  description = "PostgreSQL connection endpoint including port"
  value       = aws_db_instance.postgres.endpoint
}

output "rds_address" {
  description = "PostgreSQL database hostname"
  value       = aws_db_instance.postgres.address
}

output "rds_port" {
  description = "PostgreSQL database port"
  value       = aws_db_instance.postgres.port
}

output "rds_database_name" {
  description = "PostgreSQL database name"
  value       = aws_db_instance.postgres.db_name
}

output "rds_security_group_id" {
  description = "Security group ID associated with RDS"
  value       = aws_security_group.rds.id
}

output "rds_master_secret_arn" {
  description = "Secrets Manager ARN for the RDS master credentials"
  value       = aws_db_instance.postgres.master_user_secret[0].secret_arn
}
