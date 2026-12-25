mock_provider "grafana" {}

run "logs_opt_in" {
  command = plan

  variables {
    enabled_presets = ["pods", "runtime", "elasticache", "rds", "uptime", "red", "logs"]
  }

  assert {
    condition = length(grafana_dashboard.this) == 14 && alltrue([
      for env in keys(var.environments) :
      jsondecode(grafana_dashboard.this["${env}/logs"].config_json).uid == "example-${env}-logs" &&
      jsondecode(grafana_dashboard.this["${env}/logs"].config_json).title == "example ${env} - Logs" &&
      !strcontains(grafana_dashboard.this["${env}/logs"].config_json, "-placeholder")
    ])
    error_message = "Opting in must create one fully rendered Logs dashboard per environment."
  }

  assert {
    condition = alltrue(flatten([
      for env, cfg in var.environments : [
        for variable in jsondecode(grafana_dashboard.this["${env}/logs"].config_json).templating.list :
        variable.type != "query" && (variable.name != "namespace" ? true :
          variable.type == "constant" && variable.hide == 2 && variable.query == cfg.namespace &&
        variable.current.value == cfg.namespace && variable.options[0].value == cfg.namespace)
      ]
    ]))
    error_message = "Namespaces must remain hidden environment constants without discovery queries."
  }

  assert {
    condition = alltrue(flatten([
      for env in keys(var.environments) : [
        for panel in jsondecode(grafana_dashboard.this["${env}/logs"].config_json).panels : [
          for target in try(panel.targets, []) :
          target.datasource.type == "loki" && strcontains(target.expr, "{service_name=~\".+\"} | k8s_namespace_name=\"$namespace\"")
        ]
      ]
    ])) && strcontains(jsondecode(grafana_dashboard.this["dev/logs"].config_json).panels[4].targets[0].expr, "|= `$${search:raw}`")
    error_message = "Every Loki query must filter namespace metadata and search must use a quoted literal line filter."
  }

  assert {
    condition = alltrue([
      for env in keys(var.environments) :
      length(distinct([for panel in jsondecode(grafana_dashboard.this["${env}/logs"].config_json).panels : panel.id])) == 6 &&
      jsondecode(grafana_dashboard.this["${env}/logs"].config_json).time.from == "now-6h"
      ]) && alltrue([
      for key, dashboard in local.dashboards :
      jsonencode(local.http_metric_panels[key]) == jsonencode(local.templates[dashboard.name].panels)
      if dashboard.name != "logs" && dashboard.name != "red"
    ])
    error_message = "Logs panel IDs must be unique, the range six hours, and existing non-RED panels unchanged."
  }
}

run "metric_override_default_queries" {
  command = plan

  assert {
    condition = alltrue(flatten([
      for env in keys(var.environments) : [
        for i, panel in jsondecode(file("${path.module}/dashboards/red.json")).panels :
        jsonencode(jsondecode(grafana_dashboard.this["${env}/red"].config_json).panels[i].targets) == jsonencode(panel.targets)
      ]
    ]))
    error_message = "Without an override every RED target must remain byte-identical to the template."
  }

  assert {
    condition = alltrue(flatten([
      for env in keys(var.environments) : [
        for i in [3, 4] :
        strcontains(jsondecode(grafana_dashboard.this["${env}/red"].config_json).panels[i].targets[0].expr, "http_server_requests_milliseconds") &&
        strcontains(jsondecode(grafana_dashboard.this["${env}/red"].config_json).panels[i].targets[0].expr, "or on()") &&
        strcontains(jsondecode(grafana_dashboard.this["${env}/red"].config_json).panels[i].targets[0].expr, "http_server_request_duration_seconds") &&
        jsondecode(grafana_dashboard.this["${env}/red"].config_json).panels[i].targets[0].legendFormat == "{{uri}}{{http_request_method}} {{http_route}}"
      ]
    ]))
    error_message = "Default URI queries must fall back from Micrometer to OpenTelemetry with method and route legends."
  }

  assert {
    condition = alltrue([
      for env in keys(var.environments) :
      strcontains(jsondecode(grafana_dashboard.this["${env}/red"].config_json).panels[4].targets[0].expr, ">= 0) or on()")
    ])
    error_message = "NaN from +Inf-only histograms must not block the fallback."
  }
}

run "metric_override_explicit_milliseconds" {
  command = plan

  variables {
    environments = {
      dev = {
        namespace                  = "example-dev"
        service_name               = "backend"
        pod_regex                  = "backend-.*"
        http_request_metric_prefix = "http_server_requests_milliseconds"
      }
    }
  }

  assert {
    condition = alltrue([
      for i, panel in jsondecode(file("${path.module}/dashboards/red.json")).panels :
      jsonencode(jsondecode(grafana_dashboard.this["dev/red"].config_json).panels[i].targets) == jsonencode(panel.targets)
    ])
    error_message = "Explicit milliseconds must retain the default fallback queries."
  }
}

run "metric_override_seconds" {
  command = plan

  variables {
    environments = {
      dev = {
        namespace                  = "example-dev"
        service_name               = "backend"
        pod_regex                  = "backend-.*"
        http_request_metric_prefix = "http_server_request_duration_seconds"
      }
      prod = {
        namespace    = "example-prod"
        service_name = "backend"
        pod_regex    = "backend-.*"
      }
    }
  }

  assert {
    condition = alltrue([
      for i, panel in jsondecode(file("${path.module}/dashboards/red.json")).panels :
      jsonencode(jsondecode(grafana_dashboard.this["prod/red"].config_json).panels[i].targets) == jsonencode(panel.targets)
      ]) && alltrue([
      for i in [0, 1, 2] :
      jsonencode(jsondecode(grafana_dashboard.this["dev/red"].config_json).panels[i].targets) == jsonencode(jsondecode(file("${path.module}/dashboards/red.json")).panels[i].targets)
    ])
    error_message = "Overrides must leave other environments and aggregate RED targets unchanged."
  }

  assert {
    condition = alltrue([
      for key, dashboard in local.dashboards :
      jsonencode(local.http_metric_panels[key]) == jsonencode(local.threshold_panels[key])
      if dashboard.name != "red"
    ])
    error_message = "Metric overrides must leave non-RED panels unchanged, including targets without legendFormat."
  }

  assert {
    condition = alltrue([
      for i in [3, 4] :
      jsondecode(grafana_dashboard.this["dev/red"].config_json).panels[i].targets[0].expr == (
        i == 4 ? "(topk(10, histogram_quantile(0.95, sum by (le, uri) (rate(http_server_request_duration_seconds_bucket{namespace=\"$namespace\",service_name=\"$service_name\"}[$__rate_interval]))))) * 1000" : "topk(10, sum by (uri) (rate(http_server_request_duration_seconds_count{namespace=\"$namespace\",service_name=\"$service_name\"}[$__rate_interval])))"
      ) && jsondecode(grafana_dashboard.this["dev/red"].config_json).panels[i].targets[0].legendFormat == "{{uri}}"
    ]) && jsondecode(grafana_dashboard.this["dev/red"].config_json).panels[4].fieldConfig.defaults.unit == "ms"
    error_message = "URI queries must retain labels and native le boundaries, converting only the seconds quantile to milliseconds."
  }
}

variables {
  project = "example"
  environments = {
    dev = {
      namespace    = "service-example-dev"
      service_name = "backend"
      pod_regex    = "example-api-[a-z0-9]+-[a-z0-9]+"
    }
    prod = {
      namespace       = "service-example-prod"
      service_name    = "api"
      pod_regex       = "example-worker-.*"
      container       = "app"
      aws_tag_project = "shared-example"
    }
  }
}

run "defaults" {
  command = plan

  assert {
    condition = alltrue([
      for key, dashboard in grafana_dashboard.this :
      jsondecode(dashboard.config_json).uid == "example-${replace(key, "/", "-")}"
    ]) && length(grafana_dashboard.this) == 12
    error_message = "Every enabled preset must have an explicit project-env-preset uid."
  }

  assert {
    condition = alltrue([
      for env, folder in grafana_folder.env :
      folder.parent_folder_uid == "" && folder.uid == "example-${env}" && folder.prevent_destroy_if_not_empty
    ]) && toset(keys(grafana_folder.env)) == toset(["dev", "prod"])
    error_message = "Environment folders must keep their keys and uids at the organization root, protected from deleting contents."
  }

  assert {
    condition = output.env_folder_uids == { dev = "example-dev", prod = "example-prod" } && toset(keys(grafana_dashboard.this)) == toset([
      for pair in setproduct(["dev", "prod"], ["pods", "runtime", "elasticache", "rds", "uptime", "red"]) : "${pair[0]}/${pair[1]}"
    ])
    error_message = "Flattening must preserve environment outputs and every dashboard resource key."
  }

  assert {
    condition = alltrue([
      for key, dashboard in grafana_dashboard.this :
      dashboard.folder == "example-${split("/", key)[0]}" && dashboard.overwrite &&
      !contains(keys(jsondecode(dashboard.config_json)), "id") &&
      !contains(keys(jsondecode(dashboard.config_json)), "version") &&
      alltrue([
        for panel in jsondecode(dashboard.config_json).panels :
        try(panel.datasource.uid == "$${DS_PROMETHEUS}", true)
      ])
    ])
    error_message = "Rendering must keep literal datasource references, remove server metadata and use the env folder."
  }

  assert {
    condition = alltrue(flatten([
      for env, cfg in var.environments : [
        for preset in var.enabled_presets : [
          for constant in jsondecode(grafana_dashboard.this["${env}/${preset}"].config_json).templating.list :
          constant.query == {
            namespace       = cfg.namespace
            service_name    = cfg.service_name
            pod_regex       = cfg.pod_regex
            container       = cfg.container
            aws_tag_project = coalesce(try(cfg.aws_tag_project, null), var.project)
          }[constant.name] &&
          constant.current.text == constant.query &&
          constant.current.value == constant.query &&
          constant.options[0].text == constant.query &&
          constant.options[0].value == constant.query &&
          constant.options[0].selected && constant.hide == 2
          if constant.type == "constant"
        ]
      ]
    ]))
    error_message = "All hidden constants must be replaced, including project fallback and per-env AWS tag overrides."
  }

  assert {
    condition = alltrue(flatten([
      for dashboard in values(grafana_dashboard.this) : [
        for panel in jsondecode(dashboard.config_json).panels : [
          for target in try(panel.targets, []) :
          !strcontains(target.expr, "container=\"spartan\"")
        ]
      ]
      ])) && alltrue(flatten([
      for env in keys(var.environments) : [
        for panel in jsondecode(grafana_dashboard.this["${env}/pods"].config_json).panels : [
          for target in try(panel.targets, []) :
          strcontains(target.expr, "container=\"$container\"")
          if strcontains(target.expr, "container=")
        ]
      ]
      ])) && alltrue([
      for env in keys(var.environments) :
      anytrue(flatten([
        for panel in jsondecode(grafana_dashboard.this["${env}/pods"].config_json).panels : [
          for target in try(panel.targets, []) :
          strcontains(target.expr, "container=\"$container\"")
        ]
      ]))
    ])
    error_message = "Rendered queries must not hardcode the workload container; pods container filters must use the container constant."
  }

  assert {
    condition = alltrue(flatten([
      for env in keys(var.environments) : [
        for preset in ["pods", "runtime"] : [
          for panel in jsondecode(grafana_dashboard.this["${env}/${preset}"].config_json).panels : [
            for target in try(panel.targets, []) :
            strcontains(target.expr, "pod=~\"$pod_regex\"") || strcontains(target.expr, "k8s_pod_name=~\"$pod_regex\"") ||
            strcontains(target.expr, "durable_queue_depth")
          ]
        ]
      ]
    ]))
    error_message = "Pod metrics must use the deployment regex, including waiting containers."
  }

  assert {
    condition = alltrue(flatten([
      for env in keys(var.environments) : [
        anytrue([
          for v in jsondecode(grafana_dashboard.this["${env}/pods"].config_json).templating.list :
          v.type == "query" && v.hide == 0 && v.multi && v.includeAll && v.allValue == ".+"
          if v.name == "deployment"
        ]),
        [
          for panel in jsondecode(grafana_dashboard.this["${env}/pods"].config_json).panels : [
            for target in try(panel.targets, []) :
            strcontains(target.expr, "pod=~\"($${deployment:regex})(-[a-z0-9]+-[a-z0-9]+)?\"")
          ]
        ],
      ]
    ]))
    error_message = "Pods dashboards must expose a Deployment filter and apply it to every pod query."
  }

  assert {
    condition = alltrue(flatten([
      for env in keys(var.environments) : [
        for preset in ["elasticache", "rds"] : [
          for panel in jsondecode(grafana_dashboard.this["${env}/${preset}"].config_json).panels : [
            for target in try(panel.targets, []) :
            strcontains(target.expr, "namespace=\"$namespace\"") &&
            strcontains(target.expr, "name!=\"global\"") &&
            strcontains(target.expr, "tag_Project=\"$aws_tag_project\"")
          ]
        ]
      ]
    ]))
    error_message = "Every AWS metric must be scoped by namespace and project while excluding global metrics."
  }

  assert {
    condition = alltrue([
      for panel in jsondecode(grafana_dashboard.this["dev/red"].config_json).panels :
      panel.fieldConfig.defaults.thresholds.steps[1].value == (panel.id == 2 ? 0.05 : 1) &&
      panel.fieldConfig.defaults.thresholds.steps[1].color == "red" &&
      panel.fieldConfig.defaults.custom.thresholdsStyle.mode == "line"
      if contains([2, 3], panel.id)
    ])
    error_message = "Default RED thresholds must be visible at 5 percent and one second."
  }

  assert {
    condition     = jsondecode(grafana_dashboard.this["dev/pods"].config_json).title == "example dev - Backend pods"
    error_message = "Default titles must include the project and environment."
  }
}

run "org_id_defaults_to_null" {
  command = plan

  assert {
    condition = alltrue([
      for folder in values(grafana_folder.env) : folder.org_id == null
      ]) && alltrue([
      for dashboard in values(grafana_dashboard.this) : dashboard.org_id == null
    ])
    error_message = "An unset org_id must leave every folder and dashboard in the provider's organization."
  }
}

run "org_id_set" {
  command = plan

  variables {
    org_id = 3
  }

  assert {
    condition = alltrue([
      for folder in values(grafana_folder.env) : folder.org_id == "3"
      ]) && alltrue([
      for dashboard in values(grafana_dashboard.this) : dashboard.org_id == "3"
    ])
    error_message = "An explicit org_id must place every folder and dashboard in that organization."
  }
}

run "adoption_overrides_and_extra" {
  command = plan

  variables {
    folder_uids = {
      envs = { dev = "existing-dev", prod = "existing-prod" }
    }
    red_thresholds = { p95_seconds = 2.5, error_ratio = 0.02 }
    dashboard_overrides = {
      pods    = { enabled = false }
      runtime = { title = "Custom runtime" }
    }
    extra_dashboards = {
      custom = jsonencode({
        id      = 123
        version = 9
        title   = "Custom dashboard"
        panels  = []
      })
    }
  }

  assert {
    condition = alltrue([
      for env, folder in grafana_folder.env :
      folder.uid == "existing-${env}" && folder.parent_folder_uid == ""
    ]) && grafana_dashboard.this["dev/runtime"].folder == "existing-dev" && output.env_folder_uids == { dev = "existing-dev", prod = "existing-prod" }
    error_message = "Explicit folder uids must be used for adoption and dashboard placement."
  }

  assert {
    condition = (!contains(keys(grafana_dashboard.this), "dev/pods") &&
      !contains(keys(grafana_dashboard.this), "prod/pods") &&
    jsondecode(grafana_dashboard.this["dev/runtime"].config_json).title == "Custom runtime")
    error_message = "Overrides must drop disabled dashboards and replace titles independently."
  }

  assert {
    condition = (jsondecode(grafana_dashboard.this["dev/custom"].config_json).uid == "example-dev-custom" &&
      jsondecode(grafana_dashboard.this["prod/custom"].config_json).title == "example prod - Custom dashboard" &&
      !contains(keys(jsondecode(grafana_dashboard.this["dev/custom"].config_json)), "id") &&
    !contains(keys(jsondecode(grafana_dashboard.this["dev/custom"].config_json)), "version"))
    error_message = "Extra dashboards must render in each environment without server metadata."
  }

  assert {
    condition = alltrue([
      for panel in jsondecode(grafana_dashboard.this["dev/red"].config_json).panels :
      panel.fieldConfig.defaults.thresholds.steps[1].value == (panel.id == 2 ? 0.02 : 2.5)
      if contains([2, 3], panel.id)
    ])
    error_message = "Caller RED thresholds must replace both default values."
  }
}

run "extra_dashboard_panel_without_id" {
  command = plan

  variables {
    extra_dashboards = {
      custom = jsonencode({
        title  = "Custom dashboard"
        panels = [{ targets = [{ expr = "up" }] }]
      })
    }
  }

  assert {
    condition = alltrue([
      for env in keys(var.environments) :
      jsondecode(grafana_dashboard.this["${env}/custom"].config_json).panels[0].targets[0].expr == "up"
    ])
    error_message = "Extra dashboard targets must remain unchanged when their panel has no id."
  }
}

run "uid_too_long" {
  command = plan
  variables {
    project = "abcdefghijklmnopqrstuvwxyzabcdef"
  }
  expect_failures = [var.project]
}

run "unknown_preset" {
  command = plan
  variables {
    enabled_presets = ["unknown"]
  }
  expect_failures = [var.enabled_presets]
}

run "min_interval_null_adds_no_keys" {
  command = plan

  variables {
    extra_dashboards = {
      custom = jsonencode({
        title = "Custom dashboard"
        panels = [
          { id = 1, type = "timeseries", targets = [{ expr = "up" }] },
          { id = 2, type = "row", panels = [{ id = 3, type = "timeseries", targets = [{ expr = "up" }] }] },
        ]
      })
    }
  }

  assert {
    condition = alltrue(flatten([
      for dashboard in values(grafana_dashboard.this) : [
        for panel in jsondecode(dashboard.config_json).panels : [
          !contains(keys(panel), "interval"),
          alltrue([for target in try(panel.targets, []) : !contains(keys(target), "interval")]),
          alltrue([for child in try(panel.panels, []) : !contains(keys(child), "interval")]),
        ]
      ]
    ]))
    error_message = "A null min_interval must not add interval keys to any panel or target."
  }
}

run "min_interval_set" {
  command = plan

  variables {
    min_interval = "1m"
    extra_dashboards = {
      custom = jsonencode({
        title = "Custom dashboard"
        panels = [
          { id = 1, type = "timeseries", targets = [{ expr = "up" }] },
          { id = 2, type = "row", panels = [{ id = 3, type = "timeseries", targets = [{ expr = "up" }] }] },
        ]
      })
    }
  }

  assert {
    condition = alltrue(flatten([
      for panel in jsondecode(grafana_dashboard.this["dev/pods"].config_json).panels : [
        panel.interval == "1m",
        alltrue([for target in panel.targets : target.interval == "1m"]),
      ]
      if length(try(panel.targets, [])) > 0
    ])) && anytrue([for panel in jsondecode(grafana_dashboard.this["dev/pods"].config_json).panels : length(try(panel.targets, [])) > 0])
    error_message = "A preset's panels with targets must carry the interval on the panel and each target."
  }

  assert {
    condition = alltrue(flatten([
      for panel in jsondecode(grafana_dashboard.this["dev/pods"].config_json).panels : [
        !contains(keys(panel), "interval")
      ]
      if length(try(panel.targets, [])) == 0
    ]))
    error_message = "Panels without targets must not get an interval."
  }

  assert {
    condition = (
      jsondecode(grafana_dashboard.this["prod/custom"].config_json).panels[0].interval == "1m" &&
      jsondecode(grafana_dashboard.this["prod/custom"].config_json).panels[0].targets[0].interval == "1m" &&
      !contains(keys(jsondecode(grafana_dashboard.this["prod/custom"].config_json).panels[1]), "interval") &&
      jsondecode(grafana_dashboard.this["prod/custom"].config_json).panels[1].panels[0].interval == "1m" &&
      jsondecode(grafana_dashboard.this["prod/custom"].config_json).panels[1].panels[0].targets[0].interval == "1m"
    )
    error_message = "Extra dashboards must be stamped, including panels nested in rows."
  }
}

run "min_interval_invalid" {
  command = plan
  variables {
    min_interval = "one minute"
  }
  expect_failures = [var.min_interval]
}
