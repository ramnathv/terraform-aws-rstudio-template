module "rstudio" {
  source = "./modules/rstudio"

  region              = var.region
  project_name        = var.project_name
  root_domain         = var.root_domain
  subdomain           = var.subdomain
  admin_remote_ip     = var.admin_remote_ip
  docker_image        = var.docker_image
  instance_type       = var.instance_type
  container_name      = var.container_name
  rstudio_user        = var.rstudio_user
  rstudio_secret_name = var.rstudio_secret_name
  nginx_email         = var.nginx_email
  common_tags         = var.common_tags
}