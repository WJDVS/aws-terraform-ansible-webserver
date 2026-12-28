variable "region" {
  description = "AWS region where resources are created"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name used as a prefix for all resources"
  type        = string
  default     = "aws-terraform-ansible-webserver"
}

variable "instance_type" {
  description = "EC2 instance size"
  type        = string
  default     = "t3.micro"
}

variable "my_ip" {
  description = "Your public IP address in CIDR format, used to restrict SSH"
  type        = string

  validation {
    condition     = can(cidrhost(var.my_ip, 0)) && endswith(var.my_ip, "/32")
    error_message = "my_ip must be a single IPv4 address ending in /32, for example 203.0.113.10/32."
  }
}

variable "key_name" {
  description = "Name of the existing EC2 key pair"
  type        = string
  default     = "aws-terraform-ansible-webserver-key"
}
