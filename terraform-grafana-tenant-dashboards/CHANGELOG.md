# Changelog

## [0.8.0](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.7.2...terraform-grafana-tenant-dashboards/v0.8.0) (2026-12-25)


### Features

* **grafana-tenant-dashboards:** add an opt-in Logs preset ([#506](https://github.com/c0x12c/terraform-modules/issues/506)) ([8ed7080](https://github.com/c0x12c/terraform-modules/commit/8ed7080d813135f17af2d4421e130d6bb0705b36))

## [0.7.2](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.7.1...terraform-grafana-tenant-dashboards/v0.7.2) (2026-12-25)


### Bug Fixes

* **grafana-tenant-dashboards:** keep NaN from blocking the RED p95 fallback ([#504](https://github.com/c0x12c/terraform-modules/issues/504)) ([fa06f1e](https://github.com/c0x12c/terraform-modules/commit/fa06f1e08b9ea1f9b0a6598bd46e7a5a996c59eb))

## [0.7.1](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.7.0...terraform-grafana-tenant-dashboards/v0.7.1) (2026-12-25)


### Bug Fixes

* **grafana-tenant-dashboards:** fall back to OpenTelemetry metrics in the RED uri panels ([#502](https://github.com/c0x12c/terraform-modules/issues/502)) ([2c30c2f](https://github.com/c0x12c/terraform-modules/commit/2c30c2fd4e66cd3485676c5275a4d9c26753f956))

## [0.7.0](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.6.0...terraform-grafana-tenant-dashboards/v0.7.0) (2026-12-04)


### Features

* **terraform-grafana-tenant-dashboards:** add a Deployment filter to the pods dashboard ([#460](https://github.com/c0x12c/terraform-modules/issues/460)) ([38f4112](https://github.com/c0x12c/terraform-modules/commit/38f4112eb5076ffdba8c3a39b00a53a90baa1d98))

## [0.6.0](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.5.0...terraform-grafana-tenant-dashboards/v0.6.0) (2026-12-02)


### ⚠ BREAKING CHANGES

* **tenant-dashboards:** put environment folders at the org root ([#461](https://github.com/c0x12c/terraform-modules/issues/461))

### Features

* **tenant-dashboards:** put environment folders at the org root ([#461](https://github.com/c0x12c/terraform-modules/issues/461)) ([d6d8c83](https://github.com/c0x12c/terraform-modules/commit/d6d8c83a36038051988033127ef4a7037636bc42))

## [0.5.0](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.4.0...terraform-grafana-tenant-dashboards/v0.5.0) (2026-12-01)


### Features

* **tenant-dashboards:** per-env http_request_metric_prefix override ([#458](https://github.com/c0x12c/terraform-modules/issues/458)) ([4044516](https://github.com/c0x12c/terraform-modules/commit/404451631e94a62f03b288596a6f9b2307caa838))

## [0.4.0](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.3.0...terraform-grafana-tenant-dashboards/v0.4.0) (2026-12-01)


### Features

* **terraform-grafana-tenant-dashboards:** add org_id to place folders and dashboards in a chosen org ([#454](https://github.com/c0x12c/terraform-modules/issues/454)) ([3b6922a](https://github.com/c0x12c/terraform-modules/commit/3b6922aa254ba75d729fb062e4cecd7095ae9315))

## [0.3.0](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.2.0...terraform-grafana-tenant-dashboards/v0.3.0) (2026-11-28)


### ⚠ BREAKING CHANGES

* **terraform-grafana-tenant-dashboards:** rename scrape_interval to min_interval ([#451](https://github.com/c0x12c/terraform-modules/issues/451))

### Features

* **terraform-grafana-tenant-dashboards:** rename scrape_interval to min_interval ([#451](https://github.com/c0x12c/terraform-modules/issues/451)) ([9935538](https://github.com/c0x12c/terraform-modules/commit/99355380f7199493b0797c5fc608337389033786))

## [0.2.0](https://github.com/c0x12c/terraform-modules/compare/terraform-grafana-tenant-dashboards/v0.1.0...terraform-grafana-tenant-dashboards/v0.2.0) (2026-11-28)


### Features

* **terraform-grafana-tenant-dashboards:** add a scrape_interval input for panel minimum intervals ([#449](https://github.com/c0x12c/terraform-modules/issues/449)) ([6fe939c](https://github.com/c0x12c/terraform-modules/commit/6fe939c42c536e27c95b3a1e9a83b84cd098a527))

## 0.1.0 (2026-11-25)


### Features

* **terraform-grafana-tenant-dashboards:** folders and preset dashboards per project and environment ([#440](https://github.com/c0x12c/terraform-modules/issues/440)) ([93cc834](https://github.com/c0x12c/terraform-modules/commit/93cc834298218eb810bfeb986c78bc85810e63ec))

## Changelog

Release automation maintains this file. Leave it empty for a new module.
