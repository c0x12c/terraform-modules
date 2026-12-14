mock_provider "kubernetes" {}

# kubernetes_manifest plans null attributes as unknown, so any null in a manifest is a permanent diff.

variables {
  cluster_name        = "test"
  project_name        = "workloads"
  description         = "Test workloads"
  github_organization = "example"
  repo_url            = "https://github.com/example/bootstrap.git"
  destinations = [{
    name      = "in-cluster"
    namespace = "*"
  }]
}

run "unset_attributes_are_omitted" {
  command = plan

  assert {
    condition     = !contains(keys(kubernetes_manifest.this.manifest.spec.destinations[0]), "server")
    error_message = "An unset destination server must be omitted, not sent as null."
  }

  assert {
    condition     = !contains(keys(kubernetes_manifest.app.manifest.spec), "syncPolicy")
    error_message = "A default sync_policy must omit syncPolicy: kubernetes_manifest sends an empty object as null, which the Application CRD rejects."
  }
}

run "set_sync_policy_fields_are_kept" {
  command = plan

  variables {
    sync_policy = {
      automated   = { prune = true }
      syncOptions = ["CreateNamespace=true"]
    }
  }

  assert {
    condition     = jsonencode(kubernetes_manifest.app.manifest.spec.syncPolicy) == jsonencode({ automated = { prune = true }, syncOptions = ["CreateNamespace=true"] })
    error_message = "Set sync_policy fields must pass through and unset nested fields must be omitted."
  }
}
