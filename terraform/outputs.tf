output "sns_topic_arn" {
  description = "Paste this into the Settings node of the n8n workflow."
  value       = aws_sns_topic.errors.arn
}

output "test_command" {
  description = "Triggers a test failure."
  value       = "aws lambda invoke --region ${var.region} --function-name ${aws_lambda_function.test.function_name} --invocation-type Event response.json"
}
