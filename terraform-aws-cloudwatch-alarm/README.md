# Amazon CloudWatch Alarm Terraform module

Terraform module which creates Amazon CloudWatch Alarm resources.

## Usage

```hcl
module "cloudwatch-alarm" {
  source  = "terraform.c0x12c.com/c0x12c/cloudwatch-alarm/aws"
  version = "0.9.0"

  emails         = ["example-email"]
  sns_topic_name = "acme-dev-cloudwatch-alarms"
  alarms = {
    CPUUtilization = {
      name                = "acme-dev-cpu-utilization"
      description         = "example"
      comparison_operator = "example-comparison"
      evaluation_periods  = "1"
      metric_name         = "exammple-metric"
      namespace           = "example-namespace"
      period              = "example-period"
      statistic           = "Average"
      threshold           = "20"
    }
  }
}
```

An alarm on metric math sets `metric_queries` instead of `metric_name`. This one posts to an
existing topic on ALARM, OK and INSUFFICIENT_DATA:

```hcl
module "quota_alarms" {
  source  = "terraform.c0x12c.com/c0x12c/cloudwatch-alarm/aws"
  version = "0.9.0"

  create_sns_topic            = false
  sns_topic_arns              = [aws_sns_topic.alerts.arn]
  notify_on_ok                = true
  notify_on_insufficient_data = true

  alarms = {
    fargate_vcpu = {
      name                = "acme-prod-fargate-vcpu-quota"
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
            dimensions  = { Service = "Fargate", Type = "Resource", Resource = "vCPU", Class = "Standard/OnDemand" }
          }
        },
        {
          id          = "percent_of_quota"
          expression  = "usage / SERVICE_QUOTA(usage) * 100"
          return_data = true
        },
      ]
    }
  }
}
```

## Naming

The module names the alarms and the topic exactly as given in `alarms[*].name` and
`sns_topic_name`; it adds no prefix, because the project and environment belong to the caller.
Start each name with `<project>-<env>-`, as above, so the names of one project and environment
share a prefix for `describe-alarms --alarm-name-prefix`, IAM resource patterns and the console
search. Choose the names before the first apply: changing an alarm name or a topic name replaces
the resource, and a replaced topic loses its subscriptions. For the same reason the default topic
name stays `Cloudwatch-Alarm-notification`.

## Examples

- [Example complete](./examples/complete/)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.8 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 5.75 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.75.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_cloudwatch_metric_alarm.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_sns_topic.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic) | resource |
| [aws_sns_topic_subscription.target](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_alarms"></a> [alarms](#input\_alarms) | A map of alarms to create. Each alarm watches either one metric (`metric_name`, `namespace`,<br/>`period`, `statistic`) or the result of `metric_queries`, such as metric math.<br/>`dimensions` is merged over the dimensions the module derives from the namespace-specific fields.<br/>In `metric_queries`, each query sets `expression` or `metric`, ids are unique, and exactly one<br/>returns data: an expression whenever the alarm has one. The namespace-specific fields<br/>(`queue_name`, `alb_name`, ...) apply only to single-metric alarms. | <pre>map(object({<br/>    name                = string<br/>    description         = string<br/>    comparison_operator = string<br/>    evaluation_periods  = string<br/>    metric_name         = optional(string)<br/>    namespace           = optional(string)<br/>    period              = optional(string)<br/>    statistic           = optional(string)<br/>    threshold           = number<br/>    datapoints_to_alarm = optional(number)<br/>    treat_missing_data  = optional(string, "missing")<br/>    dimensions          = optional(map(string), {})<br/>    queue_name          = optional(string)<br/>    alb_name            = optional(string)<br/>    target_group_name   = optional(string)<br/>    instance_id         = optional(string)<br/>    auto_scaling_group  = optional(string)<br/>    currency            = optional(string)<br/>    linked_account      = optional(string)<br/>    identifier          = optional(string)<br/>    metric_queries = optional(list(object({<br/>      id          = string<br/>      expression  = optional(string)<br/>      label       = optional(string)<br/>      return_data = optional(bool)<br/>      metric = optional(object({<br/>        metric_name = string<br/>        namespace   = string<br/>        period      = number<br/>        stat        = string<br/>        unit        = optional(string)<br/>        dimensions  = optional(map(string), {})<br/>      }))<br/>    })), [])<br/>  }))</pre> | n/a | yes |
| <a name="input_create_sns_topic"></a> [create\_sns\_topic](#input\_create\_sns\_topic) | Creates a SNS Topic if `true`. | `bool` | `true` | no |
| <a name="input_datapoints_to_alarm"></a> [datapoints\_to\_alarm](#input\_datapoints\_to\_alarm) | The number of datapoints that must be breaching to trigger the alarm. An alarm's own `datapoints_to_alarm` overrides it. | `number` | `null` | no |
| <a name="input_emails"></a> [emails](#input\_emails) | Email addresses to subscribe to the SNS topic this module creates. | `list(string)` | `[]` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | Not used: alarm names come from `alarms[*].name` and the topic name from `sns_topic_name`. Kept so callers that set it still plan. | `string` | `null` | no |
| <a name="input_notify_on_insufficient_data"></a> [notify\_on\_insufficient\_data](#input\_notify\_on\_insufficient\_data) | Also notify the alarm's SNS topics when an alarm moves to INSUFFICIENT\_DATA, so an alarm whose metric stops reporting does not go quiet. | `bool` | `false` | no |
| <a name="input_notify_on_ok"></a> [notify\_on\_ok](#input\_notify\_on\_ok) | Also notify the alarm's SNS topics when an alarm returns to OK. | `bool` | `false` | no |
| <a name="input_queue_name"></a> [queue\_name](#input\_queue\_name) | The queue name of the SQS queue. | `string` | `null` | no |
| <a name="input_sns_topic_arns"></a> [sns\_topic\_arns](#input\_sns\_topic\_arns) | List of SNS topic ARNs to be used. If `create_sns_topic` is `true`, it merges the created SNS Topic by this module with this list of ARNs | `list(string)` | `[]` | no |
| <a name="input_sns_topic_name"></a> [sns\_topic\_name](#input\_sns\_topic\_name) | Name of the SNS topic to create. Defaults to Cloudwatch-Alarm-notification; set a unique name when more than one instance of this module creates a topic in the same account and region. | `string` | `null` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_alarm_arns"></a> [alarm\_arns](#output\_alarm\_arns) | ARN of each alarm, keyed like `alarms`. |
| <a name="output_alarm_names"></a> [alarm\_names](#output\_alarm\_names) | Name of each alarm, keyed like `alarms`. |
<!-- END_TF_DOCS -->
