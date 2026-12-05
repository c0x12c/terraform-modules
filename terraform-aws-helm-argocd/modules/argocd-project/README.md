## Bootstrap project

`bootstrap_project_enabled = true` moves the root Application into `<project_name>-bootstrap`, which may only write `Application` objects into the Argo CD namespace. The workload project then loses that destination. It is off by default.

When enabling it, Argo CD can briefly report `InvalidSpecError` while the root Application and the two projects update. Check that the plan replaces no AppProject.

AppProject changes now apply in place. The former `terraform_data.project_spec_hash` is removed from state without being destroyed.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10 |
| <a name="requirement_kubernetes"></a> [kubernetes](#requirement\_kubernetes) | >= 2.33.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_kubernetes"></a> [kubernetes](#provider\_kubernetes) | 3.6.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [kubernetes_manifest.app](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/manifest) | resource |
| [kubernetes_manifest.bootstrap](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/manifest) | resource |
| [kubernetes_manifest.this](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/manifest) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_argocd_namespace"></a> [argocd\_namespace](#input\_argocd\_namespace) | Namespace of Argo CD | `string` | `"argocd"` | no |
| <a name="input_bootstrap_project_enabled"></a> [bootstrap\_project\_enabled](#input\_bootstrap\_project\_enabled) | Use a separate restricted AppProject for the root Application and keep workload destinations limited to destinations. | `bool` | `false` | no |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | EKS Cluster Name | `string` | n/a | yes |
| <a name="input_cluster_resource_blacklist"></a> [cluster\_resource\_blacklist](#input\_cluster\_resource\_blacklist) | Cluster-scoped resource kinds Applications under this project may NOT apply. Useful when whitelist is broad but specific kinds must be denied. | <pre>list(object({<br/>    group = string<br/>    kind  = string<br/>  }))</pre> | `[]` | no |
| <a name="input_cluster_resource_whitelist"></a> [cluster\_resource\_whitelist](#input\_cluster\_resource\_whitelist) | Cluster-scoped resource kinds Applications under this project may apply. Empty list means no cluster-scoped resources allowed (ArgoCD default). | <pre>list(object({<br/>    group = string<br/>    kind  = string<br/>  }))</pre> | `[]` | no |
| <a name="input_custom_group_roles"></a> [custom\_group\_roles](#input\_custom\_group\_roles) | The project group roles define permissions in the format: 'applications, {roles}'.<br/>- 'applications' specifies the scope (e.g., 'applications' or a specific app).<br/>- '{roles}' can be specific roles (e.g., 'admin', 'viewer') or '*' for all roles.<br/>Example:<br/>  "spartan-P00001-iaas" = ["applications, *",]<br/>  "spartan-P00001-member"  = [<br/>      "applications, *"<br/>      "applications, get"<br/>    ] | `map(list(string))` | `{}` | no |
| <a name="input_description"></a> [description](#input\_description) | n/a | `string` | n/a | yes |
| <a name="input_destinations"></a> [destinations](#input\_destinations) | n/a | <pre>list(object({<br/>    name      = optional(string, null)<br/>    server    = optional(string, null)<br/>    namespace = string<br/>  }))</pre> | n/a | yes |
| <a name="input_github_organization"></a> [github\_organization](#input\_github\_organization) | GitHub Organization | `string` | n/a | yes |
| <a name="input_namespace_resource_blacklist"></a> [namespace\_resource\_blacklist](#input\_namespace\_resource\_blacklist) | Namespace-scoped resource kinds Applications under this project may NOT apply. | <pre>list(object({<br/>    group = string<br/>    kind  = string<br/>  }))</pre> | `[]` | no |
| <a name="input_namespace_resource_whitelist"></a> [namespace\_resource\_whitelist](#input\_namespace\_resource\_whitelist) | Namespace-scoped resource kinds Applications under this project may apply. Empty list means ArgoCD applies its default (all namespaced kinds allowed). | <pre>list(object({<br/>    group = string<br/>    kind  = string<br/>  }))</pre> | `[]` | no |
| <a name="input_path"></a> [path](#input\_path) | path | `string` | `"dev"` | no |
| <a name="input_predefined_group_rules"></a> [predefined\_group\_rules](#input\_predefined\_group\_rules) | To add groups to predefined rule by admin, member, and viewer group respectively with full permission, write and read permission, and read-only permission | <pre>object({<br/>    admin  = optional(list(string), [])<br/>    member = optional(list(string), [])<br/>    viewer = optional(list(string), [])<br/>  })</pre> | `{}` | no |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | n/a | `string` | n/a | yes |
| <a name="input_repo_url"></a> [repo\_url](#input\_repo\_url) | ArgoCD Centralized Repository | `string` | n/a | yes |
| <a name="input_source_repos"></a> [source\_repos](#input\_source\_repos) | Allowed Git/Helm/OCI source repos for Applications under this project. Defaults to ['*'] to preserve existing behavior. | `list(string)` | <pre>[<br/>  "*"<br/>]</pre> | no |
| <a name="input_sync_policy"></a> [sync\_policy](#input\_sync\_policy) | value | <pre>object({<br/>    automated = optional(object({<br/>      prune    = optional(bool)<br/>      selfHeal = optional(bool)<br/>    }))<br/><br/>    syncOptions = optional(list(string))<br/><br/>    retry = optional(object({<br/>      limit = optional(number)<br/>    }))<br/>  })</pre> | `{}` | no |
| <a name="input_target_revision"></a> [target\_revision](#input\_target\_revision) | Target Revision for deployment | `string` | `"HEAD"` | no |

## Outputs

No outputs.
<!-- END_TF_DOCS -->