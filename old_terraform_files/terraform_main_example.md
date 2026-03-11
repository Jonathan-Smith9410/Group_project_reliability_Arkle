# resource "aws_instance" "nginx_proxy" {
#   ami           = "ami-0e8d228ad90afde12" # Ubuntu 24.04 LTS in eu-west-2
#   instance_type = "t3.micro"
  
#   # Ensure this is in the same Subnet/VPC as your ALB and HOSP server
#   subnet_id              = "your-subnet-id" 
#   vpc_security_group_ids = [aws_security_group.nginx_sg.id]
  
#   # Injecting our setup script
#   user_data = file("setup.sh")

#   tags = {
#     Name = "Arkle-Reliability-Proxy"
#   }
# }

# resource "aws_security_group" "nginx_sg" {
#   name        = "nginx_proxy_sg"
#   description = "Allow HTTP from ALB"

#   ingress {
#     from_port   = 80
#     to_port     = 80
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"] # Narrow this to your ALB SG in production
#   }

#   egress {
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = ["0.0.0.0/0"]
#   }
# }