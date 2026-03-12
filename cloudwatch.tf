# Create CloudWatch Log Groups
# retention length means logs do not grow forever

resource "aws_cloudwatch_log_group" "nginx_access" {
  name              = "/ec2/nginx/access"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "nginx_error" {
  name              = "/ec2/nginx/error"
  retention_in_days = 14
}

# Attach CloudWatch Agent Policy to the EC2
resource "aws_iam_role_policy_attachment" "cloudwatch_agent" {
  role       = aws_iam_role.nginx_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}
