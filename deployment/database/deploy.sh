#!/usr/bin/env bash
set -euo pipefail

DB_DIR="/opt/devsync/database"
REPO_RAW="https://raw.githubusercontent.com/NegiRishab/Terraform/main/deployment/database"

if [[ ! -f "${DB_DIR}/.env" ]]; then
  echo "Missing ${DB_DIR}/.env. Deliver the protected database environment file through SSM first." >&2
  exit 1
fi

chown root:root "${DB_DIR}/.env"
chmod 0600 "${DB_DIR}/.env"

if ! mountpoint -q /data/mongodb; then
  echo "/data/mongodb is not mounted. Mount the persistent EBS volume before starting MongoDB." >&2
  exit 1
fi

curl --fail --silent --show-error --location \
  "${REPO_RAW}/compose.data.yaml" \
  --output "${DB_DIR}/compose.data.yaml"

cd "${DB_DIR}"
docker compose --env-file .env -f compose.data.yaml up -d
docker compose --env-file .env -f compose.data.yaml ps
