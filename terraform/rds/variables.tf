variable "db_identifier" {
  description = "Unique identifier for the RDS instance"
  type        = string
  default     = "devops-production-postgres"
}

variable "db_name" {
  description = "Initial PostgreSQL database name"
  type        = string
  default     = "devops_db"
}

variable "db_username" {
  description = "Master username for PostgreSQL"
  type        = string
  default     = "devops_admin"
}

variable "db_instance_class" {
  description = "RDS instance compute and memory configuration"
  type        = string
  default     = "db.t4g.micro"
}

variable "db_engine_version" {
  description = "PostgreSQL engine major version"
  type        = string
  default     = "16"
}

variable "db_allocated_storage" {
  description = "Allocated database storage in GiB"
  type        = number
  default     = 20
}
