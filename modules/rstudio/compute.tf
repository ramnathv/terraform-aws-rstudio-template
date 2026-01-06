resource "aws_instance" "rstudio" {
  ami                         = data.aws_ami.amazon_linux_2023.id
  instance_type               = var.instance_type
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.rstudio_sg.id]
  iam_instance_profile        = aws_iam_instance_profile.ssm_profile.name
  user_data_replace_on_change = true

  user_data = templatefile("${path.module}/user_data.sh", {
    docker_image     = var.docker_image
    container_name   = var.container_name
    rstudio_user     = var.rstudio_user
    rstudio_password = local.rstudio_password
    server_name      = local.full_domain
    nginx_email      = var.nginx_email
  })

  root_block_device {
    volume_size = 100
    volume_type = "gp3"
  }

  tags = local.tags
}

resource "aws_eip" "rstudio_eip" {
  domain = "vpc"
  tags   = local.tags
}

resource "aws_eip_association" "rstudio_eip_assoc" {
  instance_id   = aws_instance.rstudio.id
  allocation_id = aws_eip.rstudio_eip.id
}