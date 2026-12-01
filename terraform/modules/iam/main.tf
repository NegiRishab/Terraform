data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "app_config_read" {
  statement {
    sid       = "ReadApplicationConfigObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["arn:${data.aws_partition.current.partition}:s3:::${var.app_config_bucket_name}/${trimsuffix(var.app_config_prefix, "/")}/*"]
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

data "aws_partition" "current" {}

# The updater can read and write only the single application .env object.
data "aws_iam_policy_document" "config_updater" {
  statement {
    sid    = "ReadAndUpdateApplicationEnvObject"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::${var.app_config_bucket_name}/${trimsuffix(var.app_config_prefix, "/")}/.env"
    ]
  }
}

resource "aws_iam_role" "app" {
  name               = "${var.name_prefix}-app-ec2"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-app-ec2"
    Tier = "application"
  })
}

resource "aws_iam_role" "config_updater_lambda" {
  name               = "${var.name_prefix}-config-updater-lambda"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-config-updater-lambda"
    Tier = "automation"
  })
}

resource "aws_iam_role" "database" {
  name               = "${var.name_prefix}-database-ec2"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-database-ec2"
    Tier = "database"
  })
}

resource "aws_iam_role_policy_attachment" "app_ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "database_ssm" {
  role       = aws_iam_role.database.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "app_config_read" {
  name   = "${var.name_prefix}-app-config-read"
  role   = aws_iam_role.app.id
  policy = data.aws_iam_policy_document.app_config_read.json
}

resource "aws_iam_role_policy" "config_updater" {
  name   = "${var.name_prefix}-config-updater-env-object"
  role   = aws_iam_role.config_updater_lambda.id
  policy = data.aws_iam_policy_document.config_updater.json
}

resource "aws_iam_instance_profile" "app" {
  name = "${var.name_prefix}-app-ec2"
  role = aws_iam_role.app.name

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-app-ec2"
    Tier = "application"
  })
}

resource "aws_iam_instance_profile" "database" {
  name = "${var.name_prefix}-database-ec2"
  role = aws_iam_role.database.name

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-database-ec2"
    Tier = "database"
  })
}
