terraform {
  required_version = ">= 1.10"

  required_providers {
    grafana = {
      source  = "grafana/grafana"
      version = "~> 4.55"
    }
  }
}

# Configure GRAFANA_URL and GRAFANA_AUTH in the environment.
provider "grafana" {}

module "tenant_dashboards" {
  source = "../../"

  project = "example"
  # Folders live at the organization root; only environment UIDs can be overridden.
  folder_uids = { envs = { dev = "example-dev", prod = "example-prod" } }
  environments = {
    dev = {
      namespace    = "example-dev"
      service_name = "example-api"
      pod_regex    = "example-api-.*"
      # Switch only this environment's URI panels to the seconds-based family.
      http_request_metric_prefix = "http_server_request_duration_seconds"
    }
    prod = {
      namespace    = "example-prod"
      service_name = "example-api"
      pod_regex    = "example-api-.*"
    }
  }

  # Explicitly use all default presets and RED threshold values.
  # Logs requires explicit opt-in.
  enabled_presets = ["pods", "runtime", "elasticache", "rds", "uptime", "red", "logs"]
  red_thresholds = {
    p95_seconds = 1
    error_ratio = 0.05
  }
}
