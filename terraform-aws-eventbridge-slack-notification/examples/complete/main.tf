provider "aws" {
  region = "us-west-2"
}

module "notification" {
  source = "../../"

  name               = "example"
  environment        = "dev"
  slack_webhook_url  = var.slack_webhook_url
  lambda_source_file = "${path.module}/lambda/index.py"
  lambda_handler     = "index.handler"
  lambda_runtime     = "python3.12"
  event_rules = [{
    name        = "example-state-change"
    description = "Notify on instance state changes"
    event_pattern = {
      source        = ["aws.ec2"]
      "detail-type" = ["EC2 Instance State-change Notification"]
    }
  }]
}
