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

# Create CloudWatch Agent Configuration, JSON Script
# resource "aws_launch_template" "nginx_proxy" {
#   name_prefix   = "${var.name_prefix}-nginx-proxy-"
#   image_id      = data.aws_ami.amazon_linux.id
#   instance_type = var.instance_type

#   iam_instance_profile {
#     name = aws_iam_instance_profile.nginx_ec2_profile.name
#   }
# REPLACE THE USER DATA
locals {
  nginx_user_data = base64encode(<<-EOF
    #!/bin/bash
    set -eux

    dnf update -y
    dnf install -y nginx amazon-cloudwatch-agent

    mkdir -p /var/cache/nginx/proxy_cache
    chown -R nginx:nginx /var/cache/nginx

    cat > /etc/nginx/conf.d/reverse-proxy.conf <<'NGINXCONF'
    log_format upstreamlog '$remote_addr - $remote_user [$time_local] '
                            '"$request" $status $body_bytes_sent '
                            '"$http_referer" "$http_user_agent" '
                            'upstream_status=$upstream_status '
                            'upstream_addr=$upstream_addr '
                            'request_time=$request_time '
                            'upstream_response_time=$upstream_response_time';
    proxy_cache_path /var/cache/nginx/proxy_cache levels=1:2 keys_zone=hosp_cache:50m max_size=2g inactive=10m use_temp_path=off;

    upstream hosp_origin {
        server ${var.hosp_origin_host}:${var.hosp_origin_port} max_fails=3 fail_timeout=3s;
        server ${var.hosp_origin_host}:${var.hosp_origin_port} backup;
        keepalive 32;
    }

    map $request_method $skip_cache {
        default 1;
        GET 0;
        HEAD 0;
    }

    server {
        listen 80 default_server;
        server_name _;

        access_log /var/log/nginx/access.log upstreamlog;
        error_log /var/log/nginx/error.log warn;

        location = /health {
            access_log off;
            add_header Content-Type text/plain;
            return 200 "ok\n";
        }

        location / {
            proxy_pass http://hosp_origin;
            proxy_http_version 1.1;

            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Connection "";

            proxy_connect_timeout 3s;
            proxy_send_timeout 15s;
            proxy_read_timeout 15s;

            proxy_next_upstream error timeout invalid_header http_500 http_502 http_503 http_504;
            proxy_next_upstream_tries 3;
            proxy_next_upstream_timeout 5s;

            proxy_cache hosp_cache;
            proxy_cache_methods GET HEAD;
            proxy_cache_bypass $skip_cache;
            proxy_no_cache $skip_cache;
            proxy_cache_key "$scheme$request_method$host$request_uri";

            proxy_cache_valid 200 1m;
            proxy_cache_valid 301 302 5m;
            proxy_cache_valid 404 30s;

            proxy_cache_use_stale error timeout invalid_header updating http_500 http_502 http_503 http_504;
            proxy_cache_background_update on;

            add_header X-Cache-Status $upstream_cache_status always;
        }
    }
    NGINXCONF

    cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<'CWCONFIG'
    {
      "logs": {
        "logs_collected": {
          "files": {
            "collect_list": [
              {
                "file_path": "/var/log/nginx/access.log",
                "log_group_name": "/ec2/nginx/access",
                "log_stream_name": "{instance_id}",
                "timezone": "UTC"
              },
              {
                "file_path": "/var/log/nginx/error.log",
                "log_group_name": "/ec2/nginx/error",
                "log_stream_name": "{instance_id}",
                "timezone": "UTC"
              }
            ]
          }
        }
      }
    }
    CWCONFIG

    nginx -t
    systemctl enable nginx
    systemctl restart nginx

    /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
        -a fetch-config \
        -m ec2 \
        -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
        -s
  EOF
  )
}

