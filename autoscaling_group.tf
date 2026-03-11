# -----------------------------
# Auto Scaling Group
# -----------------------------

resource "aws_autoscaling_group" "nginx_proxy_asg" {
  name                      = "${var.name_prefix}-nginx-proxy-asg"
  min_size                  = var.asg_min_size
  max_size                  = var.asg_max_size
  desired_capacity          = var.asg_desired_capacity
  vpc_zone_identifier       = var.subnet_ids
  health_check_type         = "ELB"
  health_check_grace_period = 180
  target_group_arns         = [var.target_group_arn]

  launch_template {
    id      = aws_launch_template.nginx_proxy.id
    version = "$Latest"
  }

  termination_policies = ["OldestInstance"]

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-nginx-proxy"
    propagate_at_launch = true
  }

  tag {
    key                 = "Owner"
    value               = "Arkle-DevOps-Team"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}

# -----------------------------
# Optional scaling policy
# -----------------------------

resource "aws_autoscaling_policy" "cpu_target_tracking" {
  count = var.enable_target_tracking ? 1 : 0

  name                   = "${var.name_prefix}-nginx-cpu-target"
  autoscaling_group_name = aws_autoscaling_group.nginx_proxy_asg.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = var.target_cpu_utilization
  }
}