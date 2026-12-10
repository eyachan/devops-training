locals {
  name = "${var.project}-${var.environment}"
}

# ---------- S3: artifacts bucket (through a reusable module) ----------
module "artifacts_bucket" {
  source = "./modules/s3-bucket"

  bucket_name                   = "${local.name}-artifacts"
  noncurrent_version_expiration = 30
}

# ---------- DynamoDB: audit log table ----------
resource "aws_dynamodb_table" "audit" {
  name         = "${local.name}-audit"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "pk"
  range_key    = "sk"

  attribute {
    name = "pk"
    type = "S"
  }

  attribute {
    name = "sk"
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }
}

# ---------- SQS: events queue + dead-letter queue ----------
resource "aws_sqs_queue" "events_dlq" {
  name                      = "${local.name}-events-dlq"
  message_retention_seconds = 1209600 # 14 days
}

resource "aws_sqs_queue" "events" {
  name                       = "${local.name}-events"
  visibility_timeout_seconds = 30

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.events_dlq.arn
    maxReceiveCount     = 5
  })
}

# ---------- IAM: least-privilege role for the app ----------
data "aws_iam_policy_document" "assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "task_api" {
  name               = "${local.name}-task-api"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

data "aws_iam_policy_document" "task_api" {
  statement {
    sid       = "ReadWriteArtifacts"
    actions   = ["s3:GetObject", "s3:PutObject"]
    resources = ["${module.artifacts_bucket.arn}/*"]
  }

  statement {
    sid       = "WriteAudit"
    actions   = ["dynamodb:PutItem", "dynamodb:GetItem", "dynamodb:Query"]
    resources = [aws_dynamodb_table.audit.arn]
  }

  statement {
    sid       = "SendEvents"
    actions   = ["sqs:SendMessage"]
    resources = [aws_sqs_queue.events.arn]
  }
}

resource "aws_iam_policy" "task_api" {
  name   = "${local.name}-task-api"
  policy = data.aws_iam_policy_document.task_api.json
}

resource "aws_iam_role_policy_attachment" "task_api" {
  role       = aws_iam_role.task_api.name
  policy_arn = aws_iam_policy.task_api.arn
}
