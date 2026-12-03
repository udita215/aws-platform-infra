# The endpoint is NOT set here. Locally, AWS_ENDPOINT_URL (from .env) points the
# provider at Floci; without it, the same code targets real AWS.
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = var.project
      Environment = "shared"
      Owner       = var.owner
      ManagedBy   = "terraform"
      Component   = "bootstrap"
    }
  }
}
