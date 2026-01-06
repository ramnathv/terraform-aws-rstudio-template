resource "aws_security_group" "rstudio_sg" {
  name        = "${local.name_prefix}-sg"
  description = "Inbound access for RStudio"

  ingress {
    description = "HTTP validation"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Admin HTTPS access"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.admin_remote_ip]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = local.tags
}

resource "aws_route53_record" "rstudio" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = local.full_domain
  type    = "A"
  ttl     = 300
  records = [aws_eip.rstudio_eip.public_ip]
}