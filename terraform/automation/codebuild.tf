data "aws_iam_policy_document" "codebuild_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["codebuild.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "alb_terraform_codebuild" {
  name               = "${var.name_prefix}-alb-terraform-codebuild"
  assume_role_policy = data.aws_iam_policy_document.codebuild_assume_role.json

  tags = {
    Name = "${var.name_prefix}-alb-terraform-codebuild"
    Tier = "automation"
  }
}

data "aws_iam_policy_document" "alb_terraform_codebuild" {
  statement {
    sid    = "WriteCodeBuildLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]
    resources = ["${aws_cloudwatch_log_group.alb_terraform_codebuild.arn}:*"]
  }

  statement {
    sid    = "ReadTerraformStateBucketMetadata"
    effect = "Allow"
    actions = [
      "s3:GetBucketLocation",
      "s3:GetBucketVersioning"
    ]
    resources = ["arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket_name}"]
  }

  statement {
    sid       = "ListOnlyRequiredTerraformStatePrefixes"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = ["arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket_name}"]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values = [
        "foundation/terraform.tfstate",
        "staging/temporary-alb/terraform.tfstate",
        "staging/temporary-alb/terraform.tfstate.tflock"
      ]
    }
  }

  statement {
    sid    = "ReadFoundationAndTemporaryAlbState"
    effect = "Allow"
    actions = ["s3:GetObject"]
    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket_name}/foundation/terraform.tfstate",
      "arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket_name}/staging/temporary-alb/terraform.tfstate",
      "arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket_name}/staging/temporary-alb/terraform.tfstate.tflock"
    ]
  }

  statement {
    sid    = "ManageOnlyTemporaryAlbTerraformStateAndLock"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:DeleteObject"
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket_name}/staging/temporary-alb/terraform.tfstate",
      "arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket_name}/staging/temporary-alb/terraform.tfstate.tflock"
    ]
  }

  statement {
    sid    = "DescribeNetworkAndTargetInstances"
    effect = "Allow"
    actions = [
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeInstances",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSubnets",
      "ec2:DescribeTags",
      "ec2:DescribeVpcs"
    ]
    resources = ["*"]
  }

  statement {
    sid    = "ManageLoadBalancerResources"
    effect = "Allow"
    actions = [
      "elasticloadbalancing:AddTags",
      "elasticloadbalancing:CreateListener",
      "elasticloadbalancing:CreateLoadBalancer",
      "elasticloadbalancing:CreateTargetGroup",
      "elasticloadbalancing:DeleteListener",
      "elasticloadbalancing:DeleteLoadBalancer",
      "elasticloadbalancing:DeleteTargetGroup",
      "elasticloadbalancing:DeregisterTargets",
      "elasticloadbalancing:DescribeListeners",
      "elasticloadbalancing:DescribeListenerAttributes",
      "elasticloadbalancing:DescribeLoadBalancerAttributes",
      "elasticloadbalancing:DescribeLoadBalancers",
      "elasticloadbalancing:DescribeTags",
      "elasticloadbalancing:DescribeTargetGroupAttributes",
      "elasticloadbalancing:DescribeTargetGroups",
      "elasticloadbalancing:DescribeTargetHealth",
      "elasticloadbalancing:ModifyListener",
      "elasticloadbalancing:ModifyLoadBalancerAttributes",
      "elasticloadbalancing:ModifyTargetGroup",
      "elasticloadbalancing:ModifyTargetGroupAttributes",
      "elasticloadbalancing:RegisterTargets",
      "elasticloadbalancing:RemoveTags",
      "elasticloadbalancing:SetSecurityGroups",
      "elasticloadbalancing:SetSubnets"
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "alb_terraform_codebuild" {
  name   = "${var.name_prefix}-alb-terraform-codebuild-policy"
  role   = aws_iam_role.alb_terraform_codebuild.id
  policy = data.aws_iam_policy_document.alb_terraform_codebuild.json
}

resource "aws_cloudwatch_log_group" "alb_terraform_codebuild" {
  name              = "/aws/codebuild/${var.name_prefix}-alb-terraform"
  retention_in_days = var.log_retention_days
}

resource "aws_codebuild_project" "alb_terraform" {
  name           = "${var.name_prefix}-alb-terraform"
  description    = "Creates or destroys only the DevSync STAGING temporary ALB Terraform root."
  service_role   = aws_iam_role.alb_terraform_codebuild.arn
  build_timeout  = 30
  queued_timeout = 30

  concurrent_build_limit = 1

  source {
    type      = "NO_SOURCE"
    buildspec = file("${path.module}/buildspec.yml")
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"

    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = var.aws_region
    }

    environment_variable {
      name  = "TF_OPERATION"
      value = "UNSET"
    }

    environment_variable {
      name  = "CONFIRM_DESTROY"
      value = "NO"
    }
  }

  logs_config {
    cloudwatch_logs {
      status     = "ENABLED"
      group_name = aws_cloudwatch_log_group.alb_terraform_codebuild.name
    }
  }

  artifacts {
    type = "NO_ARTIFACTS"
  }

  depends_on = [
    aws_iam_role_policy.alb_terraform_codebuild,
    aws_cloudwatch_log_group.alb_terraform_codebuild
  ]

  tags = {
    Name = "${var.name_prefix}-alb-terraform"
    Tier = "automation"
  }
}

output "alb_terraform_codebuild_project_name" {
  description = "CodeBuild project that operates only the temporary ALB Terraform state."
  value       = aws_codebuild_project.alb_terraform.name
}

output "alb_terraform_codebuild_role_arn" {
  description = "Dedicated IAM role assumed by the ALB Terraform CodeBuild project."
  value       = aws_iam_role.alb_terraform_codebuild.arn
}
