mock_provider "kubernetes" {}

variables {
  cluster_name        = "test"
  project_name        = "workloads"
  description         = "Test workloads"
  github_organization = "example"
  repo_url            = "https://github.com/example/bootstrap.git"
  argocd_namespace    = "gitops"
  destinations = [{
    name      = "in-cluster"
    namespace = "workloads"
  }]
}

run "default_preserves_shared_project" {
  command = plan

  assert {
    condition     = length(kubernetes_manifest.bootstrap) == 0
    error_message = "Bootstrap project must be disabled by default."
  }

  assert {
    condition     = kubernetes_manifest.app.manifest.spec.project == var.project_name
    error_message = "The root Application must keep using the workload project by default."
  }

  assert {
    condition = jsonencode(kubernetes_manifest.this.manifest.spec.destinations) == jsonencode([
      { name = "in-cluster", namespace = "workloads" },
      { name = "in-cluster", namespace = var.argocd_namespace, server = "https://kubernetes.default.svc" },
    ])
    error_message = "Default destinations must preserve the supplied destinations and appended Argo CD destination."
  }

  # jsonencode hides element type unification, which the provider rejects at plan time.
  assert {
    condition     = kubernetes_manifest.this.manifest.spec.destinations[1] == { name = "in-cluster", namespace = var.argocd_namespace, server = "https://kubernetes.default.svc" }
    error_message = "The appended Argo CD destination must keep its own object type."
  }
}

run "default_preserves_destination_attributes" {
  command = plan

  variables {
    bootstrap_project_enabled = false
    destinations = [{
      server    = "https://workloads.example.com"
      namespace = "workloads"
    }]
  }

  assert {
    condition     = kubernetes_manifest.this.manifest.spec.destinations[1].server == "https://kubernetes.default.svc"
    error_message = "The appended Argo CD destination must match the in-cluster server."
  }

  assert {
    condition     = jsonencode(kubernetes_manifest.this.manifest.spec.destinations[0]) == jsonencode({ namespace = "workloads", server = "https://workloads.example.com" })
    error_message = "Caller destination attributes must remain unchanged, without null attributes."
  }

  assert {
    condition = jsonencode(kubernetes_manifest.this.manifest.spec.destinations) == jsonencode([
      { namespace = "workloads", server = "https://workloads.example.com" },
      { name = "in-cluster", namespace = var.argocd_namespace, server = "https://kubernetes.default.svc" },
    ])
    error_message = "Disabled bootstrap mode must keep caller destinations and append the in-cluster destination with its server."
  }
}

run "enabled_separates_bootstrap_permissions" {
  command = plan

  variables {
    bootstrap_project_enabled = true
    source_repos              = ["https://github.com/example/workloads.git"]
    cluster_resource_whitelist = [{
      group = "*"
      kind  = "*"
    }]
    namespace_resource_whitelist = [{
      group = "*"
      kind  = "*"
    }]
  }

  assert {
    condition = (
      length(kubernetes_manifest.bootstrap) == 1 &&
      kubernetes_manifest.bootstrap[0].manifest.apiVersion == "argoproj.io/v1alpha1" &&
      kubernetes_manifest.bootstrap[0].manifest.kind == "AppProject" &&
      kubernetes_manifest.bootstrap[0].manifest.metadata.name == "${var.project_name}-bootstrap" &&
      kubernetes_manifest.bootstrap[0].manifest.metadata.namespace == var.argocd_namespace
    )
    error_message = "Enabled mode must create exactly one bootstrap AppProject in the Argo CD namespace."
  }

  assert {
    condition     = jsonencode(kubernetes_manifest.bootstrap[0].manifest.spec.sourceRepos) == jsonencode([var.repo_url])
    error_message = "Bootstrap source repositories must contain only repo_url, independent of workload source_repos."
  }

  assert {
    condition = jsonencode(kubernetes_manifest.bootstrap[0].manifest.spec.destinations) == jsonencode([{
      name      = "in-cluster"
      namespace = var.argocd_namespace
      server    = "https://kubernetes.default.svc"
    }])
    error_message = "Bootstrap must target only the in-cluster Argo CD namespace."
  }

  assert {
    condition = jsonencode(kubernetes_manifest.bootstrap[0].manifest.spec.namespaceResourceWhitelist) == jsonencode([{
      group = "argoproj.io"
      kind  = "Application"
    }])
    error_message = "Bootstrap must allow only argoproj.io Application, never wildcard or other namespaced resources."
  }

  assert {
    condition     = length(kubernetes_manifest.bootstrap[0].manifest.spec.clusterResourceWhitelist) == 0
    error_message = "Bootstrap must not permit any cluster-scoped resources, even when workloads do."
  }

  assert {
    condition     = kubernetes_manifest.app.manifest.spec.project == kubernetes_manifest.bootstrap[0].manifest.metadata.name
    error_message = "The root Application must use the bootstrap project."
  }

  assert {
    condition     = jsonencode(kubernetes_manifest.this.manifest.spec.destinations) == jsonencode([{ name = "in-cluster", namespace = "workloads" }])
    error_message = "Workload destinations must exactly match the supplied destinations."
  }

  assert {
    condition     = alltrue([for destination in kubernetes_manifest.this.manifest.spec.destinations : destination.namespace != var.argocd_namespace])
    error_message = "Workload project must not gain an Argo CD destination."
  }
}
