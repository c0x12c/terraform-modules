locals {
  alarm_actions = var.create_sns_topic ? concat([aws_sns_topic.this[0].arn], var.sns_topic_arns) : var.sns_topic_arns
}

/*
https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm
*/
resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = var.alarms

  alarm_name          = each.value.name
  alarm_description   = each.value.description
  comparison_operator = each.value.comparison_operator
  evaluation_periods  = each.value.evaluation_periods
  metric_name         = each.value.metric_name
  namespace           = each.value.namespace
  period              = each.value.period
  statistic           = each.value.statistic
  threshold           = each.value.threshold
  treat_missing_data  = each.value.treat_missing_data
  datapoints_to_alarm = each.value.datapoints_to_alarm != null ? each.value.datapoints_to_alarm : var.datapoints_to_alarm

  alarm_actions = local.alarm_actions
  # null rather than an empty list leaves alarms created before these inputs existed unchanged.
  ok_actions                = var.notify_on_ok ? local.alarm_actions : null
  insufficient_data_actions = var.notify_on_insufficient_data ? local.alarm_actions : null

  # Alarm-level dimensions conflict with metric_query in the provider schema; a query's metric
  # carries its own.
  dimensions = length(each.value.metric_queries) > 0 ? null : merge(
    each.value.namespace == "AWS/ApplicationELB" ? merge(
      { LoadBalancer = each.value.alb_name },
      each.value.target_group_name != null ? { TargetGroup = each.value.target_group_name } : {}
    ) : {},
    each.value.namespace == "AWS/Billing" ? merge(
      { Currency = each.value.currency },
      { LinkedAccount = each.value.linked_account }
    ) : {},
    each.value.namespace == "AWS/EC2" ? merge(
      each.value.instance_id != null ? { InstanceId = each.value.instance_id } : {},
      each.value.auto_scaling_group != null ? { AutoScalingGroupName = each.value.auto_scaling_group } : {},
    ) : {},
    each.value.namespace == "AWS/RDS" ? merge(
      each.value.identifier != null ? { DBInstanceIdentifier = each.value.identifier } : {},
    ) : {},
    each.value.namespace == "AWS/SQS" ? { QueueName = each.value.queue_name } : {},
    each.value.dimensions,
  )

  dynamic "metric_query" {
    for_each = each.value.metric_queries

    content {
      id          = metric_query.value.id
      expression  = metric_query.value.expression
      label       = metric_query.value.label
      return_data = metric_query.value.return_data

      dynamic "metric" {
        for_each = metric_query.value.metric != null ? [metric_query.value.metric] : []

        content {
          metric_name = metric.value.metric_name
          namespace   = metric.value.namespace
          period      = metric.value.period
          stat        = metric.value.stat
          unit        = metric.value.unit
          dimensions  = metric.value.dimensions
        }
      }
    }
  }
}

/*
https://registry.terraform.io/providers/hashicorp/aws/2.48.0/docs/resources/sns_topic
*/
resource "aws_sns_topic" "this" {
  count = var.create_sns_topic ? 1 : 0
  name  = coalesce(var.sns_topic_name, "Cloudwatch-Alarm-notification")
}

/*
https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription
*/
resource "aws_sns_topic_subscription" "target" {
  for_each  = toset(var.emails)
  topic_arn = aws_sns_topic.this[0].arn
  protocol  = "email"
  endpoint  = each.value
}
