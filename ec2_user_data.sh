#!/bin/bash
# IT Helpdesk - EC2 first-boot setup (Amazon Linux 2023).
# Paste this whole file into: EC2 > Launch instance > Advanced details > User data
# EDIT THE 5 VALUES BELOW FIRST.
BUCKET="your-private-files-bucket"                 # your private S3 files bucket
USER_POOL_ID="ap-southeast-1_XXXXXXXXX"          # Cognito user pool ID
DB_HOST="helpdesk-db.xxxxxxxx.ap-southeast-1.rds.amazonaws.com"                # RDS endpoint (helpdesk-db.xxxx.ap-southeast-1.rds.amazonaws.com)
DB_PASSWORD="CHANGE_ME"            # RDS master password
REGION="ap-southeast-1"
# ---------------------------------------------------------------------------
exec > /var/log/helpdesk-setup.log 2>&1
set -x
dnf install -y nginx python3-pip
mkdir -p /opt/helpdesk

cat > /etc/helpdesk.env <<ENVEOF
FILES_BUCKET=$BUCKET
USER_POOL_ID=$USER_POOL_ID
DB_HOST=$DB_HOST
DB_USER=postgres
DB_NAME=helpdesk
DB_PASSWORD=$DB_PASSWORD
AWS_REGION=$REGION
AWS_DEFAULT_REGION=$REGION
ENVEOF
chmod 600 /etc/helpdesk.env

# update.sh downloads the newest app files from S3 (folder deploy/) and restarts the service
cat > /opt/helpdesk/update.sh <<'UPEOF'
#!/bin/bash
set -e
. /etc/helpdesk.env
aws s3 cp s3://$FILES_BUCKET/deploy/lambda_function.py /opt/helpdesk/lambda_function.py
aws s3 cp s3://$FILES_BUCKET/deploy/ec2_server.py /opt/helpdesk/ec2_server.py
aws s3 cp s3://$FILES_BUCKET/deploy/index_ec2.html /usr/share/nginx/html/index.html
systemctl restart helpdesk
echo "Updated."
UPEOF
chmod +x /opt/helpdesk/update.sh
/opt/helpdesk/update.sh || true   # service does not exist yet on first boot; that is fine

pip3 install pg8000 boto3 --upgrade

cat > /etc/systemd/system/helpdesk.service <<'SVCEOF'
[Unit]
Description=IT Helpdesk API
After=network.target
[Service]
EnvironmentFile=/etc/helpdesk.env
WorkingDirectory=/opt/helpdesk
ExecStart=/usr/bin/python3 /opt/helpdesk/ec2_server.py
Restart=always
[Install]
WantedBy=multi-user.target
SVCEOF

cat > /etc/nginx/nginx.conf <<'NGEOF'
user nginx;
worker_processes auto;
events { worker_connections 512; }
http {
  include /etc/nginx/mime.types;
  server {
    listen 80 default_server;
    server_name _;
    root /usr/share/nginx/html;
    index index.html;
    client_max_body_size 2m;
    location /api/ {
      proxy_pass http://127.0.0.1:8000;
      proxy_set_header Host $host;
      proxy_set_header Authorization $http_authorization;
    }
    location / { try_files $uri /index.html; }
  }
}
NGEOF

systemctl daemon-reload
systemctl enable --now helpdesk nginx
sleep 5
# create the database tables (safe to run again)
cd /opt/helpdesk && set -a && . /etc/helpdesk.env && set +a
python3 -c "import json, lambda_function as L; print(json.dumps(L.lambda_handler({'action':'init'}, None), indent=1))"
echo "SETUP FINISHED"
