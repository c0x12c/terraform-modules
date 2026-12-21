# Changelog

All notable changes to this project will be documented in this file.
## [1.4.3](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-aws-monitor/v1.4.2...terraform-datadog-aws-monitor/v1.4.3) (2026-12-21)


### Bug Fixes

* **terraform-datadog-monitors:** require datadog provider 3.83.0 for the assets lifecycle ignore ([#495](https://github.com/c0x12c/terraform-modules/issues/495)) ([9d86579](https://github.com/c0x12c/terraform-modules/commit/9d8657915dbf388a0ef6dfce96699c5aee80b5de))

## [1.4.2](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-aws-monitor/v1.4.1...terraform-datadog-aws-monitor/v1.4.2) (2026-12-21)


### Bug Fixes

* **terraform-datadog-aws-monitor:** pick up monitors module assets fix ([#493](https://github.com/c0x12c/terraform-modules/issues/493)) ([64ce452](https://github.com/c0x12c/terraform-modules/commit/64ce452fe4ae64705a4f473ba5d008f209a359d4))

## [1.4.1](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-aws-monitor/v1.4.0...terraform-datadog-aws-monitor/v1.4.1) (2026-09-08)


### Bug Fixes

* **aws-monitor:** type override_default_monitors as any ([#332](https://github.com/c0x12c/terraform-modules/issues/332)) ([e6bec03](https://github.com/c0x12c/terraform-modules/commit/e6bec03cbdcda294c8d50d6e231c050cd4eb71fe))

## [1.4.0](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-aws-monitor/v1.3.2...terraform-datadog-aws-monitor/v1.4.0) (2026-07-28)


### Features

* **aws-monitor:** add MSK under-replicated-partitions monitor ([#252](https://github.com/c0x12c/terraform-modules/issues/252)) ([b45c010](https://github.com/c0x12c/terraform-modules/commit/b45c010b83cd69211919c18a3473d6dc56ce6794))

## [1.3.2](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-aws-monitor/v1.3.1...terraform-datadog-aws-monitor/v1.3.2) (2026-07-23)


### Bug Fixes

* **datadog-monitors:** allow disabling renotify via renotify_interval = 0 ([#239](https://github.com/c0x12c/terraform-modules/issues/239)) ([18ad55e](https://github.com/c0x12c/terraform-modules/commit/18ad55e6c84ac67a5f2927485dc746e76fd5b113))

## [1.3.1](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-aws-monitor/v1.3.0...terraform-datadog-aws-monitor/v1.3.1) (2026-06-12)


### Bug Fixes

* **aws-monitor:** RDS metric postgres-&gt;postgresql + MSK active-controller .maximum ([#155](https://github.com/c0x12c/terraform-modules/issues/155)) ([02c627c](https://github.com/c0x12c/terraform-modules/commit/02c627c995f63c0060eacef48d44c9052105112b))

## [1.3.0](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-aws-monitor/v1.2.3...terraform-datadog-aws-monitor/v1.3.0) (2026-06-12)

### Features

- Add `service_name` input to filter RDS query (trace) monitors by service (default `*` = all)

### Fixes

- Fix RDS query monitors to use `trace.postgresql.*` (the nonexistent `trace.postgres.*` never evaluated)
- Remove `dbinstanceidentifier` filter from RDS query (trace) monitors — APM trace metrics aren't tagged with it, so the filter dropped all data
- Fix MSK active controller monitor to use per-broker `.maximum` (averaging across brokers always fired)

## [1.2.3]() (2026-04-13)

### Fixes

- Fix MSK offline partitions monitor threshold validation

## [1.2.2]() (2026-04-13)

### Fixes

- Fix MSK active controller monitor recovery threshold validation

## [1.2.1]() (2026-04-13)

### Fixes

- Fix MSK active controller monitor recovery threshold for less-than comparison

## [1.2.0]() (2026-04-13)

### Features

* Add MSK (Amazon Managed Streaming for Apache Kafka) monitors: broker CPU, disk usage, offline partitions, active controller count

## [1.1.1]() (2025-12-08)

### Features

* Add read throttle monitor for Kinesis

## [1.1.0]() (2025-09-15)

### Features

* Add monitors for data services (airflow, emr, kinesis)

## [1.0.0]() (2025-06-26)

### Features

* Add Database Name filter for monitoring and alert for that Database only. That will support to separate the notifications each database in the same account to each channel we want.
* Bump version to 1.0.0

## [0.2.0]() (2025-06-20)

### Changes

* Update Datadog Monitor Module Source to Terraform Registry.

## [0.1.80]() (2025-03-13)

### Fix Bugs

* Remove `elasticache_cache_errors` for elasticache monitor, which was not neccessary

## [0.1.38]() (2024-01-07)

### Features

* Update `renotify_occurrences` for each default services

## [0.1.36]() (2024-01-05)

### Features

* Remove unused variables `dd_users`.

## [0.1.32]() (2024-12-31)

### Fixes

* Add a default value for Terraform try functions

## [0.1.30]() (2024-12-30)

### Features

* Initial commit with all the code
