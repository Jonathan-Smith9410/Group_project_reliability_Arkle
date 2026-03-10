output "nginx_proxy_asg_name" {
  value = aws_autoscaling_group.nginx_proxy_asg.name
}

output "nginx_proxy_security_group_id" {
  value = aws_security_group.nginx_proxy_sg.id
}

output "launch_template_id" {
  value = aws_launch_template.nginx_proxy.id
}