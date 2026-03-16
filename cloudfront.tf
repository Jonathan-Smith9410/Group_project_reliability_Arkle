# # -------------------------------
# # Cache Policies
# # -------------------------------

# resource "aws_cloudfront_cache_policy" "api_cache_get" {
#   name = "api-get-cache-policy"

#   default_ttl = 60
#   max_ttl     = 300
#   min_ttl     = 0

#   parameters_in_cache_key_and_forwarded_to_origin {
#     cookies_config {
#       cookie_behavior = "none"
#     }
#     headers_config {
#       header_behavior = "none"
#     }
#     query_strings_config {
#       query_string_behavior = "all"
#     }
#   }
# }

# resource "aws_cloudfront_cache_policy" "api_cache_no_cache" {
#   name = "api-no-cache-policy"

#   default_ttl = 0
#   max_ttl     = 0
#   min_ttl     = 0

#   parameters_in_cache_key_and_forwarded_to_origin {
#     cookies_config {
#       cookie_behavior = "none"
#     }
#     headers_config {
#       header_behavior = "none"
#     }
#     query_strings_config {
#       query_string_behavior = "none"
#     }
#   }
# }

# # -------------------------------
# # Origin Request Policy
# # -------------------------------

# resource "aws_cloudfront_origin_request_policy" "api_request_policy" {
#   name = "api-origin-request-policy"

#   cookies_config {
#     cookie_behavior = "all"
#   }

#   headers_config {
#     header_behavior = "allViewer"
#   }

#   query_strings_config {
#     query_string_behavior = "all"
#   }
# }

# # -------------------------------
# # CloudFront Distribution
# # -------------------------------

# resource "aws_cloudfront_distribution" "api_distribution" {
#   enabled             = true
#   default_root_object = ""

#   # ---------- Origins ----------
#   origin {
#     domain_name = "lb-arkle-712732502.eu-west-2.elb.amazonaws.com"
#     origin_id   = "primary-alb"

#     custom_origin_config {
#       http_port              = 80
#       https_port             = 443
#       origin_protocol_policy = "http-only"
#       origin_ssl_protocols   = ["TLSv1.2"]
#     }
#   }

#   origin {
#     domain_name = "lb-arkle-712732502.eu-west-2.elb.amazonaws.com"
#     origin_id   = "failover-alb"

#     custom_origin_config {
#       http_port              = 80
#       https_port             = 443
#       origin_protocol_policy = "http-only"
#       origin_ssl_protocols   = ["TLSv1.2"]
#     }
#   }

#   # ---------- Origin Group (Failover) ----------
#   origin_group {
#     origin_id = "alb-origin-group"

#     failover_criteria {
#       status_codes = [500, 502, 503, 504]
#     }

#     member {
#       origin_id = "primary-alb"
#     }

#     member {
#       origin_id = "failover-alb"
#     }
#   }

#   # ---------- Default Cache Behavior ----------
#   default_cache_behavior {
#     target_origin_id         = "alb-origin-group"
#     viewer_protocol_policy   = "allow-all"
#     allowed_methods          = ["GET", "HEAD", "OPTIONS"]
#     cached_methods           = ["GET", "HEAD"]
#     cache_policy_id          = aws_cloudfront_cache_policy.api_cache_no_cache.id
#     origin_request_policy_id = aws_cloudfront_origin_request_policy.api_request_policy.id
#   }

#   # ---------- Ordered Cache Behaviors ----------
#   ordered_cache_behavior {
#     path_pattern             = "/hospitals*"
#     target_origin_id         = "alb-origin-group"
#     viewer_protocol_policy   = "allow-all"
#     allowed_methods          = ["GET", "HEAD", "OPTIONS"]
#     cached_methods           = ["GET", "HEAD"]
#     cache_policy_id          = aws_cloudfront_cache_policy.api_cache_get.id
#     origin_request_policy_id = aws_cloudfront_origin_request_policy.api_request_policy.id
#   }

#   ordered_cache_behavior {
#     path_pattern             = "/patients*"
#     target_origin_id         = "alb-origin-group"
#     viewer_protocol_policy   = "allow-all"
#     allowed_methods          = ["GET", "HEAD", "OPTIONS"]
#     cached_methods           = ["GET", "HEAD"]
#     cache_policy_id          = aws_cloudfront_cache_policy.api_cache_get.id
#     origin_request_policy_id = aws_cloudfront_origin_request_policy.api_request_policy.id
#   }

#   ordered_cache_behavior {
#     path_pattern             = "/notes*"
#     target_origin_id         = "alb-origin-group"
#     viewer_protocol_policy   = "allow-all"
#     allowed_methods          = ["GET", "HEAD", "OPTIONS"]
#     cached_methods           = ["GET", "HEAD"]
#     cache_policy_id          = aws_cloudfront_cache_policy.api_cache_get.id
#     origin_request_policy_id = aws_cloudfront_origin_request_policy.api_request_policy.id
#   }

#   ordered_cache_behavior {
#     path_pattern             = "/notes"
#     target_origin_id         = "primary-alb"
#     viewer_protocol_policy   = "allow-all"
#     allowed_methods          = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
#     cached_methods           = ["GET", "HEAD"]
#     cache_policy_id          = aws_cloudfront_cache_policy.api_cache_no_cache.id
#     origin_request_policy_id = aws_cloudfront_origin_request_policy.api_request_policy.id
#   }

#   # ---------- Viewer Certificate ----------
#   viewer_certificate {
#     cloudfront_default_certificate = true
#   }

#   # ---------- Restrictions ----------
#   restrictions {
#     geo_restriction {
#       restriction_type = "none"
#     }
#   }

#   tags = {
#     Project = "team-arkle"
#   }
# }

# # -------------------------------
# # Route 53 Alias
# # -------------------------------
# resource "aws_route53_record" "api_cf_alias" {
#   zone_id = "Z0786833TIQKNH6VGV9X"
#   name    = "arkle-reliability-server.animal-hospital.mkrs.link"
#   type    = "A"

#   alias {
#     name                   = aws_cloudfront_distribution.api_distribution.domain_name
#     zone_id                = aws_cloudfront_distribution.api_distribution.hosted_zone_id
#     evaluate_target_health = false
#   }
# }