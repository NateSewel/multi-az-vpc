terraform {
  required_version = ">= 1.11.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket       = "s3-tfstate-nate247"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

module "networking" {
  source               = "../../modules/networking"
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = slice(data.aws_availability_zones.available.names, 0, 2)
  environment          = var.environment
}

module "security" {
  source           = "../../modules/security"
  vpc_id           = module.networking.vpc_id
  environment      = var.environment
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

module "compute" {
  source             = "../../modules/compute"
  vpc_id             = module.networking.vpc_id
  public_subnet_ids  = module.networking.public_subnet_ids
  private_subnet_ids = module.networking.private_subnet_ids
  alb_sg_id          = module.security.alb_sg_id
  app_sg_id          = module.security.app_sg_id
  ssh_sg_id          = module.security.ssh_sg_id
  ami_id             = data.aws_ami.ubuntu.id
  instance_type      = var.instance_type
  environment        = var.environment
  asg_min            = var.asg_min
  asg_max            = var.asg_max
  asg_desired        = var.asg_desired
  cpu_target         = var.cpu_target
}

module "storage" {
  source      = "../../modules/storage"
  bucket_name = "${var.environment}-app-data-nate247"
  environment = var.environment
}

output "alb_dns_name" {
  value = module.compute.alb_dns_name
}
