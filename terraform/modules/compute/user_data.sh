#!/bin/bash
set -euo pipefail

# Install and update the host tools required to run the existing Compose app.
dnf update -y
dnf install -y docker curl

# Start Docker at boot and allow the default Amazon Linux user to use it
# without sudo (new sessions pick up the updated group membership).
systemctl enable --now docker
usermod -aG docker ec2-user

# Amazon Linux 2023 does not include the Docker Compose v2 plugin with Docker.
# Install a pinned official Compose plugin release for reproducible bootstraps.
COMPOSE_VERSION="v5.6.0"
install -d -m 0755 /usr/local/lib/docker/cli-plugins
case "$(uname -m)" in
  x86_64)
    COMPOSE_ARCH="x86_64"
    ;;
  aarch64)
    COMPOSE_ARCH="aarch64"
    ;;
  *)
    echo "Unsupported CPU architecture: $(uname -m)" >&2
    exit 1
    ;;
esac

curl --fail --silent --show-error --location \
  "https://github.com/docker/compose/releases/download/${COMPOSE_VERSION}/docker-compose-linux-${COMPOSE_ARCH}" \
  --output /usr/local/lib/docker/cli-plugins/docker-compose
chmod 0755 /usr/local/lib/docker/cli-plugins/docker-compose

# Verify Docker Engine and the Compose plugin during first boot.
docker --version
docker compose version

# Amazon Linux 2023 includes the SSM Agent; ensure it starts on boot.
systemctl enable --now amazon-ssm-agent

install -d -m 0750 -o root -g root /opt/devsync
