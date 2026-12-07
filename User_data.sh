#! /bin/bash -x
set -e
INSTANCE_ID=$( TOKEN=`curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600"` \
&& curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id )

whoami
apt update -y
apt-get install -y nginx
systemctl enable nginx
systemctl start nginx

cat > /var/www/html/index.html <<HTML
<!doctype html>
<html>
  <head><title>Terraform on AWS</title></head>
  <body style="font-family: sans-serif; max-width: 40em; margin: 4em auto;">
    <h1>Deployed with Terraform on AWS</h1>
    <p>Ubuntu 24.04 + nginx, built from code.</p>
    <p>Server: $(hostname)</p>
    </body>
</html>
HTML
