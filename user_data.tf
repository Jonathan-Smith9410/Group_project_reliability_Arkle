# -----------------------------
# User data
# -----------------------------

locals {
  nginx_user_data = base64encode(<<-EOF
    #!/bin/bash
    set -eux

    dnf update -y
    dnf install -y nginx amazon-cloudwatch-agent

    rm -rf /etc/nginx/conf.d/default.conf /etc/nginx/default.d/

    cat > /etc/nginx/nginx.conf <<'MAINCONF'
    user nginx;
    worker_processes auto;
    error_log /var/log/nginx/error.log warn;
    pid /run/nginx.pid;

    events {
        worker_connections 1024;
    }

    http {
        include       /etc/nginx/mime.types;
        default_type  application/octet-stream;

        types_hash_max_size 4096;
        types_hash_bucket_size 128;

        include /etc/nginx/conf.d/*.conf;
    }
    MAINCONF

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

    limit_req_zone $http_x_forwarded_for zone=api_limit:10m rate=2r/s;

    upstream hosp_origin {
        server ${var.hosp_origin_host}:${var.hosp_origin_port} max_fails=0;
        server ${var.hosp_origin_host}:${var.hosp_origin_port} max_fails=0;
        server ${var.hosp_origin_host}:${var.hosp_origin_port} max_fails=0;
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

        client_max_body_size 50M;

        location / {

            limit_req zone=api_limit burst=30 nodelay;

            proxy_pass http://hosp_origin;
            proxy_http_version 1.1;

            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Connection "";

            proxy_buffers 8 128k;
            proxy_buffer_size 32k;
            proxy_busy_buffers_size 256k;
            proxy_request_buffering on;
            proxy_buffering on;

            proxy_connect_timeout 60s;
            proxy_send_timeout 60s;
            proxy_read_timeout 90s;

            proxy_next_upstream error timeout http_500 http_502 http_503 http_504 non_idempotent;
            proxy_next_upstream_tries 3;
            proxy_next_upstream_timeout 60s;

            proxy_cache hosp_cache;
            proxy_cache_methods GET HEAD;
            proxy_cache_bypass $skip_cache;
            proxy_no_cache $skip_cache;
            proxy_cache_key "$scheme$request_method$host$request_uri";

            proxy_cache_lock on;
            proxy_cache_lock_timeout 10s;

            proxy_cache_valid 200 10m;
            proxy_cache_valid 301 302 5m;
            proxy_cache_valid 404 1m;

            proxy_cache_use_stale error timeout invalid_header updating http_500 http_502 http_503 http_504;
            proxy_cache_background_update on;

            proxy_ignore_headers Cache-Control Expires Set-Cookie;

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

# To enable HTTPS, add the following to the location / code block:
# proxy_set_header X-Real-IP $remote_addr;
# proxy_set_header X-Forwarded-Proto $http_x_forwarded_proto;
# proxy_redirect http:// https://;