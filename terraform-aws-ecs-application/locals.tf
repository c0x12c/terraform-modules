locals {
  notification_event_rules = [
    {
      name        = "${var.name}-ecs-deployment-events"
      description = "ECS Deployment State Changes"
      event_pattern = {
        source      = ["aws.ecs"]
        detail-type = ["ECS Deployment State Change"]
        resources = [
          {
            prefix = aws_ecs_service.this.id
          }
        ]
        detail = {
          # Deployment events identify the service in resources, not detail.clusterArn.
          eventName = var.notification_deployment_event_types
        }
      }
    },
    {
      name        = "${var.name}-ecs-service-events"
      description = "ECS Service State Changes"
      event_pattern = {
        source      = ["aws.ecs"]
        detail-type = ["ECS Service Action"]
        resources = [
          {
            prefix = aws_ecs_service.this.id
          }
        ]
        detail = {
          eventName  = var.notification_service_event_types
          clusterArn = [var.ecs_cluster_id]
        }
      }
    },
    {
      name        = "${var.name}-ecs-task-events"
      description = "ECS Task State Changes"
      event_pattern = {
        source      = ["aws.ecs"]
        detail-type = ["ECS Task State Change"]
        resources = [
          {
            prefix = "${replace(var.ecs_cluster_id, ":cluster/", ":task/")}/"
          }
        ]
        detail = {
          lastStatus = ["STOPPED"]
          stopCode   = var.notification_task_stop_codes
          clusterArn = [var.ecs_cluster_id]
          group      = ["service:${var.name}"]
        }
      }
    }
  ]

  cloudwatch_log_group_name = var.cloudwatch_log_group_name != null ? var.cloudwatch_log_group_name : "${var.name}-task"

  is_fargate = var.launch_type == "FARGATE" ? true : false

  # Which task definition revision aws_ecs_service.this runs.
  #
  # Default: this module's own revision, so Terraform is authoritative.
  #
  # With var.allow_external_task_definition_revisions: the newer of this module's
  # revision and the newest ACTIVE revision in the family. A deploy pipeline that
  # registers its own revision always produces a higher number, so an apply keeps
  # it instead of reverting the service; a task definition change made here also
  # produces a higher number, so Terraform can still deploy. Terraform keeps
  # ownership of what the task definition contains either way.
  #
  # Newest ACTIVE is deliberately not the same as "the revision the service is
  # running", and the difference bites on rollback: update-service moves the
  # pointer without deregistering the revision rolled away from, so that revision
  # stays ACTIVE and the next apply pulls the service back onto it. See the
  # rollback limitation in README.md.
  task_definition = var.allow_external_task_definition_revisions ? format(
    "%s:%d",
    aws_ecs_task_definition.this.family,
    max(
      aws_ecs_task_definition.this.revision,
      data.aws_ecs_task_definition.current[0].revision,
    ),
  ) : aws_ecs_task_definition.this.arn

  log_configuration = {
    logDriver = "awslogs"
    options = {
      "awslogs-group"         = aws_cloudwatch_log_group.this.name
      "awslogs-region"        = var.region
      "awslogs-stream-prefix" = var.awslogs_stream_prefix
    }
    secretOptions = []
  }

  additional_container_with_log_definitions = [
    for definition in var.additional_container_definitions : merge(
      {
        secrets     = var.container_secrets
        environment = var.container_environment
        logConfiguration = var.enabled_datadog_sidecar ? {
          logDriver = "awsfirelens"
          options = {
            Name           = "datadog"
            Host           = "http-intake.logs.${var.dd_site}"
            provider       = "ecs"
            dd_service     = definition.name
            dd_source      = definition.name
            dd_message_key = "log"
            dd_tags        = "project:${definition.name},env:${var.environment}"
            TLS            = "on"
            retry_limit    = "2"
          }
          secretOptions = [
            {
              name      = "apikey"
              valueFrom = var.dd_api_key_arn
            }
          ]
        } : local.log_configuration
      },
    definition)
  ]

  # Absent rather than null when unset, so existing callers get no new task definition revision.
  service_health_check = {
    for key, check in { healthCheck = var.container_health_check } : key => {
      command                       = check.command
      interval                      = check.interval
      timeout                       = check.timeout
      retries                       = check.retries
      startPeriod                   = check.start_period
    } if check != null
  }

  service_container_definition = [
    merge({
      name       = "${var.name}-container"
      image      = var.container_image
      essential  = true
      privileged = var.launch_type == "EC2" ? var.ec2_configuration.privileged : null

      linuxParameters = var.launch_type == "EC2" ? null : {
        sharedMemorySize   = var.ec2_configuration != null ? var.ec2_configuration.shared_memory_size : null
        initProcessEnabled = var.ec2_configuration != null ? var.ec2_configuration.init_process_enabled : null
      }

      user   = var.user
      cpu    = var.container_cpu
      memory = var.container_memory
      mountPoints = var.persistent_volume != null ? [
        {
          sourceVolume  = var.name
          containerPath = var.persistent_volume.path
          readOnly      = false
        }
      ] : []
      volumesFrom = []
      environment = var.container_environment
      secrets     = var.container_secrets
      portMappings = concat(
        var.enabled_port_mapping ? [{
          protocol      = "tcp"
          containerPort = var.container_port
          hostPort      = var.container_port
          name          = var.port_mapping_name
        }] : [],
        var.additional_port_mappings
      )
      dockerLabels = var.enabled_datadog_sidecar ? {
        "com.datadoghq.ad.check_names" : "[\"${var.name}\"]",
        "com.datadoghq.ad.init_configs" : "[{}]"
        "com.datadoghq.ad.instances" : "[{\"host\": \"%%host%%\", \"port\": ${var.container_port}]",
        "com.datadoghq.ad.logs" : "[{\"auto_multi_line_detection\": true}]",
      } : {}
      command    = var.container_command
      entryPoint = var.container_entryPoint
      logConfiguration = var.enabled_datadog_sidecar ? {
        logDriver = "awsfirelens"
        options = {
          Name           = "datadog"
          Host           = "http-intake.logs.${var.dd_site}"
          provider       = "ecs"
          dd_service     = var.name
          dd_source      = var.name
          dd_message_key = "log"
          dd_tags        = "project:${var.name},env:${var.environment}"
          TLS            = "on"
          retry_limit    = "2"
        }
        secretOptions = [
          {
            name      = "apikey"
            valueFrom = var.dd_api_key_arn
          }
        ]
      } : local.log_configuration
      dependsOn = concat(var.container_depends_on, var.enabled_datadog_sidecar ? [
        {
          containerName : "log_router"
          condition : "START"
        },
        {
          containerName : "datadog"
          condition : "START"
        }
      ] : [])
    }, local.service_health_check),
  ]

  // using fluent-bit to send logs directly to datadog
  log_router_definition = var.enabled_datadog_sidecar ? [
    {
      name         = "log_router"
      image        = "public.ecr.aws/aws-observability/aws-for-fluent-bit:stable"
      essential    = true
      cpu          = 10
      memory       = 128
      mountPoints  = []
      volumesFrom  = []
      portMappings = []
      user         = "0"
      environment  = []
      secrets      = []
      firelensConfiguration = {
        type = "fluentbit"
        options = {
          "enable-ecs-log-metadata" : "true"
        }
      }
    }
  ] : []

  // datadog sidecar
  dd_container_definition = var.enabled_datadog_sidecar ? [
    {
      name        = "datadog"
      image       = var.dd_agent_image
      essential   = true
      cpu         = 10
      memory      = 256
      mountPoints = []
      volumesFrom = []

      environment = concat([
        {
          name : "DD_APM_ENABLED",
          value : "true"
        },
        {
          name : "DD_APM_NON_LOCAL_TRAFFIC",
          value : "true"
        },
        {
          name : "DD_ENV",
          value : var.environment
        },
        {
          name : "DD_LOGS_INJECTION",
          value : "true"
        },
        {
          name : "DD_LOG_LEVEL",
          value : "warn"
        },
        {
          name : "DD_PROCESS_AGENT_ENABLED",
          value : "true"
        },
        {
          name : "DD_SITE",
          value : var.dd_site
        },
        {
          name : "DD_TRACE_ENABLED",
          value : "true"
        },
        {
          name : "ECS_FARGATE",
          value : "true"
        }
      ], var.dd_sidecar_environment)

      portMappings = [
        {
          protocol      = "tcp"
          containerPort = var.dd_port
          hostPort      = var.dd_port
        }
      ]

      secrets = [
        {
          name      = "DD_API_KEY"
          valueFrom = var.dd_api_key_arn
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.this.name
          awslogs-stream-prefix = "${var.name}-datadog"
          awslogs-region        = var.region
        }
        secretOptions = []
      }
    }
  ] : []

  container_definitions = concat(
    local.service_container_definition,
    local.dd_container_definition,
    local.log_router_definition,
    local.additional_container_with_log_definitions,
  )
}
