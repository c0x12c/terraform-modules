module "storage_bucket" {
  source = "../../"

  bucket_name = "example-bucket"
  environment = "example-environment"

  soft_delete_policy = {
    retention_duration_seconds = 604800 # 7 days
  }

  # GCS applies a rule only when all its conditions match, so each rule sets one.
  lifecycle_rules = [
    {
      type                       = "Delete"
      age                        = 90
      days_since_noncurrent_time = null
    },
    {
      type                       = "Delete"
      age                        = null
      days_since_noncurrent_time = 30
    }
  ]

  logging = {
    enabled            = true
    destination_bucket = "log-bucket"
  }
}
