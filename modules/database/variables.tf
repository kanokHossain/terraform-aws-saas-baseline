variable "name" {
  description = "Identifier and name prefix."
  type        = string
}

variable "vpc_id" {
  description = "VPC for the database security group."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets for the DB subnet group (at least two AZs)."
  type        = list(string)
}

variable "engine_version" {
  description = "PostgreSQL version, e.g. \"16\" or \"16.4\". pgvector is available on RDS PostgreSQL."
  type        = string
  default     = "16"
}

variable "instance_class" {
  description = "Instance size."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Initial storage in GiB."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Storage autoscaling ceiling in GiB."
  type        = number
  default     = 100
}

variable "db_name" {
  description = "Name of the first database."
  type        = string
  default     = "app"
}

variable "username" {
  description = "Master user name. The password is generated and kept in Secrets Manager."
  type        = string
  default     = "app"
}

variable "multi_az" {
  description = "Standby replica in a second AZ (prod)."
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Automated backup retention."
  type        = number
  default     = 7
}

variable "deletion_protection" {
  description = "Block accidental deletion. Turn off only to tear down."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot on destroy (dev only)."
  type        = bool
  default     = false
}

variable "log_min_duration_ms" {
  description = "Log statements slower than this many milliseconds (-1 disables)."
  type        = number
  default     = 500
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}
