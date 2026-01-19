variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for ALB"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for ASG"
  type        = list(string)
}

variable "alb_sg_id" {
  description = "Security Group ID for ALB"
  type        = string
}

variable "app_sg_id" {
  description = "Security Group ID for App"
  type        = string
}

variable "ssh_sg_id" {
  description = "Security Group ID for SSH"
  type        = string
}

variable "ami_id" {
  description = "AMI ID for instances"
  type        = string
}

variable "instance_type" {
  description = "Instance type"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "asg_min" {
  description = "Min capacity for ASG"
  type        = number
}

variable "asg_max" {
  description = "Max capacity for ASG"
  type        = number
}

variable "asg_desired" {
  description = "Desired capacity for ASG"
  type        = number
}

variable "cpu_target" {
  description = "Target CPU utilization for scaling"
  type        = number
}

# ALB
resource "aws_lb" "this" {
  name               = "${var.environment}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_sg_id]
  subnets            = var.public_subnet_ids

  tags = {
    Name        = "${var.environment}-alb"
    Environment = var.environment
  }
}

resource "aws_lb_target_group" "this" {
  name     = "${var.environment}-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }

  tags = {
    Name        = "${var.environment}-tg"
    Environment = var.environment
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}

# Launch Template
resource "aws_launch_template" "this" {
  name_prefix   = "${var.environment}-lt-"
  image_id      = var.ami_id
  instance_type = var.instance_type

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [var.app_sg_id, var.ssh_sg_id]
  }

  user_data = base64encode(<<-EOF
              #!/bin/bash
              apt-get update -y
              apt-get install -y nginx
              
              cat <<HTML > /var/www/html/index.html
              <!DOCTYPE html>
              <html lang="en">
              <head>
                  <meta charset="UTF-8">
                  <meta name="viewport" content="width=device-width, initial-scale=1.0">
                  <title>DevOps Portfolio | Nate Sewel</title>
                  <style>
                      body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; line-height: 1.6; color: #333; max-width: 800px; margin: 0 auto; padding: 20px; background-color: #f4f4f4; }
                      header { background: #2c3e50; color: #fff; padding: 1rem; text-align: center; border-radius: 8px 8px 0 0; }
                      section { background: #fff; padding: 20px; margin-top: 20px; border-radius: 8px; box-shadow: 0 2px 5px rgba(0,0,0,0.1); }
                      h1, h2 { color: #2c3e50; }
                      .tech-stack { display: flex; flex-wrap: wrap; gap: 10px; }
                      .tech-item { background: #3498db; color: #fff; padding: 5px 15px; border-radius: 20px; font-size: 0.9em; }
                      footer { text-align: center; margin-top: 40px; font-size: 0.8em; color: #777; }
                  </style>
              </head>
              <body>
                  <header>
                      <h1>Nate Sewel</h1>
                      <p>DevOps & Cloud Architect</p>
                  </header>
                  <section id="about">
                      <h2>About Me</h2>
                      <p>Passionate about automating infrastructure, building resilient CI/CD pipelines, and optimizing cloud performance. Currently scaling production environments on AWS with Terraform.</p>
                  </section>
                  <section id="tech">
                      <h2>Tech Stack</h2>
                      <div class="tech-stack">
                          <span class="tech-item">Terraform</span>
                          <span class="tech-item">AWS</span>
                          <span class="tech-item">GitHub Actions</span>
                          <span class="tech-item">Docker</span>
                          <span class="tech-item">Kubernetes</span>
                          <span class="tech-item">Nginx</span>
                      </div>
                  </section>
                  <section id="projects">
                      <h2>Recent Projects</h2>
                      <ul>
                          <li><strong>High-Availability AWS Infrastructure</strong>: Deployed a multi-AZ VPC with ALB, ASG, and private subnets using Terraform.</li>
                          <li><strong>CI/CD Optimization</strong>: Reduced build times by 40% using GitHub Actions and OIDC authentication.</li>
                          <li><strong>Infrastructure as Code</strong>: Developed reusable Terraform modules for rapid environment provisioning.</li>
                      </ul>
                  </section>
                  <footer>
                      <p>&copy; 2025 Nate Sewel | Deployed via Terraform</p>
                  </footer>
              </body>
              </html>
              HTML

              systemctl start nginx
              systemctl enable nginx
              EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.environment}-instance"
      Environment = var.environment
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ASG
resource "aws_autoscaling_group" "this" {
  name                = "${var.environment}-asg"
  vpc_zone_identifier = var.private_subnet_ids
  min_size            = var.asg_min
  max_size            = var.asg_max
  desired_capacity    = var.asg_desired
  target_group_arns   = [aws_lb_target_group.this.arn]

  launch_template {
    id      = aws_launch_template.this.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.environment}-asg-instance"
    propagate_at_launch = true
  }

  lifecycle {
    ignore_changes = [desired_capacity]
  }
}

# Scaling Policies
resource "aws_autoscaling_policy" "cpu" {
  name                   = "${var.environment}-cpu-scaling"
  autoscaling_group_name = aws_autoscaling_group.this.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = var.cpu_target
  }
}

# CloudWatch Alarm for Scale Up
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "${var.environment}-high-cpu-alarm"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "60"
  statistic           = "Average"
  threshold           = var.cpu_target
  alarm_description   = "This metric monitors ec2 cpu utilization"
  alarm_actions       = [aws_autoscaling_policy.cpu.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.this.name
  }
}

output "alb_dns_name" {
  value = aws_lb.this.dns_name
}
