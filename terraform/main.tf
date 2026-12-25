# --- SNS topic that carries failure events to n8n ---

resource "aws_sns_topic" "errors" {
  name              = "${var.name}-errors"
  signature_version = 2 # sign messages with SHA256
}

resource "aws_sns_topic_subscription" "n8n" {
  count = var.n8n_webhook_url == "" ? 0 : 1

  topic_arn = aws_sns_topic.errors.arn
  protocol  = split(":", var.n8n_webhook_url)[0]
  endpoint  = var.n8n_webhook_url

  # The n8n workflow confirms the subscription itself.
  endpoint_auto_confirms = true
}

# --- Test function that always fails ---

data "archive_file" "lambda" {
  type        = "zip"
  source_file = "${path.module}/../lambda/lambda_trigger.py"
  output_path = "${path.module}/build/lambda.zip"
}

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.name}-test"
  retention_in_days = 7
}

resource "aws_lambda_function" "test" {
  function_name    = "${var.name}-test"
  role             = aws_iam_role.lambda.arn
  runtime          = "python3.12"
  handler          = "lambda_trigger.lambda_handler"
  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256

  depends_on = [aws_cloudwatch_log_group.lambda]
}

resource "aws_lambda_function_event_invoke_config" "test" {
  function_name          = aws_lambda_function.test.function_name
  maximum_retry_attempts = var.retry_attempts

  destination_config {
    on_failure {
      destination = aws_sns_topic.errors.arn
    }
  }

  # Lambda checks that the role can publish when the destination is set.
  depends_on = [aws_iam_role_policy.lambda]
}

# --- Permissions: write own logs, publish to this topic, nothing else ---

data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "lambda" {
  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.lambda.arn}:*"]
  }

  statement {
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.errors.arn]
  }
}

resource "aws_iam_role" "lambda" {
  name               = "${var.name}-lambda"
  assume_role_policy = data.aws_iam_policy_document.assume.json
}

resource "aws_iam_role_policy" "lambda" {
  name   = "logs-and-sns"
  role   = aws_iam_role.lambda.id
  policy = data.aws_iam_policy_document.lambda.json
}
