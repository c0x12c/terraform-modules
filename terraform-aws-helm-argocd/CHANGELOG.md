# Changelog

All notable changes to this project will be documented in this file.

## [2.3.2](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v2.3.1...terraform-aws-helm-argocd/v2.3.2) (2026-12-14)


### Bug Fixes

* **helm-argocd:** omit an empty syncPolicy from the argocd-project Application ([#485](https://github.com/c0x12c/terraform-modules/issues/485)) ([e192832](https://github.com/c0x12c/terraform-modules/commit/e19283259a443169483e462c012db0bd03976e8c))

## [2.3.1](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v2.3.0...terraform-aws-helm-argocd/v2.3.1) (2026-12-11)


### Bug Fixes

* **helm-argocd:** omit null attributes from argocd-project manifests ([#482](https://github.com/c0x12c/terraform-modules/issues/482)) ([9a7f9d1](https://github.com/c0x12c/terraform-modules/commit/9a7f9d121bb9e5e6ef39461038340b6e8512f6ae))

## [2.3.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v2.2.2...terraform-aws-helm-argocd/v2.3.0) (2026-12-07)


### Features

* rename deprecated kubernetes resources to their _v1 types ([#470](https://github.com/c0x12c/terraform-modules/issues/470)) ([da55400](https://github.com/c0x12c/terraform-modules/commit/da55400ad8322e79d307d28f191b21d1b851149d))

## [2.2.2](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v2.2.1...terraform-aws-helm-argocd/v2.2.2) (2026-12-06)


### Bug Fixes

* **helm-argocd:** match the in-cluster destination by server ([#468](https://github.com/c0x12c/terraform-modules/issues/468)) ([2c02968](https://github.com/c0x12c/terraform-modules/commit/2c029683616442e5fc067f45b252a082e583326a))

## [2.2.1](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v2.2.0...terraform-aws-helm-argocd/v2.2.1) (2026-12-05)


### Bug Fixes

* **helm-argocd:** keep AppProject destination object types distinct ([#466](https://github.com/c0x12c/terraform-modules/issues/466)) ([0d8b3fc](https://github.com/c0x12c/terraform-modules/commit/0d8b3fcf736e83d900689c8186b384bce004fd0e))

## [2.2.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v2.1.0...terraform-aws-helm-argocd/v2.2.0) (2026-12-05)


### Features

* **helm-argocd:** opt-in bootstrap project and in-place AppProject updates ([#464](https://github.com/c0x12c/terraform-modules/issues/464)) ([76818fa](https://github.com/c0x12c/terraform-modules/commit/76818fa86b4e226e314330eaf406921ae3fdab4f))

## [2.1.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v2.0.0...terraform-aws-helm-argocd/v2.1.0) (2026-11-30)


### Features

* **terraform-aws-helm-argocd:** per-channel notification subscriptions with label selectors ([#446](https://github.com/c0x12c/terraform-modules/issues/446)) ([e54df05](https://github.com/c0x12c/terraform-modules/commit/e54df0507c4da715a169ace66d5019b958dfd236))

## [2.0.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.10.0...terraform-aws-helm-argocd/v2.0.0) (2026-11-26)


### ⚠ BREAKING CHANGES

* **terraform-aws-helm-argocd:** default to argo-cd chart 10.19.1 (Argo CD v3.6.3) ([#439](https://github.com/c0x12c/terraform-modules/issues/439))

### Features

* **terraform-aws-helm-argocd:** default to argo-cd chart 10.19.1 (Argo CD v3.6.3) ([#439](https://github.com/c0x12c/terraform-modules/issues/439)) ([4315a70](https://github.com/c0x12c/terraform-modules/commit/4315a7067d505da555246c6de0b5869c9d69b354))

## [1.10.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.9.0...terraform-aws-helm-argocd/v1.10.0) (2026-11-21)


### Features

* **terraform-aws-helm-argocd:** extra_values input for argo-cd chart values the module does not expose ([#431](https://github.com/c0x12c/terraform-modules/issues/431)) ([48f8b31](https://github.com/c0x12c/terraform-modules/commit/48f8b314e09fabd4d09c13be5f1491d0b1d4e742))

## [1.9.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.8.0...terraform-aws-helm-argocd/v1.9.0) (2026-10-20)


### Features

* **terraform-aws-helm-argocd:** make the GitHub App repo-creds Secret optional ([#381](https://github.com/c0x12c/terraform-modules/issues/381)) ([b6caafd](https://github.com/c0x12c/terraform-modules/commit/b6caafd30975ddd034695cad3518247da57b898a))

## [1.8.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.7.2...terraform-aws-helm-argocd/v1.8.0) (2026-09-03)


### Features

* **terraform-aws-helm-argocd:** make the subscription triggers configurable ([#320](https://github.com/c0x12c/terraform-modules/issues/320)) ([b1f6170](https://github.com/c0x12c/terraform-modules/commit/b1f6170cbdc5326ec8790024669984e850483b9b))

## [1.7.2](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.7.1...terraform-aws-helm-argocd/v1.7.2) (2026-08-24)


### Bug Fixes

* **terraform-aws-helm-argocd:** drop stray leading space from two card titles ([#293](https://github.com/c0x12c/terraform-modules/issues/293)) ([d346698](https://github.com/c0x12c/terraform-modules/commit/d3466986f0a82e48dd264a21f79bacf94fee0113))

## [1.7.1](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.7.0...terraform-aws-helm-argocd/v1.7.1) (2026-08-23)


### Bug Fixes

* **terraform-aws-helm-argocd:** address the webhook notifier by its service name ([#290](https://github.com/c0x12c/terraform-modules/issues/290)) ([35b4edd](https://github.com/c0x12c/terraform-modules/commit/35b4eddedf6cfb2174fd5ea73109a5c1b0fd7125))

## [1.7.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.6.0...terraform-aws-helm-argocd/v1.7.0) (2026-08-23)


### Features

* **terraform-aws-helm-argocd:** Slack webhook notifications and a default-subscription switch ([#288](https://github.com/c0x12c/terraform-modules/issues/288)) ([e6466f6](https://github.com/c0x12c/terraform-modules/commit/e6466f6745d747f0fc11febc4e1d91feb8408e98))

## [1.6.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.5.0...terraform-aws-helm-argocd/v1.6.0) (2026-08-22)


### Features

* **helm-argocd:** configurable default notification channel ([#213](https://github.com/c0x12c/terraform-modules/issues/213)) ([5c483fe](https://github.com/c0x12c/terraform-modules/commit/5c483fe14c34de664ccb5c944cb0dc85d65ea009))


### Bug Fixes

* **terraform-aws-helm-argocd:** use trigger names in default notifications subscription ([#232](https://github.com/c0x12c/terraform-modules/issues/232)) ([a2a19ac](https://github.com/c0x12c/terraform-modules/commit/a2a19aca892fc6fa80e4a778ce2b9e8a621a3b46))

## [1.4.1](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.4.0...terraform-aws-helm-argocd/v1.4.1) (2026-07-10)


### Bug Fixes

* **terraform-aws-helm-argocd:** use trigger names in default notifications subscription ([#232](https://github.com/c0x12c/terraform-modules/issues/232)) ([a2a19ac](https://github.com/c0x12c/terraform-modules/commit/a2a19aca892fc6fa80e4a778ce2b9e8a621a3b46))

## [1.4.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-helm-argocd/v1.3.0...terraform-aws-helm-argocd/v1.4.0) (2026-07-04)


### Features

* **helm-argocd:** configurable default notification channel ([#213](https://github.com/c0x12c/terraform-modules/issues/213)) ([5c483fe](https://github.com/c0x12c/terraform-modules/commit/5c483fe14c34de664ccb5c944cb0dc85d65ea009))

## [1.4.2]() (2026-05-16)

### Fix Bugs

* `argocd-project` module: force-replace `kubernetes_manifest.this`
  whenever any spec input changes (`sourceRepos`, `destinations`,
  `cluster_resource_whitelist`, `namespace_resource_whitelist`,
  blacklists). Use a sentinel `terraform_data.project_spec_hash`
  with `replace_triggered_by` on the manifest.

  The 1.4.1 fix alone was not enough: when an existing project's
  state was recorded under 1.4.0's broken `ignore_changes` block,
  Terraform's view of "current state" already matches the new
  desired manifest — so plan reports zero diff even after the
  consumer adds new spec fields, and the live AppProject stays
  out-of-sync. `replace_triggered_by` on a hash of the inputs
  guarantees a recreate whenever the consumer changes anything
  that matters.

  Trade-off: a recreate momentarily removes the AppProject (~1 s).
  Child Applications stay in the cluster but ArgoCD will surface
  them as "AppProject not found" until the recreate completes.
  Acceptable for a config-only resource; the alternative is the
  current silent drift, which is worse.

## [1.4.1]() (2026-05-16)

### Fix Bugs

* `argocd-project` module: replace the
  `lifecycle.ignore_changes = [manifest.spec.destinations]` block with
  `field_manager.force_conflicts = true` + a narrow `computed_fields`
  list (annotations, labels, finalizers — the K8s-managed bits that
  legitimately drift). The old `ignore_changes` was suppressing drift
  detection on the entire `manifest` attribute under newer versions
  of the kubernetes provider, so callers who added or updated fields
  like `clusterResourceWhitelist`, `sourceRepos`, etc. saw
  `Apply complete: 0 changed` while the live AppProject stayed
  unchanged — requiring out-of-band `kubectl patch` to recover.

  Force-conflicts on server-side apply preserves the original goal
  (don't fight with K8s defaulting on destinations) while letting
  every other spec field flow through cleanly.

## [1.4.0]() (2026-05-16)

### Features

* `argocd-project` module: add `cluster_resource_whitelist`,
  `namespace_resource_whitelist`, `cluster_resource_blacklist`, and
  `namespace_resource_blacklist` inputs to control which Kubernetes
  resource kinds Applications under the project may sync. Default
  preserves existing behavior (no cluster-scoped resources allowed)
  so this is non-breaking.
* `argocd-project` module: add `source_repos` input (default `["*"]`)
  to override the previously-hardcoded permissive value.

## [1.3.0]() (2026-01-29)

### Features

* Update `trigger.on-deployed`: trigger once per new deployment revision.

## [1.2.2]() (2025-11-20)

### Fix Bugs

* Fix template fallback function check from `try` to `coalesce`.

## [1.2.1]() (2025-11-20)

### Features

* Added variable `notification_templates` to customize notification templates.

## [1.2.0]() (2025-10-24)

### ⚠ BREAKING CHANGES

* Update Helm provider version constraint to v3.

## [1.0.2]() (2025-10-14)

### Features

* Allow custom ingress scheme (for internal ingress)

## [1.0.1]() (2025-06-23)

### Features

* Allow users from different Github Org to login

## [1.0.0]() (2025-06-23)

### Changes

* Update Route53 Module Source to Terraform Registry.

## [0.4.4]() (2025-04-18)

### Fix Bugs

* Fix the in_cluster_name issue

## [0.4.3]() (2025-04-18)

### Features

* Add Route53 record

### Fix Bugs

* Fix the namespace argocd is not found
* Fix the no policy define in the role_policy
* Fix the Ingress annotation to create the ALB listener rules

## [0.4.2]() (2025-04-17)

### Features

* Change variables that defined in `camelCase` to `snake_case`
    * `var.external_cluster`
        * assumeRoles -> assume_role
        * clusterResources -> cluster_resources
        * awsAuthConfig -> aws_auth_config
        * clusterName -> cluster_name
        * roleARN -> role_arn
        * tlsClientConfig -> tls_client_config
        * caData -> ca_data
* Add variable `enabled_managed_in_cluster` to enable in_cluster management, and `in_cluster_name` to change its name
  when `enabled_managed_in_cluster` is enable

## [0.3.15]() (2025-04-11)

### Features

* Add predefined group rules for projects.
* Update destinations for projects and root applications
* Update condition for adding in-cluster and rename it

## [0.3.12]() (2025-04-10)

### Features

* Add annotations for adding new roles

### Fix Bugs

* Fix Github Repository Connection
* Fix projects permission
* Update OIDC arn to OIDC url for cluster connection

### Fix Bugs

* Fix issues relating to yaml format in `tolerations`
* Change `oidc_role_arn` to `oidc_url`
* Fix indent for cluster connections

## [0.3.8]() (2025-04-04)

### Features

* Convert to `yaml` file
* Update Ingress and OIDC Connection
* Add `issuer_url` for dex config

## [0.3.6]() (2025-04-04)

### Features

* Add tolerants which will schedule argocd to managed node

## [0.3.5]() (2025-04-04)

### Fix Bugs

* Remove those attributes when creating helm argocd

```hcl
  wait  = true
timeout = 300
```

## [0.3.3]() (2025-04-03)

### Features

* Update provider version
* Split CRDs include `Projects` and `Applications` to a single sub-module, which will handle creating Projects and
  Applications.

## [0.3.2]() (2025-04-01)

### Features

* Initial commit with all the code
