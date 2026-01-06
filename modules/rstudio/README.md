# RStudio Module

This Terraform module provisions a containerized RStudio Server instance on AWS with automatic HTTPS support and reverse proxy configuration.

## Overview

The module creates a complete RStudio Server deployment that includes:

- **EC2 Instance**: Amazon Linux 2023 instance running RStudio in Docker
- **Networking**: Security group, Elastic IP, and Route53 DNS record
- **Reverse Proxy**: Nginx configured as reverse proxy with automatic SSL/TLS via Let's Encrypt
- **IAM**: Instance profile with AWS Systems Manager access for secure management
- **Storage**: 100GB GP3 EBS volume and persistent RStudio home directory

## Features

- 🐳 **Containerized**: RStudio deployed via Docker for consistent environments
- 🔒 **Secure**: HTTPS with automatic certificate management via Certbot
- 🌐 **DNS**: Automatic Route53 DNS record creation
- 📊 **Persistent Storage**: Named volume for preserving user files and packages
- 🔑 **IAM Managed**: Uses AWS Secrets Manager for password management
- 🛡️ **Security Hardened**: Restricted network access with configurable admin IP

## Required Inputs

| Name | Description | Type | Example |
|------|-------------|------|---------|
| `region` | AWS region | `string` | `us-east-1` |
| `project_name` | Project identifier for naming resources | `string` | `my-project` |
| `root_domain` | Route53 hosted zone domain | `string` | `example.com` |
| `subdomain` | Subdomain prefix for RStudio URL | `string` | `rstudio` |
| `docker_image` | Docker image URI for RStudio | `string` | `rocker/rstudio:latest` |
| `rstudio_secret_name` | AWS Secrets Manager secret containing RStudio password | `string` | `rstudio-password` |
| `nginx_email` | Email for Let's Encrypt certificate notifications | `string` | `admin@example.com` |

## Optional Inputs

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `admin_remote_ip` | CIDR block for admin HTTPS access | `string` | `0.0.0.0/0` |
| `instance_type` | EC2 instance type | `string` | `t3.xlarge` |
| `container_name` | Docker container name | `string` | `rstudio` |
| `rstudio_user` | RStudio username | `string` | `rstudio` |
| `common_tags` | Common tags for all resources | `map(string)` | `{}` |

## Outputs

| Name | Description |
|------|-------------|
| `public_ip` | Static Elastic IP address of the RStudio instance |
| `rstudio_url` | Full HTTPS URL to access RStudio |

## Prerequisites

1. **AWS Account**: With appropriate permissions to create EC2, IAM, and Route53 resources
2. **Route53 Hosted Zone**: Must exist for the `root_domain`
3. **AWS Secrets Manager**: Secret containing the RStudio password, accessible by EC2 instance
4. **VPC**: Default VPC or specify networking requirements

## Usage

### Basic Example

```hcl
module "rstudio" {
  source = "./modules/rstudio"

  region                = "us-east-1"
  project_name          = "analytics"
  root_domain           = "example.com"
  subdomain             = "rstudio"
  docker_image          = "rocker/rstudio:latest"
  rstudio_secret_name   = "rstudio-password"
  nginx_email           = "admin@example.com"
  admin_remote_ip       = "203.0.113.0/32"
  instance_type         = "t3.xlarge"

  common_tags = {
    Environment = "production"
    Team        = "data-science"
  }
}
```

### Accessing RStudio

Once deployed:

1. Navigate to `https://<subdomain>.<root_domain>` (e.g., `https://rstudio.example.com`)
2. Log in with username `rstudio` and the password from AWS Secrets Manager
3. Your files persist in `/srv/rstudio` on the instance

## Architecture

```
┌─────────────────────────────────────┐
│     Route53 DNS Record              │
│  (rstudio.example.com)              │
└────────────────┬────────────────────┘
                 │
┌────────────────▼────────────────────┐
│        Elastic IP                   │
│    (Static public IP)               │
└────────────────┬────────────────────┘
                 │
┌────────────────▼────────────────────┐
│     Security Group                  │
│  • 80: HTTP (Let's Encrypt)         │
│  • 443: HTTPS (admin IP only)       │
└────────────────┬────────────────────┘
                 │
┌────────────────▼────────────────────┐
│      EC2 Instance                   │
│   (Amazon Linux 2023)               │
│                                     │
│  ┌─────────────────────────────┐   │
│  │  Nginx (reverse proxy)      │   │
│  │  + Certbot (SSL/TLS)        │   │
│  │  + Let's Encrypt            │   │
│  └────────────┬────────────────┘   │
│               │                    │
│  ┌────────────▼────────────────┐   │
│  │  Docker Container           │   │
│  │  • RStudio Server (port 8787)│  │
│  └────────────┬────────────────┘   │
│               │                    │
│  ┌────────────▼────────────────┐   │
│  │  Persistent Storage         │   │
│  │  /srv/rstudio/             │   │
│  └─────────────────────────────┘   │
└─────────────────────────────────────┘
```

## Security Considerations

- **Network Access**: HTTPS is restricted to the `admin_remote_ip` by default (change to restrict further)
- **HTTP Access**: Port 80 remains open globally for Let's Encrypt certificate validation
- **IAM**: EC2 instance uses Systems Manager managed role for secure parameter/secret access
- **Secrets**: RStudio password is stored in AWS Secrets Manager, not in code
- **Docker**: Container runs as non-root user with UID 1000

## Maintenance

### Updating RStudio

To update the RStudio Docker image:

```hcl
module "rstudio" {
  # ... other configuration ...
  docker_image = "rocker/rstudio:latest"
}
```

Then apply the changes. The instance will rebuild with the new image.

### Certificate Renewal

Let's Encrypt certificates are managed by Certbot and automatically renew. Nginx is configured to check for renewals daily.

### Accessing the Instance

Use AWS Systems Manager Session Manager to access the instance without SSH:

```bash
aws ssm start-session --target i-xxxxx
```

## Troubleshooting

### Certificate issues
- Check `/var/log/certbot/` for Certbot logs
- Verify email for Let's Encrypt notifications

### RStudio not accessible
- Verify security group ingress rules
- Check `docker ps` to ensure container is running
- Review `/var/log/nginx/` for reverse proxy errors

### Performance tuning
- Increase `instance_type` for more resources
- Check Docker logs: `docker logs rstudio`

## Costs

Typical monthly costs (us-east-1):
- **EC2 t3.xlarge**: ~$120/month
- **Elastic IP**: Free if associated, $0.05/hour if unassociated
- **Route53**: ~$0.50/month for single domain
- **Storage (100GB GP3)**: ~$8/month

**Estimated total**: ~$130/month

## Files

- `compute.tf` - EC2 instance, Elastic IP, and block device configuration
- `iam.tf` - IAM role and instance profile for Systems Manager access
- `network.tf` - Security group and Route53 DNS record
- `data.tf` - Data sources (AMI lookup, Route53 zone, Secrets Manager)
- `locals.tf` - Local variable calculations and tag management
- `variables.tf` - Input variables definition
- `outputs.tf` - Output values
- `user_data.sh` - Instance initialization script (Docker, Nginx, Certbot setup)

## Related Modules

This module is typically used with a parent Terraform configuration that manages:
- AWS provider configuration
- Secrets Manager secret creation
- Route53 hosted zone setup
