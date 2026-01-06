variable "region" {
  type        = string
  description = "AWS Region (e.g., us-east-1)"
}

variable "project_name" {
  type        = string
  description = "General name for the project"
}

variable "root_domain" {
  type        = string
  description = "The hosted zone name"
}

variable "subdomain" {
  type        = string
  description = "The prefix for the URL"
}

variable "admin_remote_ip" {
  type        = string
  description = "Your IP address in CIDR notation"
  default     = "0.0.0.0/0"
}

variable "docker_image" {
  type        = string
  description = "Docker image to deploy"
}

variable "instance_type" {
  type    = string
  default = "t3.xlarge"
}

variable "container_name" {
  type    = string
  default = "rstudio"
}

variable "rstudio_user" {
  type    = string
  default = "rstudio"
}

variable "rstudio_secret_name" {
  type = string
}

variable "nginx_email" {
  type = string
}

variable "common_tags" {
  type    = map(string)
  default = {}
}