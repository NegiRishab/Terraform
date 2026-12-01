# This root owns automation only. Existing compute, database, networking and
# SSM document resources remain owned by their original Terraform state roots.
data "terraform_remote_state" "foundation" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket_name
    key     = "foundation/terraform.tfstate"
    region  = var.aws_region
    encrypt = true
  }
}

data "terraform_remote_state" "staging" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket_name
    key     = "staging/data/terraform.tfstate"
    region  = var.aws_region
    encrypt = true
  }
}

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

locals {
  app_instance_ids = data.terraform_remote_state.foundation.outputs.app_instance_ids
  database_instance_id = data.terraform_remote_state.staging.outputs.database_ec2_instance_id
  all_instance_ids = concat(local.app_instance_ids, [local.database_instance_id])

  # SSM startup is for the two app instances only; database EC2 is lifecycle-managed separately.
  app_instance_arns = [
    for id in local.app_instance_ids :
    "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/${id}"
  ]

  ec2_instance_arns = [
    for id in local.all_instance_ids :
    "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/${id}"
  ]

  rds_instance_arn = "arn:${data.aws_partition.current.partition}:rds:${var.aws_region}:${data.aws_caller_identity.current.account_id}:db:${data.terraform_remote_state.staging.outputs.rds_instance_id}"

  ssm_document_arn = data.terraform_remote_state.foundation.outputs.app_refresh_and_start_ssm_document_arn
}

resource "aws_iam_role" "lifecycle_lambda" {
  name               = "${var.name_prefix}-lifecycle-lambda"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = {
    Name = "${var.name_prefix}-lifecycle-lambda"
    Tier = "automation"
  }
}

data "aws_iam_policy_document" "lifecycle_lambda" {
  # Describe APIs require Resource "*"; mutating APIs are scoped below.
  statement {
    sid       = "DescribeLifecycleResources"
    effect    = "Allow"
    actions   = ["ec2:DescribeInstances", "rds:DescribeDBInstances", "elasticloadbalancing:DescribeLoadBalancers"]
    resources = ["*"]
  }

  statement {
    sid    = "StartAndStopOnlyDevSyncInstances"
    effect = "Allow"
    actions = [
      "ec2:StartInstances",
      "ec2:StopInstances"
    ]
    resources = local.ec2_instance_arns
  }

  statement {
    sid    = "StartAndStopOnlyDevSyncPostgres"
    effect = "Allow"
    actions = [
      "rds:StartDBInstance",
      "rds:StopDBInstance"
    ]
    resources = [local.rds_instance_arn]
  }

  statement {
    sid       = "InvokeOnlyDevSyncAppStartupDocument"
    effect    = "Allow"
    actions   = ["ssm:SendCommand"]
    resources = concat([local.ssm_document_arn], local.app_instance_arns)
  }

  statement {
    sid    = "UpdateOnlyApplicationEnvObject"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::${var.app_config_bucket_name}/${var.app_config_object_key}"
    ]
  }

  statement {
    sid    = "WriteLambdaLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]
    resources = ["${aws_cloudwatch_log_group.lifecycle_lambda.arn}:*"]
  }
}

resource "aws_iam_role_policy" "lifecycle_lambda" {
  name   = "${var.name_prefix}-lifecycle-policy"
  role   = aws_iam_role.lifecycle_lambda.id
  policy = data.aws_iam_policy_document.lifecycle_lambda.json
}

resource "aws_cloudwatch_log_group" "lifecycle_lambda" {
  name              = "/aws/lambda/${var.name_prefix}-lifecycle"
  retention_in_days = var.log_retention_days
}

data "archive_file" "lifecycle_lambda" {
  type        = "zip"
  source_file = "${path.module}/src/lambda_function.py"
  output_path = "${path.module}/lifecycle_lambda.zip"
}

resource "aws_lambda_function" "lifecycle" {
  function_name    = "${var.name_prefix}-lifecycle"
  description      = "Starts/stops persistent DevSync compute and PostgreSQL, synchronizes the current temporary ALB origin into the private S3 application config, refreshes it on EC2, and starts the existing application."
  role             = aws_iam_role.lifecycle_lambda.arn
  runtime          = "python3.12"
  handler          = "lambda_function.lambda_handler"
  filename         = data.archive_file.lifecycle_lambda.output_path
  source_code_hash = data.archive_file.lifecycle_lambda.output_base64sha256
  timeout          = 60
  memory_size      = 256

  environment {
    variables = {
      APP_INSTANCE_IDS       = jsonencode(local.app_instance_ids)
      DATABASE_INSTANCE_ID   = local.database_instance_id
      RDS_INSTANCE_ID        = data.terraform_remote_state.staging.outputs.rds_instance_id
      SSM_DOCUMENT_NAME      = data.terraform_remote_state.foundation.outputs.app_refresh_and_start_ssm_document_name
      CONFIG_BUCKET          = var.app_config_bucket_name
      CONFIG_KEY             = var.app_config_object_key
      ALB_NAME               = "${var.name_prefix}-alb"
    }
  }

  depends_on = [
    aws_iam_role_policy.lifecycle_lambda,
    aws_cloudwatch_log_group.lifecycle_lambda
  ]

  tags = {
    Name = "${var.name_prefix}-lifecycle"
    Tier = "automation"
  }
}
