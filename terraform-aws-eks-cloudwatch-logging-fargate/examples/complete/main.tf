provider "aws" {
  region = "us-west-2"
}

module "logging" {
  source = "../../"

  name                                    = "example"
  region                                  = "us-west-2"
  fargate_profile_pod_execution_role_name = "example-fargate-pod-execution"
}
