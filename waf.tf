# 1. IP Set using the variable
resource "aws_wafv2_ip_set" "client_gateway_set" {
  name               = "client-gateway-whitelist"
  scope              = "REGIONAL"
  ip_address_version = "IPV4"
  addresses          = [var.allowed_gateway_ip]
}

# 2. Web ACL with CloudWatch Logging enabled
resource "aws_wafv2_web_acl" "gateway_firewall" {
  name  = "hospital-gateway-firewall"
  scope = "REGIONAL"

  default_action {
    block {}
  }

  rule {
    name     = "AllowGatewayIP"
    priority = 1

    action {
      allow {}
    }

    statement {
      ip_set_reference_statement {
        arn = aws_wafv2_ip_set.client_gateway_set.arn
      }
    }

    # CloudWatch metrics for the specific rule
    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "AllowGatewayIPRule"
      sampled_requests_enabled   = true
    }
  }

  # Overall Web ACL CloudWatch metrics
  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "HospitalWAFMetrics"
    sampled_requests_enabled   = true
  }
}

# Attach the Firewall to the Load Balancer
resource "aws_wafv2_web_acl_association" "alb_firewall_assoc" {
  resource_arn = data.aws_lb.external_alb.arn
  web_acl_arn  = aws_wafv2_web_acl.gateway_firewall.arn
}