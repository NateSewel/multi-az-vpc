# Security Policy

## Authentication
- **CI/CD**: Uses GitHub OIDC (OpenID Connect) for secure, short-lived credentials. No long-lived AWS keys are stored.
- **SSH**: Restricted to a single IP address (or range) as specified in `terraform.tfvars`.

## Networking
- **Public Subnets**: Only the Application Load Balancer is placed in public subnets.
- **Private Subnets**: All application instances are placed in private subnets with no direct internet access.
- **NAT Gateway**: Outbound traffic for private instances is routed via NAT Gateway.

## Storage
- **S3 Bucket**: Private access only. Public access is explicitly blocked.
- **Encryption**: AES256 server-side encryption enabled by default.
- **Versioning**: Enabled for disaster recovery and accidental deletion protection.

## Security Groups
- **ALB**: Inbound 80/443 from `0.0.0.0/0`.
- **App**: Inbound 80 ONLY from ALB Security Group.
- **SSH**: Inbound 22 ONLY from trusted CIDR.
