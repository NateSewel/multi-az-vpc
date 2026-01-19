# Production Terraform Infrastructure

Production-grade AWS infrastructure for a high-availability application.

## Infrastructure Components
- **VPC**: 2 Public Subnets, 2 Private Subnets, NAT Gateway, IGW.
- **ALB**: Internet-facing Load Balancer with Target Group on port 80.
- **ASG**: Auto Scaling Group in private subnets with CPU Target Tracking.
- **Security**: OIDC for GitHub Actions, strict Security Group rules.
- **Storage**: Private S3 bucket with versioning and AES256 encryption.

## Prerequisites
1. **S3 Bucket**: Pre-create `s3-tfstate-nate247` in `us-east-1` for state storage.
2. **Terraform**: v1.14.3 or higher.
3. **AWS CLI**: Configured with appropriate permissions.

## Deployment
1. Navigate to `envs/dev`.
2. Update `terraform.tfvars` with your local IP and other specific variables.
3. Run:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

## GitHub Actions
Configure the following secrets in your GitHub repository:
- `AWS_ROLE_ARN`: The ARN of the IAM role created by the security module.
