variable "aws_region" {
  type        = string
  description = "AWS region"
  default     = "eu-west-2"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for resource names"
  default     = "arkle"
}

variable "vpc_id" {
  type        = string
  description = "VPC ID"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs for the NGINX instances, ideally in at least two AZs"
}

variable "alb_security_group_id" {
  type        = string
  description = "Security group ID of the existing ALB"
}

variable "target_group_arn" {
  type        = string
  description = "Existing target group ARN that the ASG instances will register to"
}

variable "hosp_origin_host" {
  type        = string
  description = "Private DNS name or private IP of the HOSP origin server"
}

variable "hosp_origin_port" {
  type        = number
  description = "Port for the HOSP origin server"
  default     = 80
}

variable "instance_type" {
  type        = string
  description = "Instance type for the NGINX proxy tier"
  default     = "t3.micro"
}

variable "key_name" {
  type        = string
  description = "Optional EC2 key pair name"
  default     = ""
}

variable "ssh_ingress_cidrs" {
  type        = list(string)
  description = "Optional CIDRs allowed to SSH to instances"
  default     = []
}

variable "asg_min_size" {
  type        = number
  description = "Minimum ASG size"
  default     = 2
}

variable "asg_max_size" {
  type        = number
  description = "Maximum ASG size"
  default     = 4
}

variable "asg_desired_capacity" {
  type        = number
  description = "Desired ASG capacity"
  default     = 2
}

variable "enable_target_tracking" {
  type        = bool
  description = "Enable target tracking scaling policy"
  default     = true
}

variable "target_cpu_utilization" {
  type        = number
  description = "Target average CPU utilization for ASG scaling"
  default     = 60
}

variable "allowed_gateway_ip" {
  description = "The public IP of the Client Gateway allowed to access the API"
  type        = string
}

variable "arkle_certificate_arn" {
  description = "The ARN of the ACM SSL certificate for Arkle Hospital"
  type        = string
}

variable "arkle_target_group_name" {
  description = "The name of the existing Target Group for Nginx proxies"
  type        = string
}