provider "aws" {
  region = "us-west-2"
}

module "efs" {
  source = "../../"

  name                      = "example"
  environment               = "dev"
  private_subnet_ids        = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  cluster_security_group_id = "sg-0123456789abcdef0"
  filesystem_encrypted      = true
  efs_storage_class_name    = "efs"
  efs_backup_policy_status  = "ENABLED"
}
