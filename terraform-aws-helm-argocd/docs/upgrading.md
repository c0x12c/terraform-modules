# Upgrading terraform-aws-helm-argocd

## 2.3.0

2.3.0 renames the `kubernetes_secret` resources `github_app`, `repository` and
`external_github_oauth` to `kubernetes_secret_v1`. The chart and its values do not change. The
provider cannot `moved` across these types, so for each instance in state, forget the old address
and import the same Secret in the caller's root module. Nothing in the cluster changes.

```hcl
removed {
  from = module.argocd.kubernetes_secret.repository
  lifecycle { destroy = false }
}

import {
  for_each = toset(var.repositories)
  to       = module.argocd.kubernetes_secret_v1.repository[each.key]
  id       = "argocd/argocd-${lower(replace(each.key, "/", "-"))}"
}
```

`github_app[0]` imports as `<argocd_namespace>/<lower(github_app.secret_name)>` and
`external_github_oauth["<org>"]` as `<argocd_namespace>/github-oauth-<org>`. Callers below 1.9.0
must apply 1.9.0 first, because its `moved` block to `kubernetes_secret.github_app[0]` is gone.

## 2.0.0

2.0.0 moves the default chart from `7.8.26` (Argo CD v2.14.10, end of life since 2025-11-04) to
`10.19.1` (Argo CD v3.6.3). Argo CD keeps its state in Application and AppProject resources, so the
controllers can move from 2.14 to 3.6 in one apply, but read every upstream guide on the way first:
[upgrading overview](https://argo-cd.readthedocs.io/en/stable/operator-manual/upgrading/overview/).

### Pinned to the 2.x behaviour

Two chart defaults changed in that range, and the module pins the 2.x behaviour for both:

- `resource_tracking_method` defaults to `label`. Argo CD 3.0 switched to `annotation`. Flip it
  after the upgrade, in its own apply. Live resources do not carry the tracking annotation yet, so
  every application goes OutOfSync on the flip. Applications with auto-sync re-apply every resource
  straight away, which adds the annotation without restarting pods. The others stay OutOfSync until
  someone syncs them; sync them before deleting any resource from Git, because a resource removed
  first never gets the annotation and is left behind instead of pruned.
- `network_policy_enabled` defaults to `false`. Chart 10.0 started creating six NetworkPolicies by
  default.

### What changes on apply

- Every Argo CD pod restarts once. Redis (now 8.x) starts empty, so the controller re-renders every
  application on start; size the controller for that peak. With single replicas the UI and API are
  unavailable while pods roll - set `server.replicas`, `repoServer.replicas`, their `pdb` values and
  a short `lifecycle.preStop` sleep through `extra_values` in an earlier apply to make the upgrade
  rolling.
- The chart adds a headless Service for the application controller and drops the notifications
  controller's ClusterRole and ClusterRoleBinding.
- Redis is pulled from `ecr-public.aws.com`; allow egress to it where egress is restricted.

### Upstream 3.x defaults kept

`update` and `delete` no longer cover an application's sub-resources, logs RBAC is always enforced,
high-churn kinds sit in the default `resource.exclusions`, and the Dex RBAC subject is
`federated_claims.user_id` instead of `sub`. Check `rbac_policies` that name individual users, and
give roles that need logs `logs, get`.

### Controller parameters the chart no longer sets

Chart 9.0.0 removed every default under `configs.params`, so these fall back to the Argo CD v3.6.3
binary defaults:

| Parameter | Chart 7.8.26 | Binary default | Effect |
|---|---|---|---|
| `applicationsetcontroller.policy` | `sync` | `""` | ApplicationSets default to `sync` but may override it per ApplicationSet |
| `controller.self.heal.timeout.seconds` | `5` | `0` | Self-heal retries back off from 2s, by a factor of 3, up to 300s |
| `controller.status.processors` | `20` | `20` | None |
| `controller.operation.processors` | `10` | `10` | None |

Restore any you rely on through `extra_values`:

```yaml
configs:
  params:
    applicationsetcontroller.policy: sync
```

### Check before and after

`scripts/upgrade-preflight.sh` is read-only. Run it before the upgrade, fix every `FAIL`, then run it
again afterwards and compare:

```bash
scripts/upgrade-preflight.sh <kube-context> | tee before.txt
# upgrade
scripts/upgrade-preflight.sh <kube-context> | tee after.txt
diff before.txt after.txt
```

Note the current Helm revision too (`helm history argocd -n argocd`). Do not run `helm get values` on
the release: it prints any OAuth client secret stored inline in `dex.config`.

A rehearsal on a throwaway cluster only finds the problems below if it has two cluster Secrets with
one URL, real AppProjects and a `terraform plan` after the upgrade.

### Known problems

**`InvalidSpecError`, destination not permitted in project.** Argo CD 3.x resolves a destination to a
cluster by URL. When two cluster Secrets share a URL (often `in-cluster` and the hub's own name), a
project destination that has only `name` can stop matching. Give each of those destinations a `server`
before the upgrade. The `argocd-project` submodule does this for its own `in-cluster` destination from
2.2.2; destinations you pass in are your own to fix.

**`terraform plan` or `apply` fails on AppProjects after the upgrade.** The AppProject schema changed,
and any project patched by hand also hits a field manager conflict. Move to submodule 2.2.0 or later,
which forces conflicts. If the plan still fails, take the project out of state and import it again.
Never use `-replace`: deleting an AppProject breaks every Application in it.

```bash
terraform state rm 'module.<project>.kubernetes_manifest.this' 'module.<project>.kubernetes_manifest.app'
```

```hcl
import {
  to = module.<project>.kubernetes_manifest.this
  id = "apiVersion=argoproj.io/v1alpha1,kind=AppProject,namespace=argocd,name=<project>"
}

import {
  to = module.<project>.kubernetes_manifest.app
  id = "apiVersion=argoproj.io/v1alpha1,kind=Application,namespace=argocd,name=<project>"
}
```

**A field removed from Git stays live while the Application shows Synced.** With server-side diff on
and client-side apply, the diff cannot see the removal of a field that the client-side apply owns.
Sync that resource by hand and read the live object to confirm.

**`ServerSideDiff=false` annotations.** Argo CD before 3.2 dropped ignored fields before the
server-side dry run, so ignoring `/data` on a TLS Secret failed with `data[tls.crt]: Required value`.
An opt-out added for that reason can go after the upgrade, one Application at a time. Read why it was
added first: an Application that applies client-side may need it because of the removed-field problem
above, which 3.6.3 still has. Keep the opt-out there.

**Charts that generate a certificate on every render.** Ignore every copy of the CA, not only the
Secret and the admission webhooks. A CRD conversion webhook has its own `caBundle`; when it drifts,
the Application flaps to OutOfSync and conversion fails with `certificate signed by unknown
authority`.

### Rolling out and back

Pin `version = "2.0.0"` exactly while rolling out. Rolling back is pinning `1.10.0` again, as long as
`resource_tracking_method` has not been changed from `label`. Once it is `annotation`, pinning
`1.10.0` puts tracking back on label and every application shows OutOfSync until it is re-applied.
