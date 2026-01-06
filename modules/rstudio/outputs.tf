output "public_ip" {
  value       = aws_eip.rstudio_eip.public_ip
  description = "The static public IP address (Elastic IP) for the RStudio server."
}

output "rstudio_url" {
  value = "https://${var.subdomain}.internal.cbcv.io"
}