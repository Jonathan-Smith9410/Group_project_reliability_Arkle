#!/bin/bash
sudo apt-get update -y
sudo apt-get install -y nginx

cat << 'EOF' > /etc/nginx/sites-available/default
# Delay Logic: Limit retries to 1 per second per binary remote address
limit_req_zone $binary_remote_addr zone=retry_limit:10m rate=1r/s;

upstream hosp_backend {
    # Replace with the actual IP of the HOSP server
    server 172.31.44.142:80 max_fails=3 fail_timeout=1s;
}

server {
    listen 80;

    location / {
        proxy_pass http://hosp_backend;
        
        # Reliability Settings
        proxy_next_upstream error timeout http_500 http_502 http_503 http_504;
        proxy_next_upstream_tries 3;
        
        # Timeouts to trigger the next retry
        proxy_connect_timeout 1s;
        proxy_read_timeout 1s;

        # Standard Headers
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
EOF

sudo systemctl restart nginx