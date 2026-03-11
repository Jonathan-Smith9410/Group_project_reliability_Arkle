# MAIN.tf

# terraform {
#   required_version = ">= 1.5.0"

#   required_providers {
#     aws = {
#       source  = "hashicorp/aws"
#       version = "~> 5.0"
#     }
#   }
# }

# provider "aws" {
#   region = var.aws_region
# }

# # -----------------------------
# # Data sources
# # -----------------------------

# data "aws_vpc" "selected" {
#   id = var.vpc_id
# }

# data "aws_ami" "amazon_linux" {
#   most_recent = true
#   owners      = ["137112412989"] # Amazon

#   filter {
#     name   = "name"
#     values = ["al2023-ami-2023*-x86_64"]
#   }
# }

# # -----------------------------
# # Security group for NGINX tier
# # -----------------------------

# resource "aws_security_group" "nginx_proxy_sg" {
#   name        = "${var.name_prefix}-nginx-proxy-sg"
#   description = "Security group for NGINX reverse proxy instances"
#   vpc_id      = var.vpc_id

#   ingress {
#     description     = "HTTP from ALB security group"
#     from_port       = 80
#     to_port         = 80
#     protocol        = "tcp"
#     security_groups = [var.alb_security_group_id]
#   }

#   # Optional SSH. Prefer SSM only if possible.
#   dynamic "ingress" {
#     for_each = length(var.ssh_ingress_cidrs) > 0 ? [1] : []
#     content {
#       description = "SSH access"
#       from_port   = 22
#       to_port     = 22
#       protocol    = "tcp"
#       cidr_blocks = var.ssh_ingress_cidrs
#     }
#   }

#   egress {
#     description = "Allow all outbound"
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = ["0.0.0.0/0"]
#   }

#   tags = {
#     Name = "${var.name_prefix}-nginx-proxy-sg"
#   }
# }

# # -----------------------------
# # IAM role / instance profile
# # -----------------------------

# resource "aws_iam_role" "nginx_ec2_role" {
#   name = "${var.name_prefix}-nginx-ec2-role"

#   assume_role_policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Effect = "Allow"
#         Principal = {
#           Service = "ec2.amazonaws.com"
#         }
#         Action = "sts:AssumeRole"
#       }
#     ]
#   })
# }

# resource "aws_iam_role_policy_attachment" "ssm_core" {
#   role       = aws_iam_role.nginx_ec2_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
# }

# resource "aws_iam_instance_profile" "nginx_ec2_profile" {
#   name = "${var.name_prefix}-nginx-ec2-profile"
#   role = aws_iam_role.nginx_ec2_role.name
# }

# # -----------------------------
# # User data
# # -----------------------------

# locals {
#   nginx_user_data = base64encode(<<-EOF
#     #!/bin/bash
#     set -eux

#     dnf update -y
#     dnf install -y nginx

#     mkdir -p /var/cache/nginx/proxy_cache
#     chown -R nginx:nginx /var/cache/nginx

#     cat > /etc/nginx/conf.d/reverse-proxy.conf <<'NGINXCONF'
#     proxy_cache_path /var/cache/nginx/proxy_cache levels=1:2 keys_zone=hosp_cache:50m max_size=2g inactive=10m use_temp_path=off;

#     upstream hosp_origin {
#         server ${var.hosp_origin_host}:${var.hosp_origin_port};
#         keepalive 32;
#     }

#     map $request_method $skip_cache {
#         default 1;
#         GET 0;
#         HEAD 0;
#     }

#     server {
#         listen 80 default_server;
#         server_name _;

#         access_log /var/log/nginx/access.log;
#         error_log  /var/log/nginx/error.log warn;

#         location = /health {
#             access_log off;
#             add_header Content-Type text/plain;
#             return 200 "ok\n";
#         }

#         location / {
#             proxy_pass http://hosp_origin;
#             proxy_http_version 1.1;

#             proxy_set_header Host $host;
#             proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
#             proxy_set_header X-Forwarded-Proto $scheme;
#             proxy_set_header Connection "";

#             proxy_connect_timeout 3s;
#             proxy_send_timeout 15s;
#             proxy_read_timeout 15s;

#             proxy_next_upstream error timeout invalid_header http_500 http_502 http_503 http_504;
#             proxy_next_upstream_tries 2;
#             proxy_next_upstream_timeout 5s;

#             proxy_cache hosp_cache;
#             proxy_cache_methods GET HEAD;
#             proxy_cache_bypass $skip_cache;
#             proxy_no_cache $skip_cache;
#             proxy_cache_key "$scheme$request_method$host$request_uri";

#             proxy_cache_valid 200 1m;
#             proxy_cache_valid 301 302 5m;
#             proxy_cache_valid 404 30s;

#             proxy_cache_use_stale error timeout invalid_header updating http_500 http_502 http_503 http_504;
#             proxy_cache_background_update on;

#             add_header X-Cache-Status $upstream_cache_status always;
#         }
#     }
#     NGINXCONF

#     nginx -t
#     systemctl enable nginx
#     systemctl restart nginx
#   EOF
#   )
# }

# # -----------------------------
# # Launch template
# # -----------------------------

# resource "aws_launch_template" "nginx_proxy" {
#   name_prefix   = "${var.name_prefix}-nginx-proxy-"
#   image_id      = data.aws_ami.amazon_linux.id
#   instance_type = var.instance_type

#   key_name = var.key_name != "" ? var.key_name : null

#   vpc_security_group_ids = [aws_security_group.nginx_proxy_sg.id]

#   iam_instance_profile {
#     name = aws_iam_instance_profile.nginx_ec2_profile.name
#   }

#   user_data = local.nginx_user_data

#   monitoring {
#     enabled = true
#   }

#   metadata_options {
#     http_endpoint               = "enabled"
#     http_tokens                 = "required"
#     http_put_response_hop_limit = 2
#     instance_metadata_tags      = "enabled"
#   }

#   tag_specifications {
#     resource_type = "instance"

#     tags = {
#       Name = "${var.name_prefix}-nginx-proxy"
#     }
#   }

#   tag_specifications {
#     resource_type = "volume"

#     tags = {
#       Name = "${var.name_prefix}-nginx-proxy-volume"
#     }
#   }
# }

# # -----------------------------
# # Auto Scaling Group
# # -----------------------------

# resource "aws_autoscaling_group" "nginx_proxy_asg" {
#   name                      = "${var.name_prefix}-nginx-proxy-asg"
#   min_size                  = var.asg_min_size
#   max_size                  = var.asg_max_size
#   desired_capacity          = var.asg_desired_capacity
#   vpc_zone_identifier       = var.subnet_ids
#   health_check_type         = "ELB"
#   health_check_grace_period = 180
#   target_group_arns         = [var.target_group_arn]

#   launch_template {
#     id      = aws_launch_template.nginx_proxy.id
#     version = "$Latest"
#   }

#   termination_policies = ["OldestInstance"]

#   tag {
#     key                 = "Name"
#     value               = "${var.name_prefix}-nginx-proxy"
#     propagate_at_launch = true
#   }

#   lifecycle {
#     create_before_destroy = true
#   }
# }

# # -----------------------------
# # Optional scaling policy
# # -----------------------------

# resource "aws_autoscaling_policy" "cpu_target_tracking" {
#   count = var.enable_target_tracking ? 1 : 0

#   name                   = "${var.name_prefix}-nginx-cpu-target"
#   autoscaling_group_name = aws_autoscaling_group.nginx_proxy_asg.name
#   policy_type            = "TargetTrackingScaling"

#   target_tracking_configuration {
#     predefined_metric_specification {
#       predefined_metric_type = "ASGAverageCPUUtilization"
#     }

#     target_value = var.target_cpu_utilization
#   }
# }

# VARIABLES.tf

# variable "aws_region" {
#   type        = string
#   description = "AWS region"
#   default     = "eu-west-2"
# }

# variable "name_prefix" {
#   type        = string
#   description = "Prefix for resource names"
#   default     = "hosp"
# }

# variable "vpc_id" {
#   type        = string
#   description = "VPC ID"
# }

# variable "subnet_ids" {
#   type        = list(string)
#   description = "Private subnet IDs for the NGINX instances, ideally in at least two AZs"
# }

# variable "alb_security_group_id" {
#   type        = string
#   description = "Security group ID of the existing ALB"
# }

# variable "target_group_arn" {
#   type        = string
#   description = "Existing target group ARN that the ASG instances will register to"
# }

# variable "hosp_origin_host" {
#   type        = string
#   description = "Private DNS name or private IP of the HOSP origin server"
# }

# variable "hosp_origin_port" {
#   type        = number
#   description = "Port for the HOSP origin server"
#   default     = 80
# }

# variable "instance_type" {
#   type        = string
#   description = "Instance type for the NGINX proxy tier"
#   default     = "t3.micro"
# }

# variable "key_name" {
#   type        = string
#   description = "Optional EC2 key pair name"
#   default     = ""
# }

# variable "ssh_ingress_cidrs" {
#   type        = list(string)
#   description = "Optional CIDRs allowed to SSH to instances"
#   default     = []
# }

# variable "asg_min_size" {
#   type        = number
#   description = "Minimum ASG size"
#   default     = 2
# }

# variable "asg_max_size" {
#   type        = number
#   description = "Maximum ASG size"
#   default     = 4
# }

# variable "asg_desired_capacity" {
#   type        = number
#   description = "Desired ASG capacity"
#   default     = 2
# }

# variable "enable_target_tracking" {
#   type        = bool
#   description = "Enable target tracking scaling policy"
#   default     = true
# }

# variable "target_cpu_utilization" {
#   type        = number
#   description = "Target average CPU utilization for ASG scaling"
#   default     = 60
# }


# # TERRAFORM.tfvars example

# aws_region = "eu-west-2"

# name_prefix = "hosp"

# vpc_id = "vpc-1234567890abcdef0"

# subnet_ids = [
#   "subnet-aaaaaaaaaaaaaaaaa",
#   "subnet-bbbbbbbbbbbbbbbbb"
# ]

# alb_security_group_id = "sg-0123456789abcdef0"

# target_group_arn = "arn:aws:elasticloadbalancing:eu-west-2:123456789012:targetgroup/hosp-nginx-tg/abc123def456"

# hosp_origin_host = "10.0.3.25"
# hosp_origin_port = 80

# instance_type = "t3.micro"

# key_name = ""

# ssh_ingress_cidrs = []

# asg_min_size         = 2
# asg_max_size         = 4
# asg_desired_capacity = 2

# enable_target_tracking = true
# target_cpu_utilization = 60


# OUTPUTS.tf

# output "nginx_proxy_asg_name" {
#   value = aws_autoscaling_group.nginx_proxy_asg.name
# }

# output "nginx_proxy_security_group_id" {
#   value = aws_security_group.nginx_proxy_sg.id
# }

# output "launch_template_id" {
#   value = aws_launch_template.nginx_proxy.id
# }


# OLD MAIN.tf
# terraform {
#   required_providers {
#     aws = {
#       source  = "hashicorp/aws"
#       version = "~> 6.0"
#     }
#   }
#   backend "s3" {
#     bucket       = "arkle-s3-tf-bucket"
#     key          = "tfstate"
#     region       = "eu-west-2"
#     use_lockfile = true
#   }
#   required_version = ">= 1.10"
# }

# provider "aws" {
#   region = "eu-west-2"
# }

