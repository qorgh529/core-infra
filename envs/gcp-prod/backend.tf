terraform {
  backend "gcs" {
    bucket = "vetcore-gcp-prod-sec-cmn-gcs-tfstate"
    prefix = "envs/gcp-prod"
  }
}
