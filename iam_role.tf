# -----------------------------
# IAM role / instance profile
# -----------------------------

resource "aws_iam_role" "nginx_ec2_role" {
  name = "${var.name_prefix}-nginx-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "nginx_ec2_profile" {
  name = "${var.name_prefix}-nginx-ec2-profile"
  role = aws_iam_role.nginx_ec2_role.name
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.nginx_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}