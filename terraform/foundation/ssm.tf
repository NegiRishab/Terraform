# Reusable SSM command for refreshing the application environment and starting
# the existing Compose stack. Creating this document does not execute it.
resource "aws_ssm_document" "app_refresh_and_start" {
  name            = "${var.name_prefix}-app-refresh-and-start"
  document_type   = "Command"
  document_format = "JSON"

  content = jsonencode({
    schemaVersion = "2.2"
    description   = "Safely refresh the DevSync application .env from private S3, validate Compose configuration, then start the existing application services."
    parameters = {
      S3Bucket = {
        type           = "String"
        default        = var.app_config_bucket_name
        description    = "Private S3 bucket containing the application environment file."
        allowedPattern = "^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$"
      }
      S3Key = {
        type           = "String"
        default        = "${trimsuffix(var.app_config_prefix, "/")}/.env"
        description    = "S3 object key for the application environment file."
        allowedPattern = "^[A-Za-z0-9!_.*'()/=-]+$"
      }
      AppDirectory = {
        type        = "String"
        default     = "/opt/devsync"
        description = "Directory containing the existing application Compose file."
        allowedPattern = "^/[A-Za-z0-9._/-]+$"
      }
      ComposeFileName = {
        type        = "String"
        default     = "docker-compose.yaml"
        description = "Existing Docker Compose file name."
        allowedPattern = "^[A-Za-z0-9._-]+$"
      }
    }
    mainSteps = [{
      action = "aws:runShellScript"
      name   = "refreshValidateAndStart"
      inputs = {
        runCommand = [
          "set -eu",
          "APP_DIR='{{ AppDirectory }}'",
          "COMPOSE_FILE=\"$APP_DIR/{{ ComposeFileName }}\"",
          "ENV_FILE=\"$APP_DIR/.env\"",
          "CANDIDATE=\"$APP_DIR/.env.candidate.$$\"",
          "BACKUP=\"$APP_DIR/.env.backup.$(date +%Y%m%d%H%M%S).$$\"",
          "cleanup() { rm -f \"$CANDIDATE\"; }",
          "trap cleanup EXIT",
          "test -d \"$APP_DIR\"",
          "test -f \"$COMPOSE_FILE\"",
          "test -f \"$ENV_FILE\"",
          "aws s3 cp \"s3://{{ S3Bucket }}/{{ S3Key }}\" \"$CANDIDATE\" --only-show-errors",
          "test -s \"$CANDIDATE\"",
          "chmod 600 \"$CANDIDATE\"",
          "docker compose --env-file \"$CANDIDATE\" --project-directory \"$APP_DIR\" -f \"$COMPOSE_FILE\" config --quiet",
          "cp -p \"$ENV_FILE\" \"$BACKUP\"",
          "chmod 600 \"$BACKUP\"",
          "mv -f \"$CANDIDATE\" \"$ENV_FILE\"",
          "if ! docker compose --env-file \"$ENV_FILE\" --project-directory \"$APP_DIR\" -f \"$COMPOSE_FILE\" up -d; then",
          "  cp -p \"$BACKUP\" \"$ENV_FILE\"",
          "  docker compose --env-file \"$ENV_FILE\" --project-directory \"$APP_DIR\" -f \"$COMPOSE_FILE\" up -d || true",
          "  echo 'ERROR: Compose startup failed; previous .env restored.' >&2",
          "  exit 1",
          "fi",
          "echo 'CONFIG_REFRESH_SUCCESS'",
          "docker compose --env-file \"$ENV_FILE\" --project-directory \"$APP_DIR\" -f \"$COMPOSE_FILE\" ps --services --filter status=running"
        ]
      }
    }]
  })

  tags = {
    Name        = "${var.name_prefix}-app-refresh-and-start"
    Purpose     = "Application configuration delivery and Compose startup"
    Environment = "STAGING"
  }
}

# Reusable SSM command for gracefully stopping the existing application
# Compose services without removing containers, networks, or persistent files.
resource "aws_ssm_document" "app_stop" {
  name            = "${var.name_prefix}-app-stop"
  document_type   = "Command"
  document_format = "JSON"

  content = jsonencode({
    schemaVersion = "2.2"
    description   = "Gracefully stop the existing DevSync application Compose services without removing containers or networks."
    parameters = {
      AppDirectory = {
        type           = "String"
        default        = "/opt/devsync"
        description    = "Directory containing the existing application Compose file."
        allowedPattern = "^/[A-Za-z0-9._/-]+$"
      }
      ComposeFileName = {
        type           = "String"
        default        = "docker-compose.yaml"
        description    = "Existing Docker Compose file name."
        allowedPattern = "^[A-Za-z0-9._-]+$"
      }
    }
    mainSteps = [{
      action = "aws:runShellScript"
      name   = "stopApplication"
      inputs = {
        runCommand = [
          "set -eu",
          "APP_DIR='{{ AppDirectory }}'",
          "COMPOSE_FILE=\"$APP_DIR/{{ ComposeFileName }}\"",
          "test -d \"$APP_DIR\"",
          "test -f \"$COMPOSE_FILE\"",
          "docker compose --project-directory \"$APP_DIR\" -f \"$COMPOSE_FILE\" stop",
          "if [ -n \"$(docker compose --project-directory \"$APP_DIR\" -f \"$COMPOSE_FILE\" ps --services --filter status=running)\" ]; then",
          "  echo 'ERROR: One or more Compose services are still running.' >&2",
          "  exit 1",
          "fi",
          "echo 'APPLICATION_STOP_SUCCESS'"
        ]
      }
    }]
  })

  tags = {
    Name        = "${var.name_prefix}-app-stop"
    Purpose     = "Graceful application shutdown"
    Environment = "STAGING"
  }
}
