variable "my_ip_cidr" {
  description = "My public IP in CIDR form, e.g. 203.0.113.10/32"
  type        = string
}

variable "redshift_admin_password" {
  description = "Admin password for Redshift"
  type        = string
  sensitive   = true
}