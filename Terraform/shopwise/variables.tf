# Environment 
variable "region" {
  description = "AWS region"
  type        = string
  default = "us-east-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
}

variable "project_directory" {
  description = "Project directory name"
  type        = string
}