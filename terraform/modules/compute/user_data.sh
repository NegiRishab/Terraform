#!/bin/bash
set -euo pipefail

# Install host tools required for Docker Compose and private S3 config retrieval.
dnf update -y
dnf install -y docker curl awscli-2
systemctl enable --now docker
usermod -aG docker ec2-user

COMPOSE_VERSION="v5.6.0"
install -d -m 0755 /usr/local/lib/docker/cli-plugins
case "$(uname -m)" in
  x86_64) COMPOSE_ARCH="x86_64" ;;
  aarch64) COMPOSE_ARCH="aarch64" ;;
  *) echo "Unsupported CPU architecture: $(uname -m)" >&2; exit 1 ;;
esac

curl --fail --silent --show-error --location \
  "https://github.com/docker/compose/releases/download/${COMPOSE_VERSION}/docker-compose-linux-${COMPOSE_ARCH}" \
  --output /usr/local/lib/docker/cli-plugins/docker-compose
chmod 0755 /usr/local/lib/docker/cli-plugins/docker-compose

docker --version
docker compose version
aws --version

systemctl enable --now amazon-ssm-agent
install -d -m 0750 -o root -g root /opt/devsync
