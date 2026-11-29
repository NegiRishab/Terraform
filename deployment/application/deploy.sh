#!/usr/bin/env bash
set -euo pipefail

CONFIG_BUCKET="${1:?Usage: deploy.sh <config-bucket-name>}"
AWS_REGION="${AWS_REGION:-ap-southeast-2}"
APP_DIR="/opt/devsync/application"
REPO_RAW="https://raw.githubusercontent.com/NegiRishab/Terraform/main/deployment/application"

install -d -m 0750 -o root -g root "${APP_DIR}/certs"

# The EC2 instance role can read only the app-config/ prefix in this bucket.
aws s3 cp "s3://${CONFIG_BUCKET}/app-config/staging.env" "${APP_DIR}/.env" --region "${AWS_REGION}"
chown root:root "${APP_DIR}/.env"
chmod 0600 "${APP_DIR}/.env"

curl --fail --silent --show-error --location \
  "https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem" \
  --output "${APP_DIR}/certs/global-bundle.pem"
chmod 0644 "${APP_DIR}/certs/global-bundle.pem"

curl --fail --silent --show-error --location \
  "${REPO_RAW}/compose.app.yaml" \
  --output "${APP_DIR}/compose.app.yaml"

cd "${APP_DIR}"

# Run the existing one-shot TypeORM migration before starting the app stack.
docker compose --env-file .env -f compose.app.yaml --profile migration run --rm backend-migrate

docker compose --env-file .env -f compose.app.yaml up -d

docker compose --env-file .env -f compose.app.yaml ps
