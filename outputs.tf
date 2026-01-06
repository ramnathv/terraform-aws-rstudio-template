output "rstudio_access_url" {
  description = "Connect to RStudio here"
  value       = module.rstudio.rstudio_url
}

output "instance_ip" {
  description = "The static IP of the server"
  value       = module.rstudio.public_ip
}
