# Terraform AWS RStudio Template

A production-ready Terraform template for deploying RStudio Server on AWS with automatic HTTPS, DNS management, and persistent storage.

## Quick Start

### Prerequisites

- **Terraform**: >= 1.3
- **AWS CLI**: Configured with appropriate credentials
- **AWS Account**: With permissions to create EC2, IAM, Route53, and Secrets Manager resources
- **Route53 Hosted Zone**: For your root domain (e.g., `example.com`)
- **Docker Image**: Access to RStudio Docker image (e.g., `rocker/rstudio:latest`)

### Step 1: Prepare AWS Secrets Manager

Create a secret containing the RStudio password:

```bash
aws secretsmanager create-secret \
  --name rstudio-password \
  --secret-string "your-secure-password"
```

### Step 2: Create terraform.tfvars

```hcl
region              = "us-east-1"
project_name        = "my-analytics"
root_domain         = "example.com"
subdomain           = "rstudio"
admin_remote_ip     = "203.0.113.0/32"  # Your IP in CIDR notation
docker_image        = "rocker/rstudio:4.3"
instance_type       = "t3.xlarge"
container_name      = "rstudio"
rstudio_user        = "rstudio"
rstudio_secret_name = "rstudio-password"
nginx_email         = "admin@example.com"

common_tags = {
  Environment = "production"
  ManagedBy   = "terraform"
  Team        = "data-science"
}
```

### Step 3: Deploy

```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply the configuration
terraform apply
```

### Step 4: Access RStudio

After deployment completes (5-10 minutes):

1. Get the access URL from Terraform output:
   ```bash
   terraform output rstudio_access_url
   ```

2. Navigate to the URL in your browser (e.g., `https://rstudio.example.com`)

3. Log in with:
   - Username: `rstudio`
   - Password: The value from your Secrets Manager secret

## Configuration

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `region` | AWS region for deployment | `us-east-1` |
| `project_name` | Project identifier for resource naming | `my-project` |
| `root_domain` | Route53 hosted zone domain | `example.com` |
| `subdomain` | Subdomain for RStudio access | `rstudio` |
| `docker_image` | Docker image to deploy | `rocker/rstudio:latest` |
| `rstudio_secret_name` | AWS Secrets Manager secret name | `rstudio-password` |
| `nginx_email` | Email for Let's Encrypt notifications | `admin@example.com` |

### Optional Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `admin_remote_ip` | CIDR for HTTPS access (restrict to your IP) | `0.0.0.0/0` |
| `instance_type` | EC2 instance type | `t3.xlarge` |
| `container_name` | Docker container name | `rstudio` |
| `rstudio_user` | RStudio container username | `rstudio` |
| `common_tags` | Tags for all resources | `{}` |

See [modules/rstudio/README.md](modules/rstudio/README.md) for detailed module-level configuration.

## Architecture

```
Terraform Root Module (this project)
│
├── Calls
│   └── modules/rstudio/
│       ├── Computes: EC2 instance, Elastic IP, storage
│       ├── Networks: Security groups, Route53 records
│       ├── IAM: Instance profile, assume roles
│       └── Deploys: RStudio in Docker + Nginx + Certbot
│
├── Manages inputs via
│   ├── variables.tf (input variable definitions)
│   └── terraform.tfvars (actual values)
│
└── Provides outputs
    ├── rstudio_access_url (https://rstudio.example.com)
    └── instance_ip (Elastic IP address)
```

## Project Structure

```
.
├── README.md                          # This file
├── main.tf                            # Root module definition
├── variables.tf                       # Input variable declarations
├── outputs.tf                         # Output value declarations
├── providers.tf                       # Provider configuration
├── terraform.tfvars.example           # Example variable values (optional)
├── .gitignore                         # Git ignore rules
│
└── modules/
    └── rstudio/                       # RStudio deployment module
        ├── README.md                  # Module documentation
        ├── compute.tf                 # EC2 resources
        ├── iam.tf                     # IAM resources
        ├── network.tf                 # VPC & security resources
        ├── data.tf                    # Data sources
        ├── locals.tf                  # Local variables
        ├── variables.tf               # Module input variables
        ├── outputs.tf                 # Module outputs
        └── user_data.sh               # Instance initialization script
```

## Outputs

After applying, Terraform provides:

```bash
$ terraform output

instance_ip = "203.0.113.45"
rstudio_access_url = "https://rstudio.example.com"
```

Get individual outputs:

```bash
terraform output rstudio_access_url
terraform output instance_ip
```

## Managing Your Deployment

### View Infrastructure

```bash
# List all resources created
terraform state list

# Show detailed resource information
terraform state show module.rstudio.aws_instance.rstudio

# View the deployment plan without applying
terraform plan
```

### Modify Configuration

To update settings, edit `terraform.tfvars` and apply:

```bash
# Update the RStudio Docker image version
# Edit terraform.tfvars, then:
terraform apply
```

### Destroy Infrastructure

To remove all AWS resources:

```bash
terraform destroy
```

**Warning**: This will delete the EC2 instance and associated resources. Ensure data backups exist first.

## Accessing the Server

### Via Web Browser

Navigate to the output URL:
```
https://rstudio.example.com
```

### Via SSH (using Systems Manager)

```bash
# Find instance ID
INSTANCE_ID=$(terraform output -raw instance_ip | xargs -I {} aws ec2 describe-instances \
  --filters "Name=network-interface.association.public-ip,Values={}" \
  --query 'Reservations[0].Instances[0].InstanceId' --output text)

# Start session
aws ssm start-session --target $INSTANCE_ID
```

### Docker Container Access

Once logged into the instance:

```bash
# View running containers
docker ps

# Check container logs
docker logs rstudio

# Access RStudio container shell
docker exec -it rstudio /bin/bash
```

## Troubleshooting

### Deployment hangs or fails

- Check AWS console for EC2 instance status
- Review user data logs: `/var/log/cloud-init-output.log`
- Verify the Secrets Manager secret exists and has correct permissions

### Cannot access RStudio (timeout)

1. Verify security group rules:
   ```bash
   aws ec2 describe-security-groups --group-ids $(terraform state show \
     module.rstudio.aws_security_group.rstudio_sg -json | jq -r '.id')
   ```

2. Check if your IP is allowed:
   - If `admin_remote_ip = "0.0.0.0/0"`: HTTPS should be open globally
   - If restricted to your IP: verify CIDR notation (e.g., `203.0.113.45/32`)

3. Test connectivity:
   ```bash
   curl -v https://rstudio.example.com
   ```

### Certificate issues (HTTPS)

- SSH to the instance and check Certbot logs:
  ```bash
  cat /var/log/certbot/letsencrypt.log
  ```

- Common causes:
  - DNS not propagated yet (wait 5-10 minutes)
  - Port 80 blocked (required for Let's Encrypt validation)
  - Invalid email in `nginx_email`

### Container not running

SSH to the instance and check:

```bash
docker logs rstudio
docker ps -a
systemctl status docker
```

## Cost Estimation

### Typical Monthly Costs (us-east-1)

| Resource | Cost | Notes |
|----------|------|-------|
| EC2 t3.xlarge (on-demand) | ~$120 | Adjust instance type for your needs |
| Elastic IP (associated) | Free | Free if always associated |
| EBS 100GB GP3 | ~$8 | Default volume size |
| Route53 | ~$0.50 | Single hosted zone |
| Data transfer | Varies | Usually minimal |
| **Total** | **~$130** | Excluding data transfer |

### Cost Optimization Tips

- Use **t3.medium** for light workloads (~$30/month vs $120)
- Enable **Auto-Stop**: Terraform can stop instance on schedule
- Use **Spot Instances**: Save ~70% with interrupted availability
- Monitor with CloudWatch: Identify unused capacity

## Best Practices

### Security

- ✅ Restrict `admin_remote_ip` to your IP, not `0.0.0.0/0` in production
- ✅ Use strong passwords (20+ characters, mixed case, symbols)
- ✅ Rotate RStudio password in Secrets Manager regularly
- ✅ Enable VPC Flow Logs for network monitoring
- ✅ Audit who can access Secrets Manager secret

### Operations

- ✅ Tag all resources with `common_tags` for cost tracking
- ✅ Use `terraform.tfvars` (gitignored) for sensitive values
- ✅ Commit `terraform.lock.hcl` for provider version consistency
- ✅ Store Terraform state remotely (S3 + DynamoDB lock)
- ✅ Enable MFA delete on state bucket

### Data Management

- ✅ Backup `/srv/rstudio` regularly (contains user files and packages)
- ✅ Use AWS Backup for EBS snapshots
- ✅ Monitor disk usage: `df -h /srv/rstudio`
- ✅ Consider S3 for shared data/project storage

## Remote State Management

For production, store Terraform state in S3 with locking:

Create `backend.tf`:
```hcl
terraform {
  backend "s3" {
    bucket         = "my-terraform-state"
    key            = "rstudio/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}
```

Then run:
```bash
terraform init
```

## Customization

### Changing Instance Type

Edit `terraform.tfvars`:
```hcl
instance_type = "t3.2xlarge"  # 8 vCPU, 32GB RAM
```

Then apply:
```bash
terraform apply
```

Instance will be recreated with new type.

### Using a Custom Docker Image

```hcl
docker_image = "your-account.dkr.ecr.us-east-1.amazonaws.com/rstudio:custom"
```

### Adding R Packages

Modify the `user_data.sh` in `modules/rstudio/` or install after deployment via RStudio console.

## Maintenance

### Updates

- **Terraform provider**: Update `providers.tf` for new AWS features
- **RStudio version**: Update `docker_image` variable
- **OS packages**: SSH to instance and run `dnf update -y`

### Monitoring

Monitor your instance health:
```bash
# Check CPU usage
aws cloudwatch get-metric-statistics \
  --namespace AWS/EC2 \
  --metric-name CPUUtilization \
  --dimensions Name=InstanceId,Value=$INSTANCE_ID \
  --start-time 2026-01-05T00:00:00Z \
  --end-time 2026-01-06T00:00:00Z \
  --period 3600 \
  --statistics Average
```

## Support & Documentation

- [Terraform AWS Provider Docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [RStudio Server Documentation](https://docs.rstudio.com/connect/admin/appendix-configuration/)
- [Module Documentation](./modules/rstudio/README.md)
- [Rocker Project](https://www.rocker-project.org/)

## License

This template is provided as-is. Modify freely for your use case.

## Contributing

Issues and improvements welcome. Please test changes locally before submitting.

---

**Created**: January 2026  
**Terraform Version**: >= 1.3  
**AWS Provider Version**: ~> 6.27
