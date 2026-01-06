#!/bin/bash
set -eux

# Update system
dnf update -y

# Install Docker
dnf install -y docker
systemctl enable --now docker

# Install Nginx
dnf install -y nginx

# Install dependencies for Certbot
dnf install -y python3 augeas-libs

# Create Python virtual environment and install Certbot
python3 -m venv /opt/certbot/
/opt/certbot/bin/pip install --upgrade pip
/opt/certbot/bin/pip install certbot certbot-nginx

# Create symbolic link for easier certbot access
ln -s /opt/certbot/bin/certbot /usr/bin/certbot

# Persistent storage for RStudio
mkdir -p /srv/rstudio
chown -R 1000:1000 /srv/rstudio
chmod 755 /srv/rstudio

# Pull and run RStudio container (bound to localhost only)
docker pull ${docker_image}

docker run -d \
  --name ${container_name} \
  --restart unless-stopped \
  -p 127.0.0.1:8787:8787 \
  --cap-add SYS_PTRACE \
  -e USER=${rstudio_user} \
  -e PASSWORD=${rstudio_password} \
  -v /srv/rstudio:/home/rstudio \
  ${docker_image}

# Configure nginx reverse proxy
cat > /etc/nginx/conf.d/rstudio.conf <<'NGINX_EOF'
server {
  listen 80;
  server_name ${server_name};
  
  location / {
    proxy_pass http://127.0.0.1:8787;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_read_timeout 86400;
  }
}
NGINX_EOF

# Start nginx
systemctl enable --now nginx

# Wait a moment for nginx to fully start
sleep 5

# Get SSL certificate from Let's Encrypt
certbot --nginx \
  -d ${server_name} \
  --non-interactive \
  --agree-tos \
  -m ${nginx_email} \
  --redirect

# Setup automatic certificate renewal
systemctl enable --now certbot-renew.timer