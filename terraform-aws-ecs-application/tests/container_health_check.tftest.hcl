mock_provider "aws" {
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111122223333:role/health-check-test"
    }
  }

  mock_resource "aws_iam_policy" {
    defaults = {
      arn = "arn:aws:iam::111122223333:policy/health-check-test"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

mock_provider "archive" {}

variables {
  name                      = "servicetest"
  region                    = "us-west-2"
  ecs_cluster_id            = "arn:aws:ecs:us-west-2:111122223333:cluster/default"
  ecs_cluster_name          = "default"
  vpc_id                    = "vpc-12345678"
  task_memory               = 2048
  task_cpu                  = 1024
  container_port            = 8080
  container_image           = "example.invalid/test:latest"
  ecs_execution_policy_arns = []
  use_alb                   = false
  alb_dns_name              = ""
  alb_security_groups       = []
  aws_lb_listener_arn       = ""
  alb_zone_id               = ""
  dns_name                  = ""
  route53_zone_id           = ""
}

run "unset_renders_no_health_check_key" {
  command = plan

  assert {
    condition     = !contains(keys(jsondecode(aws_ecs_task_definition.this.container_definitions)[0]), "healthCheck")
    error_message = "Without container_health_check the definition must carry no healthCheck key, not even a null one."
  }
}

run "set_renders_the_ecs_health_check" {
  command = plan

  variables {
    container_health_check = {
      command      = ["CMD-SHELL", "wget -q -O /dev/null http://localhost:8080/health || exit 1"]
      interval     = 15
      timeout      = 10
      retries      = 4
      start_period = 120
    }
  }

  assert {
    condition = jsonencode(try(jsondecode(aws_ecs_task_definition.this.container_definitions)[0].healthCheck, null)) == jsonencode({
      command     = ["CMD-SHELL", "wget -q -O /dev/null http://localhost:8080/health || exit 1"]
      interval    = 15
      retries     = 4
      startPeriod = 120
      timeout     = 10
    })
    error_message = "The primary container must carry exactly the configured ECS healthCheck."
  }
}

run "omitted_timings_take_the_ecs_defaults" {
  command = plan

  variables {
    container_health_check = {
      command = ["CMD", "true"]
    }
  }

  assert {
    condition = jsonencode(try(jsondecode(aws_ecs_task_definition.this.container_definitions)[0].healthCheck, null)) == jsonencode({
      command     = ["CMD", "true"]
      interval    = 30
      retries     = 3
      startPeriod = 0
      timeout     = 5
    })
    error_message = "Omitted timings must take the ECS defaults."
  }
}

run "command_without_the_cmd_prefix_is_rejected" {
  command = plan

  variables {
    container_health_check = { command = ["wget", "http://localhost:8080/health"] }
  }

  expect_failures = [var.container_health_check]
}

run "empty_command_is_rejected" {
  command = plan

  variables {
    container_health_check = { command = [] }
  }

  expect_failures = [var.container_health_check]
}

run "interval_out_of_range_is_rejected" {
  command = plan

  variables {
    container_health_check = { command = ["CMD", "true"], interval = 4 }
  }

  expect_failures = [var.container_health_check]
}

run "timeout_out_of_range_is_rejected" {
  command = plan

  variables {
    container_health_check = { command = ["CMD", "true"], timeout = 61 }
  }

  expect_failures = [var.container_health_check]
}

run "retries_out_of_range_is_rejected" {
  command = plan

  variables {
    container_health_check = { command = ["CMD", "true"], retries = 11 }
  }

  expect_failures = [var.container_health_check]
}

run "start_period_out_of_range_is_rejected" {
  command = plan

  variables {
    container_health_check = { command = ["CMD", "true"], start_period = 301 }
  }

  expect_failures = [var.container_health_check]
}
