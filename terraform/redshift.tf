resource "aws_redshiftserverless_namespace" "main" {
  namespace_name      = "cdebite"
  db_name             = "cdebite"
  admin_username      = "cdeadmin"
  admin_user_password = var.redshift_admin_password
  iam_roles           = [aws_iam_role.redshift_s3.arn]
}

resource "aws_redshiftserverless_workgroup" "main" {
  namespace_name      = aws_redshiftserverless_namespace.main.namespace_name
  workgroup_name      = "cdebite-wg"
  base_capacity       = 8
  publicly_accessible = true
  subnet_ids          = aws_subnet.public[*].id
  security_group_ids  = [aws_security_group.redshift.id]
}

# Cost safety net: stop compute if a week's usage passes 60 RPU-hours
resource "aws_redshiftserverless_usage_limit" "cap" {
  resource_arn  = aws_redshiftserverless_workgroup.main.arn
  usage_type    = "serverless-compute"
  amount        = 60
  period        = "weekly"
  breach_action = "deactivate"
}

output "redshift_endpoint" {
  value = aws_redshiftserverless_workgroup.main.endpoint[0].address
}