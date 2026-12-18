locals {
  # <project>-<env>; every name below starts with it.
  name_prefix = "acme-dev"
}

module "cloudwatch_alarm" {
  source = "../../"

  emails         = ["example-email"]
  sns_topic_name = "${local.name_prefix}-cloudwatch-alarms"

  # Post recoveries and data gaps too, not only breaches.
  notify_on_ok                = true
  notify_on_insufficient_data = true

  alarms = {
    CPUUtilization = {
      name                = "${local.name_prefix}-cpu-utilization"
      description         = "example"
      comparison_operator = "example-comparison"
      evaluation_periods  = "1"
      metric_name         = "exammple-metric"
      namespace           = "example-namespace"
      period              = "example-period"
      statistic           = "Average"
      threshold           = "20"
    }

    # A metric with dimensions the module does not derive from a namespace-specific field.
    NatGatewayErrorPorts = {
      name                = "${local.name_prefix}-nat-gateway-error-port-allocation"
      description         = "The NAT gateway could not allocate a source port."
      comparison_operator = "GreaterThanThreshold"
      evaluation_periods  = "1"
      metric_name         = "ErrorPortAllocation"
      namespace           = "AWS/NATGateway"
      period              = "300"
      statistic           = "Sum"
      threshold           = 0
      treat_missing_data  = "notBreaching"
      dimensions          = { NatGatewayId = "nat-0123456789abcdef0" }
    }

    # Metric math: Fargate On-Demand vCPU use as a percentage of the quota AWS applies.
    FargateVcpuQuota = {
      name                = "${local.name_prefix}-fargate-vcpu-quota"
      description         = "Fargate On-Demand vCPU use is at or above 80% of the quota."
      comparison_operator = "GreaterThanOrEqualToThreshold"
      evaluation_periods  = "3"
      datapoints_to_alarm = 1
      threshold           = 80
      metric_queries = [
        {
          id = "usage"
          metric = {
            namespace   = "AWS/Usage"
            metric_name = "ResourceCount"
            period      = 300
            stat        = "Maximum"
            dimensions = {
              Service  = "Fargate"
              Type     = "Resource"
              Resource = "vCPU"
              Class    = "Standard/OnDemand"
            }
          }
        },
        {
          id          = "percent_of_quota"
          expression  = "usage / SERVICE_QUOTA(usage) * 100"
          label       = "Fargate On-Demand vCPU, % of quota"
          return_data = true
        },
      ]
    }
  }
}
