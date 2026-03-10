aws_region = "eu-west-2"

name_prefix = "hosp"

vpc_id = "vpc-1234567890abcdef0"

subnet_ids = [
  "subnet-aaaaaaaaaaaaaaaaa",
  "subnet-bbbbbbbbbbbbbbbbb"
]

alb_security_group_id = "sg-0123456789abcdef0"

target_group_arn = "arn:aws:elasticloadbalancing:eu-west-2:123456789012:targetgroup/hosp-nginx-tg/abc123def456"

hosp_origin_host = "10.0.3.25"
hosp_origin_port = 80

instance_type = "t3.micro"

key_name = ""

ssh_ingress_cidrs = []

asg_min_size         = 2
asg_max_size         = 4
asg_desired_capacity = 2

enable_target_tracking = true
target_cpu_utilization = 60