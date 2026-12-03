# Bootstrap: creates one S3 bucket per environment to hold that environment's
# remote state, so dev and prod state are isolated at the bucket level.
# This configuration keeps its OWN state locally, because the buckets it would
# use do not exist until this runs.

data "aws_caller_identity" "current" {}

locals {
  # Account ID + region make each name globally unique, as S3 requires.
  # e.g. platform-dev-tfstate-000000000000-us-east-1
  state_bucket_names = {
    for env in var.environments :
    env => "${var.project}-${env}-tfstate-${data.aws_caller_identity.current.account_id}-${var.region}"
  }
}

resource "aws_s3_bucket" "state" {
  for_each = local.state_bucket_names

  bucket = each.value

  # Overrides the provider's default Environment = "shared" tag.
  tags = {
    Environment = each.key
  }

  # Losing a state bucket means losing track of that environment's infrastructure.
  lifecycle {
    prevent_destroy = true
  }
}

# Every state write keeps the previous version, so a bad apply can be rolled back.
resource "aws_s3_bucket_versioning" "state" {
  for_each = aws_s3_bucket.state

  bucket = each.value.id

  versioning_configuration {
    status = "Enabled"
  }
}

# State files can contain secrets (e.g. DB passwords), so encrypt at rest.
resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  for_each = aws_s3_bucket.state

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  for_each = aws_s3_bucket.state

  bucket = each.value.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Disable ACLs entirely; access is controlled only by IAM and bucket policy.
resource "aws_s3_bucket_ownership_controls" "state" {
  for_each = aws_s3_bucket.state

  bucket = each.value.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Reject any request that is not over HTTPS.
data "aws_iam_policy_document" "state" {
  for_each = aws_s3_bucket.state

  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]

    resources = [
      each.value.arn,
      "${each.value.arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  for_each = aws_s3_bucket.state

  bucket = each.value.id
  policy = data.aws_iam_policy_document.state[each.key].json

  # The public access block must exist first, or the policy call can be rejected.
  depends_on = [aws_s3_bucket_public_access_block.state]
}

# Keep storage costs bounded: delete old state versions after the retention period.
resource "aws_s3_bucket_lifecycle_configuration" "state" {
  for_each = aws_s3_bucket.state

  bucket = each.value.id

  rule {
    id     = "expire-noncurrent-state-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_version_retention_days
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.state]
}
