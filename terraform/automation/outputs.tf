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


output "start_state_machine_arn" {
  description = "Step Functions state machine ARN for the DevSync start workflow."
  value       = aws_sfn_state_machine.start.arn
}

output "stop_state_machine_arn" {
  description = "Step Functions state machine ARN for the DevSync stop workflow."
  value       = aws_sfn_state_machine.stop.arn
}

output "start_event_rule_name" {
  description = "Disabled-by-default EventBridge rule for the start workflow."
  value       = aws_cloudwatch_event_rule.start.name
}

output "stop_event_rule_name" {
  description = "Disabled-by-default EventBridge rule for the stop workflow."
  value       = aws_cloudwatch_event_rule.stop.name
}
