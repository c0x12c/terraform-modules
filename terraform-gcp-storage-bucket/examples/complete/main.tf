module "storage_bucket" {
  source = "../../"

  bucket_name = "example-bucket"
  environment = "example-environment"

  soft_delete_policy = {
    retention_duration_seconds = 604800 # 7 days
  }

  lifecycle_rules = [
    {
      age                        = 30
      type                       = "Delete"
      days_since_noncurrent_time = 30
    },
    {
      age                        = 60
      type                       = "SetStorageClass"
      days_since_noncurrent_time = 60
    }
  ]

  logging = {
    enabled            = true
    destination_bucket = "log-bucket"
  }
}
