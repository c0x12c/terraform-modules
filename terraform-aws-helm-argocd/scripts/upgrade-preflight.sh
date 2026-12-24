#!/usr/bin/env bash
# Read-only checks to run before and after an Argo CD upgrade. Needs kubectl and jq.
# Usage: upgrade-preflight.sh <kube-context> [argocd-namespace]
# Exits 1 when a check fails, 2 when the cluster cannot be read.
set -euo pipefail

CONTEXT=${1:?usage: upgrade-preflight.sh <kube-context> [argocd-namespace]}
NAMESPACE=${2:-argocd}
FAILED=0

get() { kubectl --context "$CONTEXT" --namespace "$NAMESPACE" --request-timeout=60s get "$@"; }
fail() { echo "FAIL  $1"; FAILED=1; }

# Only the name and server URL leave this pipe; cluster Secrets also hold credentials.
clusters=$(get secrets -l argocd.argoproj.io/secret-type=cluster -o json |
  jq -c '[.items[] | {name: (.data.name // "" | @base64d), server: (.data.server // "" | @base64d | rtrimstr("/"))}]') || exit 2
projects=$(get appprojects.argoproj.io -o json |
  jq -c '[.items[] | {name: .metadata.name, destinations: (.spec.destinations // [])}]') || exit 2
apps=$(get applications.argoproj.io -o json | jq -c '[.items[] | {
    name: .metadata.name,
    sync: (.status.sync.status // "Unknown"),
    health: (.status.health.status // "Unknown"),
    conditions: [.status.conditions[]?.type],
    compare: (.metadata.annotations["argocd.argoproj.io/compare-options"] // "")
  }]') || exit 2
tracking=$(get configmap argocd-cm -o json | jq -r '.data["application.resourceTrackingMethod"] // "unset"') || exit 2

echo "== Checks"
shared=$(jq -c 'group_by(.server) | map(select(length > 1) | {server: .[0].server, names: map(.name)})' <<<"$clusters")
name_only=$(jq -r --argjson shared "$shared" '
  ($shared | map(.names[])) as $names
  | .[] | .name as $project | .destinations[]
  | ("^" + ((.name // "") | gsub("[.]"; "\\.") | gsub("[*]"; ".*")) + "$") as $pattern
  | select((.server // "") == "" and any($names[]; test($pattern)))
  | "      project \($project): destination \(.name)/\(.namespace // "*") has no server"' <<<"$projects" | sort -u)
if [ -n "$name_only" ]; then
  fail "destinations matched only by name, on a cluster URL that several cluster Secrets share"
  echo "$name_only"
else
  echo "ok    no name-only destination points at a shared cluster URL"
fi

echo "== Review by hand"
echo "note  application.resourceTrackingMethod is $tracking (Argo CD 3.0 defaults to annotation; this module pins label)"
jq -r '.[] | "note  cluster Secrets \(.names | join(", ")) share \(.server)"' <<<"$shared"
jq -r '.[] | select(.compare | test("ServerSideDiff=false")) | "note  \(.name) opts out of server-side diff"' <<<"$apps" | sort

echo "== Baseline"
jq -r 'group_by(.sync)[] | "sync       \(.[0].sync) \(length)"' <<<"$apps"
jq -r 'group_by(.health)[] | "health     \(.[0].health) \(length)"' <<<"$apps"
jq -r '.[] | .name as $n | .conditions[] | "condition  \(.) \($n)"' <<<"$apps" | sort -u

exit "$FAILED"
