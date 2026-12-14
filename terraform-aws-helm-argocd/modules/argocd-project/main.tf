locals {
  # Matching by server as well as name keeps the destination valid when two cluster secrets share this URL.
  in_cluster_server = "https://kubernetes.default.svc"

  predefined_rules = {
    admin = [
      "applications, *",
      "applicationsets, *",
      "repositories, *",
      "exec, *",
      "clusters, *",
      "logs, *",
    ],
    member = [
      "applications, *",
      "applicationsets, *",
      "repositories, get",
      "clusters, get",
      "logs, get",
    ],
    viewer = [
      "applications, get",
      "applicationsets, get",
      "repositories, get",
      "clusters, get",
      "logs, get",
    ]
  }

  predefined_group = merge(
    [for role, groups in var.predefined_group_rules : {
      for group_name in toset(groups) :
      group_name => local.predefined_rules[role]
    }]...
  )

  group_roles = merge(
    local.predefined_group,
    var.custom_group_roles
  )

  # kubernetes_manifest plans a null attribute as unknown and the API server never stores it, so nulls diff on every plan.
  destinations = [for d in var.destinations : { for k, v in d : k => v if v != null }]

  sync_policy = merge(
    var.sync_policy.automated == null ? {} : { automated = { for k, v in var.sync_policy.automated : k => v if v != null } },
    var.sync_policy.syncOptions == null ? {} : { syncOptions = var.sync_policy.syncOptions },
    var.sync_policy.retry == null ? {} : { retry = { for k, v in var.sync_policy.retry : k => v if v != null } },
  )
}


removed {
  from = terraform_data.project_spec_hash

  lifecycle {
    destroy = false
  }
}

resource "kubernetes_manifest" "this" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "AppProject"

    metadata = {
      namespace = var.argocd_namespace
      name      = var.project_name
    }

    spec = merge(
      {
        description = var.description
        sourceRepos = var.source_repos
        destinations = concat(
          local.destinations,
          [for i in range(var.bootstrap_project_enabled ? 0 : 1) : {
            name      = "in-cluster"
            namespace = var.argocd_namespace
            server    = local.in_cluster_server
          }]
        )
        roles = [
          for group, roles in local.group_roles : {
            name     = group
            groups   = ["${var.github_organization}:${group}"]
            policies = [for role in roles : "p, proj:${var.project_name}:${group}, ${role}, ${var.project_name}/*, allow"]
          }
        ]
      },
      length(var.cluster_resource_whitelist) > 0 ? {
        clusterResourceWhitelist = var.cluster_resource_whitelist
      } : {},
      length(var.namespace_resource_whitelist) > 0 ? {
        namespaceResourceWhitelist = var.namespace_resource_whitelist
      } : {},
      length(var.cluster_resource_blacklist) > 0 ? {
        clusterResourceBlacklist = var.cluster_resource_blacklist
      } : {},
      length(var.namespace_resource_blacklist) > 0 ? {
        namespaceResourceBlacklist = var.namespace_resource_blacklist
      } : {},
    )
  }

  computed_fields = [
    "metadata.annotations",
    "metadata.labels",
    "metadata.finalizers",
  ]

  field_manager {
    force_conflicts = true
  }

}

resource "kubernetes_manifest" "bootstrap" {
  count = var.bootstrap_project_enabled ? 1 : 0

  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "AppProject"

    metadata = {
      namespace = var.argocd_namespace
      name      = "${var.project_name}-bootstrap"
    }

    spec = {
      description = "Bootstrap Applications for ${var.project_name}"
      sourceRepos = [var.repo_url]
      destinations = [{
        name      = "in-cluster"
        namespace = var.argocd_namespace
        server    = local.in_cluster_server
      }]
      namespaceResourceWhitelist = [{
        group = "argoproj.io"
        kind  = "Application"
      }]
      clusterResourceWhitelist = []
    }
  }

  computed_fields = [
    "metadata.annotations",
    "metadata.labels",
    "metadata.finalizers",
  ]

  field_manager {
    force_conflicts = true
  }
}

resource "kubernetes_manifest" "app" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"

    metadata = {
      name      = var.project_name
      namespace = var.argocd_namespace
    }

    # An empty syncPolicy goes out as null, which the Application CRD rejects, so omit it.
    spec = merge({
      project = var.bootstrap_project_enabled ? kubernetes_manifest.bootstrap[0].manifest.metadata.name : var.project_name

      source = {
        repoURL        = var.repo_url
        path           = var.path
        targetRevision = var.target_revision
        directory = {
          recurse = true
        }
      }

      destination = {
        name      = "in-cluster"
        namespace = var.argocd_namespace
      }
    }, { for k, v in { syncPolicy = local.sync_policy } : k => v if length(v) > 0 })
  }

  computed_fields = [
    "metadata.annotations",
    "metadata.labels",
    "metadata.finalizers",
    "spec.operation",
  ]

  field_manager {
    force_conflicts = true
  }

  depends_on = [kubernetes_manifest.this]
}
