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