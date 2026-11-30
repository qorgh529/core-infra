# Partial backend: bucket is injected with -backend-config="bucket=<state bucket>".
terraform {
  backend "gcs" {
    prefix = "envs/gcp-prod"
  }
}
