locals {
  name_prefix      = "${var.project_name}-${var.subdomain}"
  full_domain      = "${var.subdomain}.${var.root_domain}"
  rstudio_password = data.aws_secretsmanager_secret_version.rstudio.secret_string

  tags = merge(var.common_tags, {
    Project = var.project_name
    Name    = local.name_prefix
  })
}
