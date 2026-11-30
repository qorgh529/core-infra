# Tier 1: repo-committed public common values shared by AWS and GCP roots.
# Public metadata/tags ONLY. Cloud-specific values (account/project IDs, regions)
# live in the state buckets: tfvars/aws-common.tfvars, tfvars/gcp-common.tfvars.
# Root-specific values live in tfvars/<root-name>/terraform.tfvars in the state buckets.

project       = "vetcore"
env           = "prod"
team          = "aws2-core"
owner         = "platform"
cost_center   = "aws-team2-core"
managed_by    = "terraform"
lifecycle_tag = "persistent"
