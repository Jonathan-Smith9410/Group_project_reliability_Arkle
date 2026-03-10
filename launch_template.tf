# -----------------------------
# Launch template
# -----------------------------

resource "aws_launch_template" "nginx_proxy" {
  name_prefix   = "${var.name_prefix}-nginx-proxy-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type

  key_name = var.key_name != "" ? var.key_name : null

  vpc_security_group_ids = [aws_security_group.nginx_proxy_sg.id]

  iam_instance_profile {
    name = aws_iam_instance_profile.nginx_ec2_profile.name
  }

  user_data = local.nginx_user_data

  monitoring {
    enabled = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "enabled"
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.name_prefix}-nginx-proxy"
    }
  }

  tag_specifications {
    resource_type = "volume"

    tags = {
      Name = "${var.name_prefix}-nginx-proxy-volume"
    }
  }
}
