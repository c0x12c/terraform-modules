mock_provider "aws" {
  # OpenTofu mocks computed attributes during plan with random strings, which the provider rejects
  # as a subscription's topic_arn.
  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:us-west-2:111111111111:Cloudwatch-Alarm-notification"
    }
  }
}

variables {
  environment      = "test"
  emails           = []
  create_sns_topic = false
  sns_topic_arns   = ["arn:aws:sns:us-west-2:111111111111:alarms"]
}

run "single_metric_alarm_keeps_its_previous_shape" {
  command = plan

  variables {
    alarms = {
      queue = {
        name                = "queue-depth"
        description         = "Queue is backing up."
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        metric_name         = "ApproximateNumberOfMessagesVisible"
        namespace           = "AWS/SQS"
        period              = "300"
        statistic           = "Maximum"
        threshold           = 100
        queue_name          = "jobs"
      }
    }
  }

  assert {
    condition     = aws_cloudwatch_metric_alarm.this["queue"].dimensions == tomap({ QueueName = "jobs" })
    error_message = "A single-metric alarm keeps the dimensions derived from its namespace."
  }

  assert {
    condition     = aws_cloudwatch_metric_alarm.this["queue"].ok_actions == null && aws_cloudwatch_metric_alarm.this["queue"].insufficient_data_actions == null
    error_message = "OK and INSUFFICIENT_DATA actions stay unset unless the notify flags are on."
  }

  assert {
    condition     = aws_cloudwatch_metric_alarm.this["queue"].treat_missing_data == "missing"
    error_message = "treat_missing_data defaults to AWS's own default, missing."
  }

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.this["queue"].metric_query) == 0
    error_message = "A single-metric alarm has no metric_query blocks."
  }
}

run "dimensions_merge_over_derived_ones" {
  command = plan

  variables {
    alarms = {
      queue = {
        name                = "queue-depth"
        description         = "Queue is backing up."
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        metric_name         = "ApproximateNumberOfMessagesVisible"
        namespace           = "AWS/SQS"
        period              = "300"
        statistic           = "Maximum"
        threshold           = 100
        queue_name          = "jobs"
        dimensions          = { QueueName = "jobs-dlq", Extra = "x" }
      }
    }
  }

  assert {
    condition     = aws_cloudwatch_metric_alarm.this["queue"].dimensions == tomap({ QueueName = "jobs-dlq", Extra = "x" })
    error_message = "dimensions overrides and extends the dimensions derived from the namespace."
  }
}

run "metric_math_alarm_with_all_notifications" {
  command = plan

  variables {
    datapoints_to_alarm         = 3
    notify_on_ok                = true
    notify_on_insufficient_data = true
    alarms = {
      quota = {
        name                = "fargate-vcpu-quota"
        description         = "Fargate vCPU use is near the quota."
        comparison_operator = "GreaterThanOrEqualToThreshold"
        evaluation_periods  = "3"
        datapoints_to_alarm = 1
        threshold           = 70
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

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.this["quota"].metric_query) == 2
    error_message = "Every entry in metric_queries becomes a metric_query block."
  }

  assert {
    condition     = aws_cloudwatch_metric_alarm.this["quota"].metric_name == null && aws_cloudwatch_metric_alarm.this["quota"].dimensions == null
    error_message = "A metric-math alarm sets no alarm-level metric or dimensions."
  }

  assert {
    condition = alltrue([
      for query in aws_cloudwatch_metric_alarm.this["quota"].metric_query :
      query.id == "usage" ? length(query.metric) == 1 && query.expression == null : length(query.metric) == 0 && query.return_data == true
    ])
    error_message = "The usage query carries the metric and the expression query returns the data."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.this["quota"].ok_actions == toset(var.sns_topic_arns) &&
      aws_cloudwatch_metric_alarm.this["quota"].insufficient_data_actions == toset(var.sns_topic_arns)
    )
    error_message = "The notify flags send OK and INSUFFICIENT_DATA to the alarm's topics."
  }

  assert {
    condition     = aws_cloudwatch_metric_alarm.this["quota"].datapoints_to_alarm == 1
    error_message = "An alarm's own datapoints_to_alarm overrides the module-level value."
  }

  assert {
    condition     = output.alarm_names == { quota = "fargate-vcpu-quota" }
    error_message = "alarm_names is keyed like alarms."
  }
}

run "rejects_metric_name_with_metric_queries" {
  command = plan

  variables {
    alarms = {
      both = {
        name                = "both"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_name         = "CPUUtilization"
        metric_queries      = [{ id = "e", expression = "1", return_data = true }]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_alarm_without_a_metric" {
  command = plan

  variables {
    alarms = {
      neither = {
        name                = "neither"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_single_metric_alarm_without_namespace_or_period" {
  command = plan

  variables {
    alarms = {
      partial = {
        name                = "partial"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_name         = "CPUUtilization"
        statistic           = "Average"
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_alarm_level_namespace_with_metric_queries" {
  command = plan

  variables {
    alarms = {
      stray = {
        name                = "stray"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        namespace           = "AWS/Usage"
        metric_queries      = [{ id = "e", expression = "1", return_data = true }]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_namespace_selector_with_metric_queries" {
  command = plan

  variables {
    alarms = {
      selector = {
        name                = "selector"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        alb_name            = "app/my-alb/0123456789abcdef"
        metric_queries      = [{ id = "e", expression = "1", return_data = true }]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_query_with_expression_and_metric" {
  command = plan

  variables {
    alarms = {
      mixed = {
        name                = "mixed"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_queries = [{
          id          = "m"
          expression  = "1"
          return_data = true
          metric      = { metric_name = "CPUUtilization", namespace = "AWS/EC2", period = 300, stat = "Average" }
        }]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_two_queries_returning_data" {
  command = plan

  variables {
    alarms = {
      two = {
        name                = "two"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_queries = [
          { id = "a", expression = "1", return_data = true },
          { id = "b", expression = "2", return_data = true },
        ]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_metric_returning_data_beside_an_expression" {
  command = plan

  variables {
    alarms = {
      raw = {
        name                = "raw"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_queries = [
          {
            id          = "usage"
            return_data = true
            metric      = { metric_name = "ResourceCount", namespace = "AWS/Usage", period = 300, stat = "Maximum" }
          },
          { id = "percent_of_quota", expression = "usage / SERVICE_QUOTA(usage) * 100", return_data = false },
        ]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "single_metric_query_returns_its_metric" {
  command = plan

  variables {
    alarms = {
      single = {
        name                = "single"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_queries = [{
          id          = "usage"
          return_data = true
          metric      = { metric_name = "ResourceCount", namespace = "AWS/Usage", period = 300, stat = "Maximum" }
        }]
      }
    }
  }

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.this["single"].metric_query) == 1
    error_message = "An alarm whose only query is a metric returns that metric; the expression rule does not apply."
  }
}

run "rejects_query_id_not_starting_with_a_lowercase_letter" {
  command = plan

  variables {
    alarms = {
      bad_id = {
        name                = "bad-id"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_queries = [{
          id          = "Usage_1"
          return_data = true
          metric      = { metric_name = "ResourceCount", namespace = "AWS/Usage", period = 300, stat = "Maximum" }
        }]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_duplicate_query_ids" {
  command = plan

  variables {
    alarms = {
      duplicate = {
        name                = "duplicate"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_queries = [
          {
            id     = "usage"
            metric = { metric_name = "ResourceCount", namespace = "AWS/Usage", period = 300, stat = "Maximum" }
          },
          { id = "usage", expression = "FILL(METRICS(), 0)", return_data = true },
        ]
      }
    }
  }

  expect_failures = [var.alarms]
}

run "rejects_unknown_treat_missing_data" {
  command = plan

  variables {
    alarms = {
      typo = {
        name                = "typo"
        description         = "x"
        comparison_operator = "GreaterThanThreshold"
        evaluation_periods  = "1"
        threshold           = 1
        metric_name         = "CPUUtilization"
        namespace           = "AWS/EC2"
        period              = "300"
        statistic           = "Average"
        treat_missing_data  = "not_breaching"
      }
    }
  }

  expect_failures = [var.alarms]
}

run "created_topic_keeps_its_default_name" {
  command = plan

  variables {
    create_sns_topic = true
    emails           = ["oncall@example.com"]
    alarms           = {}
  }

  assert {
    condition     = aws_sns_topic.this[0].name == "Cloudwatch-Alarm-notification"
    error_message = "Without sns_topic_name the topic keeps the name it had before the input existed."
  }

  assert {
    condition     = length(aws_sns_topic_subscription.target) == 1
    error_message = "Each email subscribes to the created topic."
  }
}

run "created_topic_takes_sns_topic_name" {
  command = plan

  variables {
    create_sns_topic = true
    sns_topic_name   = "prod-cloudwatch-alarms"
    alarms           = {}
  }

  assert {
    condition     = aws_sns_topic.this[0].name == "prod-cloudwatch-alarms"
    error_message = "sns_topic_name names the created topic."
  }
}

run "rejects_emails_without_a_created_topic" {
  command = plan

  variables {
    emails = ["oncall@example.com"]
    alarms = {}
  }

  expect_failures = [var.emails]
}
