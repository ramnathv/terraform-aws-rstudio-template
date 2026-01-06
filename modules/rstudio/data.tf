data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }
}

data "aws_secretsmanager_secret_version" "rstudio" {
  secret_id = var.rstudio_secret_name
}

data "aws_route53_zone" "main" {
  name         = "${var.root_domain}."
  private_zone = false
}