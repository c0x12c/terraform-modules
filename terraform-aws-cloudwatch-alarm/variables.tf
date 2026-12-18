variable "environment" {
  description = "Not used: alarm names come from `alarms[*].name` and the topic name from `sns_topic_name`. Kept so callers that set it still plan."
  type        = string
  default     = null
}

variable "datapoints_to_alarm" {
  description = "The number of datapoints that must be breaching to trigger the alarm. An alarm's own `datapoints_to_alarm` overrides it."
  type        = number
  default     = null
}

variable "notify_on_ok" {
  description = "Also notify the alarm's SNS topics when an alarm returns to OK."
  type        = bool
  default     = false
}

variable "notify_on_insufficient_data" {
  description = "Also notify the alarm's SNS topics when an alarm moves to INSUFFICIENT_DATA, so an alarm whose metric stops reporting does not go quiet."
  type        = bool
  default     = false
}

variable "queue_name" {
  description = "The queue name of the SQS queue."
  type        = string
  default     = null
}

#=============================#
# SNS                         #
#=============================#
variable "create_sns_topic" {
  description = "Creates a SNS Topic if `true`."
  type        = bool
  default     = true
}

variable "sns_topic_name" {
  description = "Name of the SNS topic to create. Defaults to Cloudwatch-Alarm-notification; set a unique name when more than one instance of this module creates a topic in the same account and region."
  type        = string
  default     = null
}

variable "sns_topic_arns" {
  description = "List of SNS topic ARNs to be used. If `create_sns_topic` is `true`, it merges the created SNS Topic by this module with this list of ARNs"
  type        = list(string)
  default     = []
}

variable "alarms" {
  description = <<-EOT
    A map of alarms to create. Each alarm watches either one metric (`metric_name`, `namespace`,
    `period`, `statistic`) or the result of `metric_queries`, such as metric math.
    `dimensions` is merged over the dimensions the module derives from the namespace-specific fields.
    In `metric_queries`, each query sets `expression` or `metric`, ids are unique, and exactly one
    returns data: an expression whenever the alarm has one. The namespace-specific fields
    (`queue_name`, `alb_name`, ...) apply only to single-metric alarms.
  EOT
  type = map(object({
    name                = string
    description         = string
    comparison_operator = string
    evaluation_periods  = string
    metric_name         = optional(string)
    namespace           = optional(string)
    period              = optional(string)
    statistic           = optional(string)
    threshold           = number
    datapoints_to_alarm = optional(number)
    treat_missing_data  = optional(string, "missing")
    dimensions          = optional(map(string), {})
    queue_name          = optional(string)
    alb_name            = optional(string)
    target_group_name   = optional(string)
    instance_id         = optional(string)
    auto_scaling_group  = optional(string)
    currency            = optional(string)
    linked_account      = optional(string)
    identifier          = optional(string)
    metric_queries = optional(list(object({
      id          = string
      expression  = optional(string)
      label       = optional(string)
      return_data = optional(bool)
      metric = optional(object({
        metric_name = string
        namespace   = string
        period      = number
        stat        = string
        unit        = optional(string)
        dimensions  = optional(map(string), {})
      }))
    })), [])
  }))

  validation {
    condition = alltrue([
      for alarm in values(var.alarms) : length(alarm.metric_queries) == 0 ? alarm.metric_name != null : alarm.metric_name == null
    ])
    error_message = "Each alarm sets either `metric_name` or `metric_queries`, not both."
  }

  validation {
    condition = alltrue([
      for alarm in values(var.alarms) : length(alarm.metric_queries) > 0 || (
        alarm.namespace != null && alarm.period != null && alarm.statistic != null
      )
    ])
    error_message = "An alarm without `metric_queries` sets `namespace`, `period` and `statistic`."
  }

  validation {
    condition = alltrue([
      for alarm in values(var.alarms) : length(alarm.metric_queries) == 0 || (
        alarm.namespace == null && alarm.period == null && alarm.statistic == null && length(alarm.dimensions) == 0 &&
        alltrue([
          for selector in [
            alarm.queue_name, alarm.alb_name, alarm.target_group_name, alarm.instance_id,
            alarm.auto_scaling_group, alarm.currency, alarm.linked_account, alarm.identifier,
          ] : selector == null
        ])
      )
    ])
    error_message = "An alarm with `metric_queries` sets `namespace`, `period`, `statistic` and `dimensions` inside each query's `metric`, not on the alarm, and sets none of `queue_name`, `alb_name`, `target_group_name`, `instance_id`, `auto_scaling_group`, `currency`, `linked_account` or `identifier`: the alarm ignores them."
  }

  validation {
    condition = alltrue(flatten([
      for alarm in values(var.alarms) : [
        for query in alarm.metric_queries : (query.expression == null) != (query.metric == null)
      ]
    ]))
    error_message = "Each entry in `metric_queries` sets exactly one of `expression` or `metric`."
  }

  validation {
    condition = alltrue(flatten([
      for alarm in values(var.alarms) : [
        for query in alarm.metric_queries : can(regex("^[a-z][a-zA-Z0-9_]{0,254}$", query.id))
      ]
    ]))
    error_message = "Each `metric_queries` id starts with a lowercase letter and holds only letters, digits and underscores, up to 255 characters."
  }

  validation {
    condition = alltrue([
      for alarm in values(var.alarms) : length(distinct(alarm.metric_queries[*].id)) == length(alarm.metric_queries)
    ])
    error_message = "The ids in an alarm's `metric_queries` are unique."
  }

  validation {
    condition = alltrue([
      for alarm in values(var.alarms) : length(alarm.metric_queries) == 0 || length([
        for query in alarm.metric_queries : query if query.return_data == true
      ]) == 1
    ])
    error_message = "Exactly one entry in an alarm's `metric_queries` sets `return_data = true`."
  }

  # CloudWatch alarms on the expression that returns data; a metric may return data only when the
  # alarm has no expression, as in a single cross-account metric.
  validation {
    condition = alltrue([
      for alarm in values(var.alarms) : length([for query in alarm.metric_queries : query if query.expression != null]) == 0 || alltrue([
        for query in alarm.metric_queries : query.expression != null if query.return_data == true
      ])
    ])
    error_message = "When an alarm's `metric_queries` has an `expression`, the entry with `return_data = true` is an expression."
  }

  validation {
    condition = alltrue([
      for alarm in values(var.alarms) : contains(["missing", "ignore", "breaching", "notBreaching"], alarm.treat_missing_data)
    ])
    error_message = "`treat_missing_data` is one of missing, ignore, breaching or notBreaching."
  }
}

variable "emails" {
  description = "Email addresses to subscribe to the SNS topic this module creates."
  type        = list(string)
  default     = []

  validation {
    condition     = var.create_sns_topic || length(var.emails) == 0
    error_message = "emails subscribe to the topic this module creates; leave it empty when create_sns_topic is false and subscribe to the topics in sns_topic_arns where they are managed."
  }
}
