# Step Functions coordinates the existing lifecycle Lambda and the isolated
# temporary-ALB CodeBuild project. Schedules are disabled by default.
data "aws_iam_policy_document" "step_functions_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["states.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "step_functions" {
  name               = "${var.name_prefix}-step-functions"
  assume_role_policy = data.aws_iam_policy_document.step_functions_assume_role.json

  tags = {
    Name = "${var.name_prefix}-step-functions"
    Tier = "automation"
  }
}

data "aws_iam_policy_document" "step_functions" {
  statement {
    sid       = "InvokeLifecycleLambda"
    effect    = "Allow"
    actions   = ["lambda:InvokeFunction"]
    resources = [aws_lambda_function.lifecycle.arn, "${aws_lambda_function.lifecycle.arn}:*"]
  }

  statement {
    sid    = "RunOnlyTemporaryAlbTerraformBuild"
    effect = "Allow"
    actions = [
      "codebuild:StartBuild",
      "codebuild:BatchGetBuilds"
    ]
    resources = [aws_codebuild_project.alb_terraform.arn]
  }

  # Step Functions uses EventBridge rules internally to monitor .sync CodeBuild jobs.
  statement {
    sid    = "ManageStepFunctionsCodeBuildSyncEvents"
    effect = "Allow"
    actions = [
      "events:PutRule",
      "events:PutTargets",
      "events:DescribeRule",
      "events:DeleteRule",
      "events:RemoveTargets"
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "step_functions" {
  name   = "${var.name_prefix}-step-functions-policy"
  role   = aws_iam_role.step_functions.id
  policy = data.aws_iam_policy_document.step_functions.json
}

locals {
  lifecycle_lambda_arn = aws_lambda_function.lifecycle.arn
  codebuild_project_name = aws_codebuild_project.alb_terraform.name

  start_state_definition = {
    Comment = "Start persistent DevSync infrastructure, create the temporary ALB, synchronize its current HTTP origin into S3, then refresh and start the application."
    StartAt = "StartInfrastructure"
    States = {
      StartInfrastructure = {
        Type     = "Task"
        Resource = "arn:aws:states:::lambda:invoke"
        Parameters = {
          FunctionName = local.lifecycle_lambda_arn
          Payload      = { action = "start-infrastructure" }
        }
        ResultPath = "$.infrastructure_start"
        Next       = "WaitForInfrastructureStartup"
      }
      WaitForInfrastructureStartup = {
        Type    = "Wait"
        Seconds = var.infrastructure_start_wait_seconds
        Next    = "CreateOrReconcileAlb"
      }
      CreateOrReconcileAlb = {
        Type     = "Task"
        Resource = "arn:aws:states:::codebuild:startBuild.sync"
        Parameters = {
          ProjectName = local.codebuild_project_name
          EnvironmentVariablesOverride = [
            { Name = "TF_OPERATION", Value = "create", Type = "PLAINTEXT" }
          ]
        }
        ResultPath = "$.alb_build"
        Next       = "SyncCurrentAlbUrls"
      }
      SyncCurrentAlbUrls = {
        Type     = "Task"
        Resource = "arn:aws:states:::lambda:invoke"
        Parameters = {
          FunctionName = local.lifecycle_lambda_arn
          Payload      = { action = "sync-alb-urls" }
        }
        ResultPath = "$.alb_config_sync"
        Next       = "StartApplication"
      }
      StartApplication = {
        Type     = "Task"
        Resource = "arn:aws:states:::lambda:invoke"
        Parameters = {
          FunctionName = local.lifecycle_lambda_arn
          Payload      = { action = "start-application" }
        }
        ResultPath = "$.application_start"
        Next       = "WaitForApplicationStartup"
      }
      WaitForApplicationStartup = {
        Type    = "Wait"
        Seconds = var.application_start_wait_seconds
        End     = true
      }
    }
  }

  stop_state_definition = {
    Comment = "Destroy only the temporary ALB, then stop persistent DevSync EC2 and RDS resources."
    StartAt = "DestroyTemporaryAlb"
    States = {
      DestroyTemporaryAlb = {
        Type     = "Task"
        Resource = "arn:aws:states:::codebuild:startBuild.sync"
        Parameters = {
          ProjectName = local.codebuild_project_name
          EnvironmentVariablesOverride = [
            { Name = "TF_OPERATION", Value = "destroy", Type = "PLAINTEXT" },
            { Name = "CONFIRM_DESTROY", Value = "YES", Type = "PLAINTEXT" }
          ]
        }
        ResultPath = "$.alb_destroy"
        Next       = "StopInfrastructure"
      }
      StopInfrastructure = {
        Type     = "Task"
        Resource = "arn:aws:states:::lambda:invoke"
        Parameters = {
          FunctionName = local.lifecycle_lambda_arn
          Payload      = { action = "stop-infrastructure" }
        }
        ResultPath = "$.infrastructure_stop"
        End        = true
      }
    }
  }
}

resource "aws_sfn_state_machine" "start" {
  name       = "${var.name_prefix}-start-workflow"
  role_arn   = aws_iam_role.step_functions.arn
  definition = jsonencode(local.start_state_definition)
  type       = "STANDARD"

  depends_on = [aws_iam_role_policy.step_functions]

  tags = {
    Name = "${var.name_prefix}-start-workflow"
    Tier = "automation"
  }
}

resource "aws_sfn_state_machine" "stop" {
  name       = "${var.name_prefix}-stop-workflow"
  role_arn   = aws_iam_role.step_functions.arn
  definition = jsonencode(local.stop_state_definition)
  type       = "STANDARD"

  depends_on = [aws_iam_role_policy.step_functions]

  tags = {
    Name = "${var.name_prefix}-stop-workflow"
    Tier = "automation"
  }
}

data "aws_iam_policy_document" "eventbridge_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eventbridge_start" {
  name               = "${var.name_prefix}-eventbridge-start"
  assume_role_policy = data.aws_iam_policy_document.eventbridge_assume_role.json
}

resource "aws_iam_role" "eventbridge_stop" {
  name               = "${var.name_prefix}-eventbridge-stop"
  assume_role_policy = data.aws_iam_policy_document.eventbridge_assume_role.json
}

resource "aws_iam_role_policy" "eventbridge_start" {
  name = "${var.name_prefix}-eventbridge-start-policy"
  role = aws_iam_role.eventbridge_start.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["states:StartExecution"]
      Resource = aws_sfn_state_machine.start.arn
    }]
  })
}

resource "aws_iam_role_policy" "eventbridge_stop" {
  name = "${var.name_prefix}-eventbridge-stop-policy"
  role = aws_iam_role.eventbridge_stop.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["states:StartExecution"]
      Resource = aws_sfn_state_machine.stop.arn
    }]
  })
}

resource "aws_cloudwatch_event_rule" "start" {
  name                = "${var.name_prefix}-start-schedule"
  description         = "Starts DevSync using the start Step Functions workflow."
  schedule_expression = var.start_schedule_expression
  state               = var.enable_start_schedule ? "ENABLED" : "DISABLED"
}

resource "aws_cloudwatch_event_target" "start" {
  rule     = aws_cloudwatch_event_rule.start.name
  arn      = aws_sfn_state_machine.start.arn
  role_arn = aws_iam_role.eventbridge_start.arn
}

resource "aws_cloudwatch_event_rule" "stop" {
  name                = "${var.name_prefix}-stop-schedule"
  description         = "Stops DevSync using the stop Step Functions workflow."
  schedule_expression = var.stop_schedule_expression
  state               = var.enable_stop_schedule ? "ENABLED" : "DISABLED"
}

resource "aws_cloudwatch_event_target" "stop" {
  rule     = aws_cloudwatch_event_rule.stop.name
  arn      = aws_sfn_state_machine.stop.arn
  role_arn = aws_iam_role.eventbridge_stop.arn
}
