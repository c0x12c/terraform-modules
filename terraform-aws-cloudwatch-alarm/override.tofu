terraform {
  # OpenTofu reads this file in addition to versions.tf; Terraform ignores .tofu files. The floor is
  # 1.9.0 because the emails validation refers to var.create_sns_topic, and OpenTofu 1.8 rejects a
  # validation condition that refers to another variable.
  required_version = ">= 1.9.0"
}
