# Changelog

All notable changes to this project will be documented in this file.

## [1.6.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-eks-cluster/v1.5.1...terraform-aws-eks-cluster/v1.6.0) (2027-01-01)


### Features

* **terraform-aws-eks-cluster:** output the namespaces the module makes ([#512](https://github.com/c0x12c/terraform-modules/issues/512)) ([d67da9d](https://github.com/c0x12c/terraform-modules/commit/d67da9d9e521117cb531f9d528fcb1d7e329195c))

## [1.5.1](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-eks-cluster/v1.5.0...terraform-aws-eks-cluster/v1.5.1) (2026-12-11)


### Bug Fixes

* **terraform-aws-eks-cluster:** annotate CoreDNS for EC2 when placed on nodes in a Fargate cluster ([#481](https://github.com/c0x12c/terraform-modules/issues/481)) ([551b55c](https://github.com/c0x12c/terraform-modules/commit/551b55c4af80515d943b00f1e9ecfe1cdb89f666))

## [1.5.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-eks-cluster/v1.4.0...terraform-aws-eks-cluster/v1.5.0) (2026-12-11)


### Features

* **terraform-aws-eks-cluster:** per-node-group subnets and EC2 placement for CoreDNS and metrics-server on Fargate clusters ([#479](https://github.com/c0x12c/terraform-modules/issues/479)) ([860f30d](https://github.com/c0x12c/terraform-modules/commit/860f30dcd489982148617699bb7200f032d1f325))

## [1.4.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-eks-cluster/v1.3.0...terraform-aws-eks-cluster/v1.4.0) (2026-11-23)


### Features

* **terraform-aws-eks-cluster:** per-namespace labels input custom_namespace_labels ([#437](https://github.com/c0x12c/terraform-modules/issues/437)) ([8fb5d16](https://github.com/c0x12c/terraform-modules/commit/8fb5d16e78a3030cd54a193985538a211fdbb3e5))

## [1.3.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-eks-cluster/v1.2.0...terraform-aws-eks-cluster/v1.3.0) (2026-11-23)


### Features

* **terraform-aws-eks-cluster:** add tri-state vpc_cni.enable_network_policy ([#433](https://github.com/c0x12c/terraform-modules/issues/433)) ([e8c24f8](https://github.com/c0x12c/terraform-modules/commit/e8c24f88937a5aa80e235a6a5f123c877c5fb15d))

## [1.2.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-eks-cluster/v1.1.0...terraform-aws-eks-cluster/v1.2.0) (2026-07-06)


### Features

* **terraform-aws-eks-cluster:** vpc-cni configuration_values passthrough ([#223](https://github.com/c0x12c/terraform-modules/issues/223)) ([1d8484d](https://github.com/c0x12c/terraform-modules/commit/1d8484de655b32cdbf58109cca89b89e3964045c))

## [1.1.0](https://github.com/c0x12c/terraform-modules/compare/terraform-aws-eks-cluster/v1.0.3...terraform-aws-eks-cluster/v1.1.0) (2026-06-22)


### Features

* **eks-cluster:** add opt-in metrics-server EKS managed addon ([#208](https://github.com/c0x12c/terraform-modules/issues/208)) ([79133c1](https://github.com/c0x12c/terraform-modules/commit/79133c19c55750e0d833c6c50c05d3d1b65c1469))

## [1.0.3]() (2026-06-12)

### Fixes

- Default `node_group_version` to null so managed node groups track `cluster_version`

## [1.0.2]() (2025-10-27)

### Bug fixes

*  Set Default Kubernetes Version for EKS Managed Node Group Instead of Null

## [1.0.1]() (2025-07-16)

### Bug fixes

* Fix the `node_selector` and `tolerations` variables for EFS CSI add-on default to empty values

## [1.0.0]() (2025-07-11)

### Features

* Change modules source to c0x12c terraform registry

## [0.3.9]() (2025-04-08)

### Features

* Add the CoreDNS and EFS_CSI replica_count, node_selector and tolerations
* Add the policy AmazonEFSCSIDriverPolicy to NodeGroup instance role
* Add the custom instance role for NodeGroup

## [0.3.0]() (2025-03-30)

### Features

* Add the managed node labels

## [0.1.81]() (2025-03-12)

### Features

* Add support for the EFS CSI driver in EKS Managed Node Groups

## [0.1.78]() (2025-03-10)

### Bug fixes
* Managed nodes: only add iam role policy when there is at least 1 statemenet
* Managed nodes: don't ignore desired_size

## [0.1.76]() (2025-03-07)
* Add `service_accounts` variables to handle custom service account which will be a map with structure
```
{
    namespace = ["service-account1", "service-account2] 
}
```

## [0.1.75]() (2025-03-07)

### Bug fixes
* Remove AmazonEKS_CNI_IPv6_Policy policy and policy attachments

## [0.1.74]() (2025-03-06)

### Bug fixes
* Correct taints type

## [0.1.69]() (2025-02-21)

### Features

* Add Managed Node Group module
* Update default cluster_version to `1.32`
* Add tag for Managed Node Group to cluster and security group
* Add Managed Node Group role ARNs to `aws-auth` configmap

## [0.1.66]() (2025-02-12)

### Features

* Enable or disable access mode dynamically in the access_config of the EKS cluster resource

## [0.1.65]() (2025-02-05)

### Features

* Add EKS access entries and API/config map authentication options
* Remove deprecated access_config block from EKS cluster

## [0.1.59]() (2025-01-21)

### Features

* Add variables `enabled_endpoint_private_access`, `enabled_endpoint_public_access`, `addons_coredns_version` to
  restrict private access or public access for the Kubernetes API server endpoint

## [0.1.55]() (2025-01-14)

### Features

* Add variables `addons_vpc_cni_version`, `addons_kube_proxy_version`, `addons_coredns_version` to specify the version
  of addons.

## [0.1.35]() (2025-01-03)

### Features

* Update provider urls (remove `registry.terraform.io`) in order for OpenTofu to map to their registry.

## [0.1.28]() (2024-12-27)

### Features

* Add `var.efs_filesystem_name` to overwrite the default efs filesystem name

## [0.1.19]() (2024-12-23)

### Features

* Add output datadog_agent_cluster_role_name to root module and remove default value of datadog_agent_cluster_role_name
  in submodule
* Change assume policy of `eks-node-cluster` from `eks.amazonaws.com` to `ec2.amazonaws.com`

## [0.1.4]() (2024-12-05)

### Features

* Update terraform version constraint from `~> 1.9.8` to `>= 1.9.8`

## [0.1.0]() (2024-11-06)

### Features

* Initial commit with all the code
