output "app_role_arn" {
  description = "ARN of the application EC2 IAM role."
  value       = aws_iam_role.app.arn
}

output "app_instance_profile_name" {
  description = "Instance profile name for both application EC2 instances."
  value       = aws_iam_instance_profile.app.name
}

output "database_role_arn" {
  description = "ARN of the database EC2 IAM role."
  value       = aws_iam_role.database.arn
}

output "database_instance_profile_name" {
  description = "Instance profile name for the persistent database EC2 instance."
  value       = aws_iam_instance_profile.database.name
}

output "config_updater_lambda_role_arn" {
  description = "ARN of the Lambda role allowed to read and update only the application .env object."
  value       = aws_iam_role.config_updater_lambda.arn
}
