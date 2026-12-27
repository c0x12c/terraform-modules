provider "aws" {
  region = "us-west-2"
}

module "fargate" {
  source = "../../"

  name              = "example"
  cluster_name      = "example-cluster"
  cluster_ip_family = "ipv4"
  subnet_ids        = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  fargate_profiles = {
    example = {
      selectors = [{
        namespace = "example"
        labels    = { workload = "example" }
      }]
    }
  }
  tags = { Environment = "dev" }
}
