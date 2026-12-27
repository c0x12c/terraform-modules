provider "aws" {
  region = "us-west-2"
}

module "node_group" {
  source = "../../"

  name               = "example"
  cluster_name       = "example-cluster"
  subnet_ids         = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  min_size           = 1
  max_size           = 3
  desired_size       = 2
  cluster_version    = "1.37"
  node_group_version = "1.37"
  instance_types     = ["t3.medium"]
  capacity_type      = "ON_DEMAND"
  disk_size          = 20
  labels             = { workload = "example" }
  tags               = { Environment = "dev" }
}
