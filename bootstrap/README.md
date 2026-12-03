# bootstrap

Creates one S3 bucket per environment to store that environment's Terraform remote state.

## Why this exists

Each environment (`envs/dev`, `envs/prod`) keeps its state in S3. That bucket must exist before the environment can run `terraform init`, so this configuration runs **first, and only once**.

Bootstrap keeps its **own** state locally in `bootstrap/terraform.tfstate`, because the buckets it creates don't exist when it starts. That file is git-ignored; don't commit it.

## What it creates

One bucket per entry in `var.environments` (default `dev`, `prod`):

| Bucket | Used by |
|---|---|
| `platform-dev-tfstate-<account_id>-<region>` | `envs/dev` |
| `platform-prod-tfstate-<account_id>-<region>` | `envs/prod` |

Each bucket has:

- **Versioning**, so a bad apply can be rolled back to an earlier state.
- **Encryption at rest** (SSE-S3). State can contain secrets.
- **Public access blocked** and **ACLs disabled** (`BucketOwnerEnforced`).
- **An HTTPS-only bucket policy.**
- **A lifecycle rule** that deletes old state versions after `noncurrent_version_retention_days` (default 90).
- **`prevent_destroy`**, so `terraform destroy` refuses to delete it.

State locking uses S3 native locking (`use_lockfile = true` in each env's backend), so no DynamoDB table is needed.

## Usage

Local (Floci):

```bash
make up                              # start Floci
source scripts/env-local.sh          # point aws/terraform at Floci
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply
aws s3 ls                            # lists both state buckets
```

For real AWS, skip `make up` and `env-local.sh`, and use your normal AWS credentials.

## Inputs

| Name | Description | Default |
|---|---|---|
| `project` | Prefix for resource names | `platform` |
| `environments` | Environments that get a state bucket | `["dev", "prod"]` |
| `region` | Region for the buckets | `us-east-1` |
| `owner` | `Owner` tag value | `platform-team` |
| `noncurrent_version_retention_days` | Days to keep old state versions | `90` |

## Outputs

| Name | Description |
|---|---|
| `state_bucket_names` | Bucket name per environment, e.g. `{ dev = "platform-dev-tfstate-..." }` |
| `state_bucket_arns` | Bucket ARN per environment |
| `region` | Region of the buckets |

Each environment's backend config takes its `bucket` from `state_bucket_names`:

```bash
terraform -chdir=bootstrap output state_bucket_names
```

## Adding an environment

Add it to `environments`, e.g. `["dev", "staging", "prod"]`, then run `apply`. Existing buckets are unchanged.

## Deleting a bucket

`prevent_destroy` blocks this on purpose. To reset Floci, run `make down` and remove the data volume. On real AWS, removing a state bucket loses track of that environment's infrastructure: don't.
