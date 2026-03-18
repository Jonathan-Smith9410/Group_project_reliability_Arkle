# Look up the Hosted Zone for your domain
data "aws_route53_zone" "main" {
  name         = "animal-hospital.mkrs.link"
  private_zone = false
}

# Request an ACM certificate
resource "aws_acm_certificate" "arkle_app_cert" {
  domain_name       = "arkle-reliability-server.animal-hospital.mkrs.link"
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

# Create the DNS validation records via Route 53
resource "aws_route53_record" "app_cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.arkle_app_cert.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  zone_id = data.aws_route53_zone.main.zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = 60
  records = [each.value.record]
}

# Tell ACM to wait for validation
resource "aws_acm_certificate_validation" "arkle_app_cert" {
  certificate_arn         = aws_acm_certificate.arkle_app_cert.arn
  validation_record_fqdns = [for r in aws_route53_record.app_cert_validation : r.fqdn]
}

# Look up the existing Arkle Target Group
data "aws_lb_target_group" "arkle_nginx_tg" {
  name = var.arkle_target_group_name
}

# Add the HTTPS Listener (Port 443)
resource "aws_lb_listener" "arkle_https" {
  load_balancer_arn = data.aws_lb.arkle_external_alb.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.arkle_certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = data.aws_lb_target_group.arkle_nginx_tg.arn
  }
}

# # Add the HTTP Redirect Listener (Port 80)
# resource "aws_lb_listener" "arkle_http_redirect" {
#   load_balancer_arn = data.aws_lb.arkle_external_alb.arn
#   port              = "80"
#   protocol          = "HTTP"

#   default_action {
#     type = "redirect"

#     redirect {
#       port        = "443"
#       protocol    = "HTTPS"
#       status_code = "HTTP_301"
#     }
#   }
# }