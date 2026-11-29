#!/bin/bash
set -euo pipefail

# Bootstrap only the host runtime. Application configuration and secrets
# are delivered later through SSM from the private S3 configuration object.
dnf install -y docker
systemctl enable docker
systemctl start docker

# Amazon Linux 2023 includes the SSM Agent; ensure it starts on boot.
systemctl enable amazon-ssm-agent
systemctl start amazon-ssm-agent

install -d -m 0750 -o root -g root /opt/devsync
