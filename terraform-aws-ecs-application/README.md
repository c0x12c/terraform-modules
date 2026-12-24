# AWS ECS Terraform module

Terraform module which creates ECS (Elastic Container Service) resources on AWS.

This module will create the components below:

- IAM roles for task execution role and task
  roles, [definition](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_execution_IAM_role.html)
- ECS service with it's task, along with the definition for auto scaling based on memory and CPU
- A Route53 DNS record that register the ALB DNS name as it's target
- Registering the ECS service as the target for the input ALB, the traffic with the correct Host name will be pass
  through the ALB to this ECS service
- A security group for ECS service so that only traffic from ALB is accepted

## Usage

### Create a ECS application

```hcl
module "application" {
  source  = "terraform.c0x12c.com/c0x12c/ecs-application/aws"
  version = "2.2.0"

  name                          = "example-service"
  environment                   = "dev"
  region                        = "us-west-2"
  subnet_ids = [] # the subnet objects should be passed
  additional_iam_policy_arns = []
  container_port                = 8080
  container_cpu                 = 512
  container_memory              = 2048
  alb_dns_name                  = "example.us-west-2.elb.amazonaws.com"
  alb_security_groups = ["sg-0ea3ae12345678"]
  alb_zone_id = "Z1H1FL5HABSF5" # us-west-2 hosted zone for ALB
  aws_lb_listener_arn           = "arn:aws:elasticloadbalancing:us-west-2:123456789012:loadbalancer/app/my-load-balancer/50dc6c495c0c9188"
  aws_lb_listener_rule_priority = 100
  container_environment = [
    {
      name  = "MICRONAUT_ENVIRONMENTS",
      value = "dev"
    }
  ]
  container_secrets = [
    {
      name      = "DB_PASSWORD",
      valueFrom = "arn:aws:ssm:us-west-2:1234567899:parameter/DB_PASSWORD"
    }
  ]
  container_image       = "1234567899.dkr.ecr.us-west-2.amazonaws.com/example:latest"
  dns_name              = "example"
  ecs_cluster_id        = "example-cluster-id"
  ecs_cluster_name      = "example-cluster-name"
  ecs_execution_policy_arns = []
  route53_zone_id       = "example"
  vpc_id                = "vpc-0131eae12345678"
  service_desired_count = 2
  service_max_capacity  = 2

  additional_container_definitions = [
    {
      name      = "api-migration"
      image     = "1234567899.dkr.ecr.us-west-2.amazonaws.com/example:migration-latest"
      essential = false
      cpu       = 10
      memory    = 256
      mountPoints = []
      volumesFrom = []
      environment = [
        {
          "name" : "ECS_FARGATE",
          "value" : "true"
        }
      ]
      secrets = [
        {
          name      = "DB_PASSWORD"
          valueFrom = "arn:aws:ssm:us-west-2:1234567899:parameter/DB_PASSWORD"
        }
      ]
    }
  ]

  persistent_volume = null
}
```

### Scoping execution-role secret access

Set these inputs in the application module call to restrict secret injection access:

```hcl
task_execution_secret_arns = [
  "arn:aws:secretsmanager:us-west-2:123456789012:secret:app/database-*"
]
task_execution_ssm_parameter_arns = [
  "arn:aws:ssm:us-west-2:123456789012:parameter/app/DB_PASSWORD"
]
```

Use the full Secrets Manager ARN including its random suffix, or a name-prefix
wildcard as shown. Omit the `:json-key::` selector from a `valueFrom` ARN.
Each input defaults to `["*"]` to preserve existing access. Set either input to
`[]` to omit that service's read policy. The SSM-only examples disable the Secrets
Manager policy and scope SSM access to the parameter used by `container_secrets`.

### When a CI pipeline deploys the service

By default this module is the deployer: it registers a task definition revision
and pins the service to it, so `terraform apply` is what ships a new image.

If instead a CI pipeline deploys - building an image, calling
`aws ecs register-task-definition` with the new tag, then `update-service` -
those revisions are invisible to Terraform. The service moves forward, the
module's state does not, and the next apply reverts the service to the module's
own revision, undoing the deployment. That apply need not be related to ECS at
all; any change anywhere in the root module triggers it.

Set `allow_external_task_definition_revisions = true` for that setup:

```hcl
module "application" {
  source  = "terraform.c0x12c.com/c0x12c/ecs-application/aws"
  version = "~> 2.9"

  allow_external_task_definition_revisions = true

  # ...
}
```

The service then runs whichever revision of the family is newer - the module's
own, or the newest ACTIVE revision in the family. The pipeline's revision is
always higher, so an apply keeps it; a task definition change made here is also
higher, so Terraform can still deploy. Ownership splits cleanly: Terraform
decides what the task definition contains, the pipeline decides which revision
runs.

Note that with this enabled, a task definition change made through Terraform
takes effect on the next apply as usual, but the plan shows the service's
`task_definition` as "known after apply" rather than a concrete revision.

#### Limitation: an apply can undo a rollback

"Newest ACTIVE revision in the family" is not the same thing as "the revision
the service is running", and the two only diverge in one situation that matters:
a rollback.

Rolling a service back with `update-service --task-definition myapp:5` moves the
service's pointer; it does not deregister the revision you rolled away from. So
`myapp:6` stays ACTIVE, and the next apply - including one that touches nothing
related to ECS - computes `max(5, 6)` and puts the service back on the revision
you just rolled off:

| step | module registers | newest ACTIVE | service runs |
|------|-----------------|---------------|--------------|
| apply | 5 | 5 | `myapp:5` |
| pipeline deploys | 5 | 6 | `myapp:6` |
| rollback by hand | 5 | 6 | `myapp:5` |
| **any later apply** | 5 | 6 | **`myapp:6`** |

This is visible in the plan as a `task_definition` change on `aws_ecs_service`,
but it is easy to miss in an unattended apply.

To roll back and have it survive, do one of:

- **Roll forward (preferred).** Register a new revision carrying the old
  contents and point the service at it. `max(5, 7) = 7` is the rolled-back
  content, and nothing depends on deregistration semantics.
- **Deregister the bad revision.** `aws ecs deregister-task-definition
  --task-definition myapp:6` makes it INACTIVE, so the data source returns 5
  again and `max(5, 5) = 5` holds.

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

| Name | Source | Version |
|------|--------|---------|
| <a name="module_efs"></a> [efs](#module\_efs) | ../terraform-aws-efs | n/a |
| <a name="module_eventbridge-slack-notification"></a> [eventbridge-slack-notification](#module\_eventbridge-slack-notification) | ../terraform-aws-eventbridge-slack-notification | n/a |

## Resources

| Name | Type |
|------|------|
| [aws_appautoscaling_policy.ecs_policy_cpu](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appautoscaling_policy) | resource |
| [aws_appautoscaling_policy.ecs_policy_memory](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appautoscaling_policy) | resource |
| [aws_appautoscaling_target.ecs_target](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appautoscaling_target) | resource |
| [aws_autoscaling_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_group) | resource |
| [aws_cloudwatch_log_group.migration](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_log_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_ecs_service.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service) | resource |
| [aws_ecs_task_definition.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_task_definition) | resource |
| [aws_iam_instance_profile.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_instance_profile) | resource |
| [aws_iam_policy.ecs_task_role_execute_command_ssm_message](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_policy.lambda_ecs_policy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_policy.secrets](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_policy.ssm](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_role.task_execution_role](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.task_role](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.ecs_task_execution_basic_role_policy_attachment](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.ecs_task_execution_role_policy_attachment](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.ecs_task_execution_role_secrets_policy_attachment](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.ecs_task_execution_role_ssm_policy_attachment](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.ecs_task_role_additional_policies_attachment](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.ecs_task_role_execute_command_ssm_message_policy_attachment](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_launch_template.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/launch_template) | resource |
| [aws_lb_listener_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener_rule) | resource |
| [aws_lb_target_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_target_group) | resource |
| [aws_route53_record.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_ecs_task_definition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ecs_task_definition) | data source |
| [aws_iam_policy_document.assume_role_policy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.ecs_task_role_execute_command_ssm_message](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.ecs_tasks_assume_role](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.secrets](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.ssm](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.task_role_assume_role_policy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_ssm_parameter.ecs_optimized_ami](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ssm_parameter) | data source |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/vpc) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_additional_container_definitions"></a> [additional\_container\_definitions](#input\_additional\_container\_definitions) | Custom container definition | `list(any)` | `[]` | no |
| <a name="input_additional_iam_policy_arns"></a> [additional\_iam\_policy\_arns](#input\_additional\_iam\_policy\_arns) | Additional policies for ECS task role | `list(string)` | `[]` | no |
| <a name="input_additional_port_mappings"></a> [additional\_port\_mappings](#input\_additional\_port\_mappings) | Additional port mappings to service container. | <pre>list(object({<br/>    protocol      = string<br/>    containerPort = number<br/>    hostPort      = number<br/>    name          = optional(string, null)<br/>  }))</pre> | `[]` | no |
| <a name="input_alb_dns_name"></a> [alb\_dns\_name](#input\_alb\_dns\_name) | DNS name of the Application Load Balancer | `string` | n/a | yes |
| <a name="input_alb_security_groups"></a> [alb\_security\_groups](#input\_alb\_security\_groups) | List of security group IDs of the ALB | `list(string)` | n/a | yes |
| <a name="input_alb_zone_id"></a> [alb\_zone\_id](#input\_alb\_zone\_id) | Hosted zone id of the ALB | `string` | n/a | yes |
| <a name="input_allow_external_task_definition_revisions"></a> [allow\_external\_task\_definition\_revisions](#input\_allow\_external\_task\_definition\_revisions) | Set to true when a deploy pipeline registers task definition revisions outside Terraform (e.g. a CI job running `aws ecs register-task-definition` then `update-service`). The service then runs whichever revision of the family is newer - this module's or the newest ACTIVE revision in the family - so an apply no longer reverts the pipeline's deployment. Leave false when Terraform is the only thing that deploys this service. | `bool` | `false` | no |
| <a name="input_assign_public_ip"></a> [assign\_public\_ip](#input\_assign\_public\_ip) | Enable to assign the public ip to the tasks | `bool` | `false` | no |
| <a name="input_aws_lb_listener_arn"></a> [aws\_lb\_listener\_arn](#input\_aws\_lb\_listener\_arn) | ARN of the ALB | `string` | n/a | yes |
| <a name="input_aws_lb_listener_rule_priority"></a> [aws\_lb\_listener\_rule\_priority](#input\_aws\_lb\_listener\_rule\_priority) | AWS LB listener rule's priority | `number` | `100` | no |
| <a name="input_awslogs_stream_prefix"></a> [awslogs\_stream\_prefix](#input\_awslogs\_stream\_prefix) | AWS logs stream prefix. | `string` | `"ecs"` | no |
| <a name="input_capacity_provider_strategies"></a> [capacity\_provider\_strategies](#input\_capacity\_provider\_strategies) | Capacity provider strategy for the service (e.g. FARGATE\_SPOT). When non-empty, it replaces launch\_type on the service (the two are mutually exclusive). Leave empty to use launch\_type. | <pre>list(object({<br/>    capacity_provider = string<br/>    weight            = optional(number, 1)<br/>    base              = optional(number, 0)<br/>  }))</pre> | `[]` | no |
| <a name="input_cloudwatch_log_group_migration_name"></a> [cloudwatch\_log\_group\_migration\_name](#input\_cloudwatch\_log\_group\_migration\_name) | Overwrite existing aws\_cloudwatch\_log\_group migration name. | `string` | `null` | no |
| <a name="input_cloudwatch_log_group_name"></a> [cloudwatch\_log\_group\_name](#input\_cloudwatch\_log\_group\_name) | Overwrite existing aws\_cloudwatch\_log\_group name. | `string` | `null` | no |
| <a name="input_container_command"></a> [container\_command](#input\_container\_command) | Container command. | `list(string)` | `[]` | no |
| <a name="input_container_cpu"></a> [container\_cpu](#input\_container\_cpu) | The number of cpu units used by the task | `number` | `0` | no |
| <a name="input_container_depends_on"></a> [container\_depends\_on](#input\_container\_depends\_on) | n/a | <pre>list(object({<br/>    containerName = string<br/>    condition     = string<br/>  }))</pre> | `[]` | no |
| <a name="input_container_entryPoint"></a> [container\_entryPoint](#input\_container\_entryPoint) | Container entrypoint | `list(string)` | `[]` | no |
| <a name="input_container_environment"></a> [container\_environment](#input\_container\_environment) | The container environment variables | <pre>list(object({<br/>    name  = string<br/>    value = string<br/>  }))</pre> | `[]` | no |
| <a name="input_container_health_check"></a> [container\_health\_check](#input\_container\_health\_check) | Container health check of the primary container, in seconds where timed. command is the ECS form, e.g. ["CMD-SHELL", "wget -q -O /dev/null http://localhost:8080/health \|\| exit 1"]. null adds no health check. | <pre>object({<br/>    command      = list(string)<br/>    interval     = optional(number, 30)<br/>    timeout      = optional(number, 5)<br/>    retries      = optional(number, 3)<br/>    start_period = optional(number, 0)<br/>  })</pre> | `null` | no |
| <a name="input_container_image"></a> [container\_image](#input\_container\_image) | Docker image to be launched | `string` | n/a | yes |
| <a name="input_container_memory"></a> [container\_memory](#input\_container\_memory) | The amount (in MiB) of memory used by the task | `number` | `2048` | no |
| <a name="input_container_port"></a> [container\_port](#input\_container\_port) | Port of container to be exposed | `number` | n/a | yes |
| <a name="input_container_protocol"></a> [container\_protocol](#input\_container\_protocol) | Protocol of container to be exposed | `string` | `"HTTP"` | no |
| <a name="input_container_secrets"></a> [container\_secrets](#input\_container\_secrets) | The container secret environment variables | <pre>list(object({<br/>    name      = string<br/>    valueFrom = string<br/>  }))</pre> | `[]` | no |
| <a name="input_cpu_architecture"></a> [cpu\_architecture](#input\_cpu\_architecture) | CPU architecture for the Fargate task runtime platform. Valid values are `X86_64` and `ARM64` (Graviton). Defaults to `X86_64`. | `string` | `"X86_64"` | no |
| <a name="input_create_dns_record"></a> [create\_dns\_record](#input\_create\_dns\_record) | Whether to create the Route53 A-alias record for dns\_name pointing at alb\_dns\_name and alb\_zone\_id. null follows ALB routing: the record is created exactly when the module owns the target group and listener rule. Set true to also create it when external\_target\_group is used. | `bool` | `null` | no |
| <a name="input_create_iam_instance_profile"></a> [create\_iam\_instance\_profile](#input\_create\_iam\_instance\_profile) | Whether to create an IAM instance profile for the ECS service. | `bool` | `false` | no |
| <a name="input_dd_agent_image"></a> [dd\_agent\_image](#input\_dd\_agent\_image) | Datadog agent image. | `string` | `"public.ecr.aws/datadog/agent:latest"` | no |
| <a name="input_dd_api_key_arn"></a> [dd\_api\_key\_arn](#input\_dd\_api\_key\_arn) | n/a | `string` | `null` | no |
| <a name="input_dd_port"></a> [dd\_port](#input\_dd\_port) | Datadog agent port. | `number` | `8126` | no |
| <a name="input_dd_sidecar_environment"></a> [dd\_sidecar\_environment](#input\_dd\_sidecar\_environment) | Additional environment variables for the Datadog sidecar container | <pre>list(object({<br/>    name  = string<br/>    value = string<br/>  }))</pre> | `[]` | no |
| <a name="input_dd_site"></a> [dd\_site](#input\_dd\_site) | n/a | `string` | `null` | no |
| <a name="input_deployment_circuit_breaker_rollback"></a> [deployment\_circuit\_breaker\_rollback](#input\_deployment\_circuit\_breaker\_rollback) | Whether to enable automatic rollback when the circuit breaker triggers. Only takes effect if enable\_deployment\_circuit\_breaker is true. | `bool` | `false` | no |
| <a name="input_deployment_maximum_percent"></a> [deployment\_maximum\_percent](#input\_deployment\_maximum\_percent) | Upper limit (as a percentage of the service's `desired_count`) of the number of running tasks that can be running in a service during a deployment | `number` | `200` | no |
| <a name="input_deployment_minimum_healthy_percent"></a> [deployment\_minimum\_healthy\_percent](#input\_deployment\_minimum\_healthy\_percent) | Lower limit (as a percentage of the service's `desired_count`) of the number of running tasks that must remain running and healthy in a service during a deployment | `number` | `50` | no |
| <a name="input_dns_name"></a> [dns\_name](#input\_dns\_name) | DNS name for the ECS application | `string` | n/a | yes |
| <a name="input_ec2_configuration"></a> [ec2\_configuration](#input\_ec2\_configuration) | EC2 configuration. | <pre>object({<br/>    instance_type        = string<br/>    user_data            = string<br/>    privileged           = bool<br/>    shared_memory_size   = number<br/>    init_process_enabled = bool<br/>  })</pre> | <pre>{<br/>  "init_process_enabled": null,<br/>  "instance_type": "t3.medium",<br/>  "privileged": false,<br/>  "shared_memory_size": null,<br/>  "user_data": null<br/>}</pre> | no |
| <a name="input_ecs_cluster_id"></a> [ecs\_cluster\_id](#input\_ecs\_cluster\_id) | ID of the ECS cluster for this ECS application | `string` | n/a | yes |
| <a name="input_ecs_cluster_name"></a> [ecs\_cluster\_name](#input\_ecs\_cluster\_name) | Name of the ECS cluster for this ECS application | `string` | n/a | yes |
| <a name="input_ecs_execution_policy_arns"></a> [ecs\_execution\_policy\_arns](#input\_ecs\_execution\_policy\_arns) | Permission to make AWS API calls | `list(string)` | n/a | yes |
| <a name="input_enable_autoscaling"></a> [enable\_autoscaling](#input\_enable\_autoscaling) | Whether to enable autoscaling for the ECS service. | `bool` | `true` | no |
| <a name="input_enable_deployment_circuit_breaker"></a> [enable\_deployment\_circuit\_breaker](#input\_enable\_deployment\_circuit\_breaker) | Whether to enable the deployment circuit breaker logic for the service. If enabled, a service deployment will transition to a failed state and stop launching new tasks if it can't reach a steady state. | `bool` | `true` | no |
| <a name="input_enable_execute_command"></a> [enable\_execute\_command](#input\_enable\_execute\_command) | Whether to enable execute command for the ECS task. | `bool` | `false` | no |
| <a name="input_enabled_datadog_sidecar"></a> [enabled\_datadog\_sidecar](#input\_enabled\_datadog\_sidecar) | Whether to use Datadog sidecar for monitoring and logging. | `bool` | `false` | no |
| <a name="input_enabled_notification"></a> [enabled\_notification](#input\_enabled\_notification) | Whether to enable ECS service and task event notifications. | `bool` | `false` | no |
| <a name="input_enabled_port_mapping"></a> [enabled\_port\_mapping](#input\_enabled\_port\_mapping) | Whether to use TCP port mapping to service container. | `bool` | `true` | no |
| <a name="input_enabled_service_connect"></a> [enabled\_service\_connect](#input\_enabled\_service\_connect) | Whether to create service connect namespace for service internal discovery. | `bool` | `false` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | The environment name | `string` | `"dev"` | no |
| <a name="input_external_target_group"></a> [external\_target\_group](#input\_external\_target\_group) | An existing target group to attach the service to, as { arn = ... }. When set, the module creates no target group, listener rule or Route53 record. Requires use\_alb = true. | <pre>object({<br/>    arn = string<br/>  })</pre> | `null` | no |
| <a name="input_force_new_deployment"></a> [force\_new\_deployment](#input\_force\_new\_deployment) | Enable to force a new task deployment of the service | `bool` | `true` | no |
| <a name="input_health_check_enabled"></a> [health\_check\_enabled](#input\_health\_check\_enabled) | Specify whether enabling health check for this ECS service or not | `bool` | `true` | no |
| <a name="input_health_check_grace_period_seconds"></a> [health\_check\_grace\_period\_seconds](#input\_health\_check\_grace\_period\_seconds) | Seconds to ignore failing load balancer health checks on newly instantiated tasks to prevent premature shutdown, up to 2147483647. Only valid for services configured to use load balancers | `number` | `60` | no |
| <a name="input_health_check_path"></a> [health\_check\_path](#input\_health\_check\_path) | Default path for health check requests | `string` | `"/health"` | no |
| <a name="input_iam_role_permissions_boundary"></a> [iam\_role\_permissions\_boundary](#input\_iam\_role\_permissions\_boundary) | ARN of the IAM policy to set as the permissions boundary on every IAM role this module creates (task execution role, task role and, for the EC2 launch type, the instance profile role). Leave null for no boundary. | `string` | `null` | no |
| <a name="input_launch_type"></a> [launch\_type](#input\_launch\_type) | Launch type on which to run your service. The valid values are `EC2`, `FARGATE`, and `EXTERNAL`. Defaults to `FARGATE` | `string` | `"FARGATE"` | no |
| <a name="input_name"></a> [name](#input\_name) | The name ECS application | `string` | n/a | yes |
| <a name="input_notification_deployment_event_types"></a> [notification\_deployment\_event\_types](#input\_notification\_deployment\_event\_types) | List of ECS deployments event types | `list(string)` | <pre>[<br/>  "SERVICE_DEPLOYMENT_IN_PROGRESS",<br/>  "SERVICE_DEPLOYMENT_COMPLETED",<br/>  "SERVICE_DEPLOYMENT_FAILED"<br/>]</pre> | no |
| <a name="input_notification_service_event_types"></a> [notification\_service\_event\_types](#input\_notification\_service\_event\_types) | List of ECS service event types to trigger notifications. Empty by default as deployments are tracked separately. Can include: SERVICE\_TASK\_PLACEMENT\_FAILURE, SERVICE\_STEADY\_STATE | `list(string)` | <pre>[<br/>  "SERVICE_TASK_PLACEMENT_FAILURE",<br/>  "SERVICE_STEADY_STATE"<br/>]</pre> | no |
| <a name="input_notification_task_stop_codes"></a> [notification\_task\_stop\_codes](#input\_notification\_task\_stop\_codes) | List of ECS task stop codes to trigger notifications for STOPPED tasks. Filters for critical failures only. | `list(string)` | <pre>[<br/>  "TaskFailedToStart",<br/>  "EssentialContainerExited",<br/>  "ContainerFailedToStart"<br/>]</pre> | no |
| <a name="input_overwrite_task_execution_role_name"></a> [overwrite\_task\_execution\_role\_name](#input\_overwrite\_task\_execution\_role\_name) | Overwrite ECS task execution role name. | `string` | `null` | no |
| <a name="input_overwrite_task_role_name"></a> [overwrite\_task\_role\_name](#input\_overwrite\_task\_role\_name) | Overwrite ECS task role name. | `string` | `null` | no |
| <a name="input_persistent_volume"></a> [persistent\_volume](#input\_persistent\_volume) | Directory path for the EFS volume | <pre>object({<br/>    path = string,<br/>    gid  = optional(number, 1000)<br/>    uid  = optional(number, 1000)<br/>  })</pre> | `null` | no |
| <a name="input_port_mapping_name"></a> [port\_mapping\_name](#input\_port\_mapping\_name) | Container port mapping name for service connect. | `string` | `"main"` | no |
| <a name="input_region"></a> [region](#input\_region) | The AWS region in which resources are created | `string` | n/a | yes |
| <a name="input_route53_zone_id"></a> [route53\_zone\_id](#input\_route53\_zone\_id) | R53 zone ID | `string` | n/a | yes |
| <a name="input_scheduling_strategy"></a> [scheduling\_strategy](#input\_scheduling\_strategy) | Scheduling strategy to use for the service. The valid values are `REPLICA` and `DAEMON`. Defaults to `REPLICA` | `string` | `"REPLICA"` | no |
| <a name="input_security_group_ids"></a> [security\_group\_ids](#input\_security\_group\_ids) | List of security groups to associate with the task or service | `list(string)` | `[]` | no |
| <a name="input_service_connect_configuration"></a> [service\_connect\_configuration](#input\_service\_connect\_configuration) | Service connect configuration within namespace. | <pre>object({<br/>    namespace = string<br/>    service = optional(object({<br/>      discovery_name = string<br/>      port_name      = string<br/>      client_alias = object({<br/>        dns_name = string<br/>        port     = number<br/>      })<br/>    }), null)<br/>  })</pre> | <pre>{<br/>  "namespace": null,<br/>  "service": null<br/>}</pre> | no |
| <a name="input_service_desired_count"></a> [service\_desired\_count](#input\_service\_desired\_count) | Number of services running in parallel | `number` | `2` | no |
| <a name="input_service_discovery_service_arn"></a> [service\_discovery\_service\_arn](#input\_service\_discovery\_service\_arn) | Service discovery service arn. | `string` | `null` | no |
| <a name="input_service_max_capacity"></a> [service\_max\_capacity](#input\_service\_max\_capacity) | Maximum of services running in parallel | `number` | `2` | no |
| <a name="input_slack_webhook_url"></a> [slack\_webhook\_url](#input\_slack\_webhook\_url) | Slack webhook URL for sending notifications. | `string` | `null` | no |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | List of subnets to associate with the task or service | `list(string)` | `[]` | no |
| <a name="input_target_group_configuration"></a> [target\_group\_configuration](#input\_target\_group\_configuration) | Target group configuration. | <pre>object({<br/>    health_check_enabled             = optional(bool, true)<br/>    health_check_path                = optional(string, "/health")<br/>    health_check_protocol            = optional(string, "HTTP")<br/>    health_check_port                = optional(number, 8080)<br/>    health_check_interval            = optional(number, 120)<br/>    health_check_timeout             = optional(number, 60)<br/>    health_check_healthy_threshold   = optional(number, 2)<br/>    health_check_unhealthy_threshold = optional(number, 7)<br/>    health_check_matcher             = optional(string, "200")<br/>  })</pre> | <pre>{<br/>  "health_check_enabled": true,<br/>  "health_check_healthy_threshold": 2,<br/>  "health_check_interval": 120,<br/>  "health_check_matcher": "200",<br/>  "health_check_path": "/health",<br/>  "health_check_port": 8080,<br/>  "health_check_protocol": "HTTP",<br/>  "health_check_timeout": 60,<br/>  "health_check_unhealthy_threshold": 7<br/>}</pre> | no |
| <a name="input_task_cpu"></a> [task\_cpu](#input\_task\_cpu) | Task cpu. | `number` | n/a | yes |
| <a name="input_task_execution_secret_arns"></a> [task\_execution\_secret\_arns](#input\_task\_execution\_secret\_arns) | Secrets Manager secret ARNs the task execution role may read (secretsmanager:GetSecretValue) to inject container\_secrets. Use the secret ARN including its random suffix, or a name-prefix wildcard such as arn:aws:secretsmanager:<region>:<account>:secret:<name>-*; do not include the :json-key:: part of a valueFrom. The default ["*"] keeps the previous account-wide grant. [] creates no Secrets Manager policy. | `list(string)` | <pre>[<br/>  "*"<br/>]</pre> | no |
| <a name="input_task_execution_ssm_parameter_arns"></a> [task\_execution\_ssm\_parameter\_arns](#input\_task\_execution\_ssm\_parameter\_arns) | SSM parameter ARNs the task execution role may read (ssm:GetParameter and ssm:GetParameters) to inject container\_secrets. Use SSM parameter ARNs such as arn:aws:ssm:<region>:<account>:parameter/<name>. The default ["*"] keeps the previous account-wide grant. [] creates no SSM policy. | `list(string)` | <pre>[<br/>  "*"<br/>]</pre> | no |
| <a name="input_task_memory"></a> [task\_memory](#input\_task\_memory) | Task memory. | `number` | n/a | yes |
| <a name="input_task_policy_secrets_description"></a> [task\_policy\_secrets\_description](#input\_task\_policy\_secrets\_description) | The description of IAM policy for task secrets. | `string` | `"Policy that allows access to the ssm we created"` | no |
| <a name="input_task_policy_ssm_description"></a> [task\_policy\_ssm\_description](#input\_task\_policy\_ssm\_description) | The description of IAM policy for task ssm. | `string` | `"Policy that allows access to the ssm we created"` | no |
| <a name="input_use_alb"></a> [use\_alb](#input\_use\_alb) | Whether to use alb for this ecs task. | `bool` | `true` | no |
| <a name="input_user"></a> [user](#input\_user) | User to run the container | `string` | `null` | no |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | VPC ID | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_additional_container_definitions"></a> [additional\_container\_definitions](#output\_additional\_container\_definitions) | The additional container definitions of ECS application |
| <a name="output_alb_target_group_arn"></a> [alb\_target\_group\_arn](#output\_alb\_target\_group\_arn) | The ALB ARN of ECS application |
| <a name="output_application_domain_name"></a> [application\_domain\_name](#output\_application\_domain\_name) | The domain name of ECS application |
| <a name="output_container_definitions"></a> [container\_definitions](#output\_container\_definitions) | The container definitions of ECS application |
| <a name="output_ecs_service_name"></a> [ecs\_service\_name](#output\_ecs\_service\_name) | The ECS service name |
| <a name="output_task_role_arn"></a> [task\_role\_arn](#output\_task\_role\_arn) | The task role arn |
<!-- END_TF_DOCS -->
