output "lifecycle_lambda_function_name" {
  description = "Name of the DevSync lifecycle Lambda function."
  value       = aws_lambda_function.lifecycle.function_name
}

output "lifecycle_lambda_arn" {
  description = "ARN of the DevSync lifecycle Lambda function."
  value       = aws_lambda_function.lifecycle.arn
}

output "lifecycle_lambda_role_arn" {
  description = "Least-privilege execution role used by the lifecycle Lambda."
  value       = aws_iam_role.lifecycle_lambda.arn
}

output "lifecycle_log_group_name" {
  description = "CloudWatch Logs group for lifecycle Lambda execution logs."
  value       = aws_cloudwatch_log_group.lifecycle_lambda.name
}
