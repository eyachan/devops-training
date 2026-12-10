output "artifacts_bucket" {
  value = module.artifacts_bucket.id
}

output "audit_table" {
  value = aws_dynamodb_table.audit.name
}

output "events_queue_url" {
  value = aws_sqs_queue.events.url
}

output "task_api_role_arn" {
  value = aws_iam_role.task_api.arn
}
