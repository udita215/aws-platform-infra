output "state_bucket_names" {
  description = "State bucket name per environment, e.g. { dev = \"platform-dev-tfstate-...\" }. Use as `bucket` in each env's backend config."
  value       = { for env, b in aws_s3_bucket.state : env => b.id }
}

output "state_bucket_arns" {
  description = "State bucket ARN per environment, for IAM policies that grant state access."
  value       = { for env, b in aws_s3_bucket.state : env => b.arn }
}

output "region" {
  description = "Region of the state buckets. Use as `region` in each env's backend config."
  value       = var.region
}
