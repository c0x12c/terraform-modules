# Changelog

All notable changes to this project will be documented in this file.

## [1.0.3](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-monitors/v1.0.2...terraform-datadog-monitors/v1.0.3) (2026-12-21)


### Bug Fixes

* **terraform-datadog-monitors:** require datadog provider 3.83.0 for the assets lifecycle ignore ([#495](https://github.com/c0x12c/terraform-modules/issues/495)) ([9d86579](https://github.com/c0x12c/terraform-modules/commit/9d8657915dbf388a0ef6dfce96699c5aee80b5de))

## [1.0.2](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-monitors/v1.0.1...terraform-datadog-monitors/v1.0.2) (2026-12-21)


### Bug Fixes

* **terraform-datadog-monitors:** ignore server-managed monitor assets ([#491](https://github.com/c0x12c/terraform-modules/issues/491)) ([b17976d](https://github.com/c0x12c/terraform-modules/commit/b17976d0bbad4218a513e0c675a54b5cf9372097))

## [1.0.1](https://github.com/c0x12c/terraform-modules/compare/terraform-datadog-monitors/v1.0.0...terraform-datadog-monitors/v1.0.1) (2026-07-23)


### Bug Fixes

* **datadog-monitors:** allow disabling renotify via renotify_interval = 0 ([#239](https://github.com/c0x12c/terraform-modules/issues/239)) ([18ad55e](https://github.com/c0x12c/terraform-modules/commit/18ad55e6c84ac67a5f2927485dc746e76fd5b113))

## [1.0.0]() (2025-07-14)

### Features

* Add override_default_message in monitors, allow adding custom message in datadog_monitor

## [0.1.38]() (2024-01-07)

### Features

* Add monitor_threshold `warning` and `warning_recovery`.

## [0.1.36]() (2024-01-05)

### Features

* Add monitor_thresholds.ok and customize query type.

## [0.1.30]() (2024-12-30)

### Features

* Initial commit with all the code
