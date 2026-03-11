# -----------------------------
# Security group for NGINX tier
# -----------------------------
resource "aws_security_group" "nginx_proxy_sg" {
  name        = "${var.name_prefix}-nginx-proxy-sg"
  description = "Security group for NGINX reverse proxy instances"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-nginx-proxy-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "nginx_from_alb_http" {
  security_group_id            = aws_security_group.nginx_proxy_sg.id
  referenced_security_group_id = var.alb_security_group_id

  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80

  description = "HTTP from ALB security group"
}

resource "aws_vpc_security_group_egress_rule" "nginx_all_outbound_ipv4" {
  security_group_id = aws_security_group.nginx_proxy_sg.id
  cidr_ipv4         = "0.0.0.0/0"

  ip_protocol = "-1"

  description = "Allow all outbound IPv4"
}

resource "aws_vpc_security_group_ingress_rule" "nginx_ssh" {
  count = length(var.ssh_ingress_cidrs) > 0 ? length(var.ssh_ingress_cidrs) : 0

  security_group_id = aws_security_group.nginx_proxy_sg.id
  cidr_ipv4         = var.ssh_ingress_cidrs[count.index]

  ip_protocol = "tcp"
  from_port   = 22
  to_port     = 22

  description = "SSH access"
}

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

