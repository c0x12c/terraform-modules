# Grafana project dashboards module

Terraform module which creates Grafana folders and preset dashboards for a project.

The module creates an organization-root folder for each environment and one
dashboard per environment and enabled preset. The presets are
`pods`, `runtime`, `elasticache`, `rds`, `uptime`, and `red`. With dev and prod and
all default presets enabled, this creates two folders and twelve dashboards.

The `logs` preset is opt-in and uses Loki. Add `"logs"` to `enabled_presets`
alongside the defaults to create fourteen dashboards across dev and prod.

Dashboard UIDs follow `<project>-<env>-<preset>`. Extra dashboards use their map
key in place of the preset. Each UID must be at most 40 characters; input
validation rejects longer values. Keep project and extra dashboard names short.
Environment folder UIDs default to `<project>-<env>`; their titles remain `dev`
and `prod`. This release supports one project per Grafana organization because
environment folders sit at the organization root. Distinct UIDs do not make
repeated root-folder titles safe.

## Usage

### Create Grafana project dashboards

Configure `GRAFANA_URL` and `GRAFANA_AUTH` for the Grafana provider. Use the local
module source below from an example directory; see [the complete example](examples/complete).

```hcl
provider "grafana" {}

module "tenant_dashboards" {
  source = "../../"

  project = "example"
  environments = {
    dev = {
      namespace    = "example-dev"
      service_name = "example-api"
      pod_regex    = "example-api-.*"
    }
    prod = {
      namespace    = "example-prod"
      service_name = "example-api"
      pod_regex    = "example-api-.*"
    }
  }

  red_thresholds = {
    p95_seconds = 1
    error_ratio = 0.05
  }
}
```

### Adopt existing folders

Set `folder_uids` to preserve existing folder UIDs, then import those folders
before applying. Supplying UIDs alone does not import remote resources into state.
The environment folders will be moved to the organization root in place.
Review their effective permissions before moving any nested folders.

```hcl
  folder_uids = {
    envs = {
      dev  = "existing-dev"
      prod = "existing-prod"
    }
  }
```

For the module name above, import each existing folder:

```bash
terraform import 'module.tenant_dashboards.grafana_folder.env["dev"]' existing-dev
terraform import 'module.tenant_dashboards.grafana_folder.env["prod"]' existing-prod
```

### Upgrade from nested folders (breaking change)

This release supports one project per Grafana organization because environment
folders sit at the organization root. Before migrating, check that the
organization has no other root folders titled like an environment, such as `dev`
or `prod`. Resolve any title conflicts before proceeding; distinct folder UIDs
do not make repeated root-folder titles safe.

`folder_uids.parent` is removed. Remove it from callers; Terraform object
conversion can silently discard that obsolete attribute. The
`parent_folder_uid` output is removed, so update all consumers before planning.
`env_folder_uids` and `dashboard_uids` keep their shapes and values.
Keep `project`, environment keys and `folder_uids.envs` unchanged. No state move,
re-import or dashboard replacement is needed. Environment folder resource
addresses and dashboard `<env>/<preset>` keys are unchanged.

This module has no permission resources or permission inputs. Parent permissions
set through another module, Terraform resource or the Grafana UI are external
dependencies. Before moving folders, use that existing permission owner to copy
each inherited grant onto each affected environment folder. Preserve the same
users, teams, roles and permission levels, including existing direct grants.
Do not replace restricted grants with organization-wide Viewer or Editor access.
Check effective access, including default root-folder grants, with representative
allowed and denied users. Stop if equivalent access cannot be preserved.
Retarget external permission resources and references from the removed parent
output to the appropriate `env_folder_uids` entries. Do not move a parent-only
grant onto an environment that did not previously inherit it.

Use two applies for an existing installation, from the caller's Terraform root.
Back up state first. After installing this version and preparing permissions,
plan only the environment folders (adjust the module address as needed):

```bash
terraform plan -target=module.tenant_dashboards.grafana_folder.env -out=flatten-folders.tfplan
terraform apply flatten-folders.tfplan
```

Inspect the saved plan before applying: each existing environment folder must
update in place with `parent_folder_uid` changing to the empty root value.
There must be no folder replacement or parent deletion in this first plan.
The targeted apply is only for this migration, not routine operation.
Verify folder UIDs, dashboard UIDs, dashboard placement and effective permissions
in Grafana. Confirm the old project folder contains no remaining dashboards or
subfolders, including resources managed outside this module. Move any remaining
contents through their owners before proceeding.

Then run a full plan and apply. It should delete only the empty old parent and
leave environment folders and dashboards intact. The previous module stored
`prevent_destroy_if_not_empty = true` on the parent; retain that state protection.
If deletion is attempted while contents remain, it must fail rather than delete
them. Never disable that protection or remove the parent from state to force
the upgrade. Do not rely on a single apply to order moves before parent deletion.

```mermaid
flowchart LR
  subgraph Before
    org1[Organization] --> project[Project folder]
    project --> dev1[dev]
    project --> prod1[prod]
  end
  subgraph After
    org2[Organization] --> dev2[dev - same UID]
    org2 --> prod2[prod - same UID]
  end
```

### RED thresholds and dashboard customization

`red_thresholds.p95_seconds` sets the P95 latency threshold line in seconds
(default `1`). `red_thresholds.error_ratio` sets the 5xx error ratio threshold
line (default `0.05`, or 5 percent). These are dashboard threshold lines, not alert
rules. Both values apply to every environment's `red` dashboard.

Use `enabled_presets` to select presets, `dashboard_overrides` to replace titles
or disable dashboards, and `extra_dashboards` to render additional JSON dashboards
for every environment. Environment settings populate dashboard constants;
`aws_tag_project` defaults to `project` when omitted.

The `pods` dashboard also has a visible, multi-select `Deployment` filter. Its
options are the pods matched by `pod_regex`, with the ReplicaSet hash and pod
suffix trimmed off. `All` keeps every pod that `pod_regex` matches.

### Logs (opt-in)

The Logs dashboard shows errors and warnings per minute by level, lines per
minute by service, the top ten error messages over the selected range, searchable
log lines, and failed Flyway, Liquibase or migration lines. Error messages are
grouped after replacing UUIDs and numbers with `<id>`. The default range is six
hours; production keeps only warnings and errors.

Select a Loki datasource and one or more levels (fatal, critical, error and warn by default).
Search is a literal line filter; an empty search matches every line. Namespace,
service and pod regex use the same hidden constant shape as the runtime preset.
There is no namespace picker or namespace query variable. Every query is
limited to the namespace of its environment and covers every service in it. These dashboard filters do not replace datasource access controls.

### HTTP request metric family per environment

Set `environments.dev.http_request_metric_prefix` (or the corresponding environment)
to `"http_server_request_duration_seconds"` to switch the RED URI panels from
`http_server_requests_milliseconds_count/bucket`. By default, the URI panels use
Micrometer metrics and fall back to OpenTelemetry seconds metrics grouped by
method and route when Micrometer metrics are absent. Omitted, null, and explicitly
setting `"http_server_requests_milliseconds"` all use this default fallback.
Each tenant module instance configures its own environments independently.

With the seconds override, the queries still group by `uri` and use
`{{uri}}` legends, so the selected family must expose `uri`, not just `http_route`.
Histogram `le` boundaries remain in seconds for `histogram_quantile`; its result
is multiplied by 1000 to preserve the URI latency panel's millisecond unit.
Request counts need no scaling. Aggregate RED panels already use the seconds
family and stay unchanged, as do other presets and extra dashboards.

### Minimum interval

`min_interval` is the minimum query interval stamped on every panel with queries.
Set it to at least twice the longest scrape period of the series the dashboards
read, for example `"2m"` for series scraped every minute. Grafana's
`$__rate_interval` is derived from this value and the data source scrape interval,
and a `rate()` window shorter than two samples returns no data. It is stamped as the
panel `interval` and on every target of each panel that has targets, in presets and
`extra_dashboards`, including panels nested in rows. The default `null` leaves the
rendered JSON unchanged.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10 |
| <a name="requirement_grafana"></a> [grafana](#requirement\_grafana) | ~> 4.55 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_grafana"></a> [grafana](#provider\_grafana) | 4.55.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [grafana_dashboard.this](https://registry.terraform.io/providers/grafana/grafana/latest/docs/resources/dashboard) | resource |
| [grafana_folder.env](https://registry.terraform.io/providers/grafana/grafana/latest/docs/resources/folder) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_dashboard_overrides"></a> [dashboard\_overrides](#input\_dashboard\_overrides) | Per-dashboard overrides keyed by preset or extra dashboard name. title replaces the generated title, enabled = false drops the dashboard. | <pre>map(object({<br/>    title   = optional(string)<br/>    enabled = optional(bool)<br/>  }))</pre> | `{}` | no |
| <a name="input_enabled_presets"></a> [enabled\_presets](#input\_enabled\_presets) | Presets to render for every environment: pods, runtime, elasticache, rds, uptime, red. | `list(string)` | <pre>[<br/>  "pods",<br/>  "runtime",<br/>  "elasticache",<br/>  "rds",<br/>  "uptime",<br/>  "red"<br/>]</pre> | no |
| <a name="input_environments"></a> [environments](#input\_environments) | Environments keyed by dev or prod. Dashboard constants use namespace, service\_name, pod\_regex and container (default spartan); aws\_tag\_project defaults to project. | <pre>map(object({<br/>    namespace                  = string<br/>    service_name               = string<br/>    pod_regex                  = string<br/>    container                  = optional(string, "spartan")<br/>    aws_tag_project            = optional(string)<br/>    http_request_metric_prefix = optional(string)<br/>  }))</pre> | n/a | yes |
| <a name="input_extra_dashboards"></a> [extra\_dashboards](#input\_extra\_dashboards) | Additional dashboards, name => dashboard JSON. Rendered for every environment like a preset. | `map(string)` | `{}` | no |
| <a name="input_folder_uids"></a> [folder\_uids](#input\_folder\_uids) | Existing environment folder uids to adopt instead of the generated ones, keyed by env. | <pre>object({<br/>    envs = optional(map(string))<br/>  })</pre> | `{}` | no |
| <a name="input_min_interval"></a> [min\_interval](#input\_min\_interval) | Minimum query interval stamped on every panel with queries. Set it to at least twice the longest scrape period of the series the dashboards read, for example 2m for series scraped every minute; Grafana's $\_\_rate\_interval is derived from this value and the data source scrape interval, and a rate() window shorter than two samples returns no data. Null leaves panels unchanged. | `string` | `null` | no |
| <a name="input_org_id"></a> [org\_id](#input\_org\_id) | Grafana organization id the folders and dashboards are created in; null uses the provider's organization. | `number` | `null` | no |
| <a name="input_project"></a> [project](#input\_project) | Project name. Prefixes environment folder and dashboard uids. | `string` | n/a | yes |
| <a name="input_red_thresholds"></a> [red\_thresholds](#input\_red\_thresholds) | Threshold lines on the red preset: p95 latency in seconds and 5xx ratio (0.05 = 5 percent). | <pre>object({<br/>    p95_seconds = number<br/>    error_ratio = number<br/>  })</pre> | <pre>{<br/>  "error_ratio": 0.05,<br/>  "p95_seconds": 1<br/>}</pre> | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_dashboard_uids"></a> [dashboard\_uids](#output\_dashboard\_uids) | Dashboard uid keyed by <env>/<preset>. |
| <a name="output_env_folder_uids"></a> [env\_folder\_uids](#output\_env\_folder\_uids) | Folder uid per environment. |
<!-- END_TF_DOCS -->
