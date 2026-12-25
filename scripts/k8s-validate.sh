#!/usr/bin/env bash
# The checks of the reusable workflow .github/workflows/k8s-validate.yml. Each step of the workflow
# runs one step of this script with the tools of the devtools image. A local run gives the same result:
#
#   KUSTOMIZE_ROOTS=tests/fixtures/k8s/tests/example HELM_CHARTS=tests/fixtures/charts/example \
#     PROMTOOL_RULES=tests/fixtures/k8s/components/example/rules/example.rules.yaml \
#     scripts/k8s-validate.sh all
#
# Steps:
#   render         kustomize build of each Kustomize root; helm repo add of each HTTP repository
#                  and helm dependency build (three attempts), sha256sum --check of each downloaded
#                  chart against the digest of its repository index, helm lint --strict and helm
#                  template of each Helm chart, once for each ci/*-values.yaml file of the chart,
#                  else once with the default values.
#                  Each rendered object goes into its own file of the folder RENDERED:
#                  <n>-kustomize-<root>/ or <n>-helm-<release>/, then <namespace>/ when the object
#                  has one, then <kind>-<name>.yaml. Thus each finding names one object, and an entry
#                  of a trivy ignore file can name one object.
#   kubeconform    kubeconform -strict on the rendered manifests, with the CRD schemas of the
#                  datreeio CRDs-catalog and the schema of CustomResourceDefinition. It reads each
#                  schema from the folder KUBECONFORM_CACHE, and downloads only the schemas that the
#                  folder does not hold.
#   kube-linter    kube-linter on the rendered manifests.
#   trivy          trivy config on the rendered manifests (HIGH and CRITICAL findings in the log;
#                  the input TRIVY_SEVERITY selects the severities that fail the step).
#   helm-unittest  helm-unittest on each Helm chart that has a tests/ folder.
#   promtool       promtool check rules on each Prometheus rule file of PROMTOOL_RULES, on the rules of
#                  each rendered ConfigMap with the label prometheus-rule "true" (each .yml or .yaml
#                  data key) and on the rules of each rendered PrometheusRule.
#   all            each step above, in this order.
#
# A chart folder with the name test-chart is the test chart of the values template ../values.yaml
# of an upstream chart (README.md, "k8s-validate.yml"). It has one dependency, the upstream chart.
# The steps render, lint and test it with the values template under the name of the dependency, as
# Helm gives values to a dependency, and as the release with the name of the dependency. Its
# ci/*-values.yaml files come after the values template.
#
# Inputs (environment variables):
#   KUSTOMIZE_ROOTS, HELM_CHARTS, PROMTOOL_RULES  one path on each line, relative to the current
#                                                 folder.
#   KUBE_LINTER_CONFIG      a kube-linter config file. Empty selects the shared .kube-linter.yaml of the
#                           checkout that holds this script.
#   KUBE_LINTER_EXCLUDE     the names of the kube-linter checks to turn off, one on each line, which
#                           kube-linter gets with --exclude. Empty turns off no check.
#   TRIVY_IGNORE_FILE       a trivy ignore file (the YAML form of trivy), which trivy config gets with
#                           --ignorefile. Empty gives no ignore file: the step runs trivy in the work
#                           folder of the run, so trivy reads no default .trivyignore of the caller
#                           root, and the step writes a note when the caller root holds one.
#   TRIVY_SEVERITY          the severities that fail the step trivy: HIGH,CRITICAL (default) or
#                           CRITICAL. Another value stops the step with an error. The log holds each HIGH
#                           and CRITICAL finding with either value.
#   KUBECONFORM_CACHE       the folder that keeps the schemas of kubeconform between runs. The step makes
#                           it. Empty selects a folder that the end of the run deletes.
#   RENDERED                the folder of the rendered manifests. Empty selects a new temporary folder,
#                           which only the steps of one run share.
set -euo pipefail

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
schema_host='https://raw.githubusercontent.com'
# The three sources of the schemas on that host. The standalone schemas of yannh/kubernetes-json-schema,
# the default location of kubeconform, hold no schema of CustomResourceDefinition. The non-standalone
# schemas have it.
builtin_schemas='yannh/kubernetes-json-schema/master/{{.NormalizedKubernetesVersion}}-standalone{{.StrictSuffix}}/{{.ResourceKind}}{{.KindSuffix}}'
crd_schema='yannh/kubernetes-json-schema/master/{{.NormalizedKubernetesVersion}}/{{.ResourceKind}}{{.KindSuffix}}'
crd_schemas='datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}'
# The API groups of Kubernetes (api/discovery/apis.json of kubernetes/kubernetes) but
# apiextensions.k8s.io. kubeconform gives the group v1 to a kind of the core group.
builtin_groups='"v1" "admissionregistration.k8s.io" "apiregistration.k8s.io" "apps" "authentication.k8s.io"
  "authorization.k8s.io" "autoscaling" "batch" "certificates.k8s.io" "coordination.k8s.io"
  "discovery.k8s.io" "events.k8s.io" "flowcontrol.apiserver.k8s.io" "internal.apiserver.k8s.io"
  "lifecycle.k8s.io" "networking.k8s.io" "node.k8s.io" "policy" "rbac.authorization.k8s.io"
  "resource.k8s.io" "scheduling.k8s.io" "storage.k8s.io" "storagemigration.k8s.io"'
# The one URL of the schema of a resource, from its group. The cache of kubeconform keeps no answer
# "404 Not Found", so kubeconform asks the host again in each run for each location that comes before the
# location of the schema. With this location first, a run with a full cache asks for nothing (#320).
schema_location="$schema_host/{{if eq .Group \"apiextensions.k8s.io\"}}$crd_schema\
{{else if eq .Group $builtin_groups}}$builtin_schemas\
{{else}}$crd_schemas{{end}}.json"

# lines TEXT: each line of TEXT that is not empty, with no space at its start or end.
lines() {
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    if [ -n "$line" ]; then
      printf '%s\n' "$line"
    fi
  done <<<"$1"
}

# note MESSAGE: an annotation in GitHub Actions, else a line on stderr.
note() {
  if [ -n "${GITHUB_ACTIONS-}" ]; then
    echo "::notice title=k8s-validate::$1"
  else
    echo "note: $1" >&2
  fi
}

mapfile -t roots < <(lines "${KUSTOMIZE_ROOTS-}")
mapfile -t charts < <(lines "${HELM_CHARTS-}")
mapfile -t rules < <(lines "${PROMTOOL_RULES-}")
kube_linter_config="${KUBE_LINTER_CONFIG:-$source_root/.kube-linter.yaml}"
mapfile -t kube_linter_exclude < <(lines "${KUBE_LINTER_EXCLUDE-}")
trivy_ignore_file="${TRIVY_IGNORE_FILE-}"
trivy_severity="${TRIVY_SEVERITY:-HIGH,CRITICAL}"
work="$(mktemp -d)"
if [ -z "${RENDERED-}" ]; then
  RENDERED="$work/rendered"
fi
trap 'rm -rf "$work"' EXIT

# rendered: true when the render step wrote one or more manifest files.
rendered() {
  [ -n "$(find "$RENDERED" -name '*.yaml' -print -quit 2>/dev/null)" ]
}

# chart_inputs CHART: set release to the release name of the chart CHART, and template to the
# --values arguments of its values template. A test chart (README.md) gets the values template
# ../values.yaml under the name of its one dependency, in a file of the work folder, and the release
# name of the dependency. Another chart gets the release name of its folder and no values template.
chart_inputs() {
  local chart="$1" file
  release="$(basename "$chart")"
  template=()
  if [ "$release" != test-chart ]; then
    return 0
  fi
  if [ "$(yq '.dependencies | length' "$chart/Chart.yaml")" != 1 ] || [ ! -f "$chart/../values.yaml" ]; then
    echo "$chart: a test chart needs one dependency and the values template ../values.yaml" >&2
    exit 1
  fi
  release="$(yq '.dependencies[0].alias // .dependencies[0].name' "$chart/Chart.yaml")"
  file="$(mktemp "$work/values.XXXXXX")"
  NAME="$release" yq '{strenv(NAME): .}' "$chart/../values.yaml" >"$file"
  template=(--values "$file")
}

# write_objects FILE FOLDER: write each object of the manifest FILE (an absolute path) to its own
# file FOLDER/[<namespace>/]<kind>-<name>.yaml. Two objects with one file stop the step.
write_objects() {
  local path='((.metadata.namespace | select(. != null) | . + "/") // "") + .kind + "-" + .metadata.name + ".yaml"'
  local twice
  twice="$(yq ea "[select(. != null) | $path] | .[]" "$1" | sort | uniq -d)"
  if [ -n "$twice" ]; then
    echo "The render has more than one object with the file ${twice//$'\n'/, } in $2" >&2
    exit 1
  fi
  mkdir -p "$2"
  (cd "$2" && yq -s "$path" 'select(. != null)' "$1")
}

# add_repositories CHART: helm repo add of the repository of each dependency of CHART whose
# repository is an HTTP URL, with the name of the dependency. With a Chart.lock, helm dependency build
# stops at a repository that no helm repo add added (#66). The error of a failed add names the URL.
add_repositories() {
  local name repository
  while IFS=$'\t' read -r name repository; do
    if [[ "$repository" =~ ^https?:// ]]; then
      helm repo add "$name" "$repository" --force-update >/dev/null || return 1
    fi
  done < <(yq '.dependencies[] | [.name, .repository // ""] | @tsv' "$1/Chart.yaml")
}

# dependency_build CHART: add_repositories and download the dependencies of CHART, with three
# attempts, 5 s apart. Locked charts (with a committed Chart.lock) run `helm dependency build`.
# Floating charts (no Chart.lock, e.g. an infra test-chart with version "*") run
# `helm dependency update --skip-refresh` so CI validates against the latest upstream chart without
# pinning versions in git. Sets `generated_lock=1` when it wrote a temporary Chart.lock so the
# caller removes it after `check_digests`.
dependency_build() {
  local chart="$1" attempt had_lock=0 deps=0
  generated_lock=0
  [ -f "$chart/Chart.lock" ] && had_lock=1
  deps="$(yq '.dependencies // [] | length' "$chart/Chart.yaml")"
  for attempt in 1 2 3; do
    if [ "$had_lock" -eq 0 ] && [ "$deps" -gt 0 ]; then
      if add_repositories "$chart" && helm dependency update --skip-refresh "$chart"; then
        generated_lock=1
        return 0
      fi
    elif add_repositories "$chart" && helm dependency build "$chart"; then
      return 0
    fi
    if [ "$attempt" -lt 3 ]; then
      note "$chart: the dependency build failed (attempt $attempt of 3), next attempt in 5 s"
      sleep 5
    fi
  done
  echo "$chart: the dependency build failed after 3 attempts" >&2
  exit 1
}

# check_digests CHART: sha256sum --check of each chart that helm dependency build downloaded into
# CHART/charts/ from an HTTP repository, against the digest of its entry in the repository index
# that add_repositories fetched. helm 4.3.2 does not compare a downloaded chart with the digest of
# the index (#65, helm/helm#32686). The entry gives the name of the file, the last part of its first
# URL, as helm writes it. An entry with no digest gets a note. A dependency from a file:// or oci://
# repository has no index, so it gets no check.
check_digests() {
  local chart="$1" cache name version repository entry file digest
  local sums="$work/digests"
  if [ ! -f "$chart/Chart.lock" ]; then
    return 0
  fi
  cache="$(helm env HELM_REPOSITORY_CACHE)"
  : >"$sums"
  while IFS=$'\t' read -r name version repository; do
    if [[ ! "$repository" =~ ^https?:// ]]; then
      continue
    fi
    entry="$(NAME="$name" VERSION="$version" yq \
      '.entries[strenv(NAME)][] | select(.version == strenv(VERSION))
        | [(.urls[0] | sub("[?#].*", "") | split("/") | .[-1]), .digest // ""] | @tsv' \
      "$cache/$name-index.yaml")"
    IFS=$'\t' read -r file digest <<<"$entry"
    if [ -z "$digest" ]; then
      note "$chart: the index of $repository has no digest of $name $version, so the render does not check its bytes"
      continue
    fi
    printf '%s  %s\n' "$digest" "$chart/charts/$file" >>"$sums"
  done < <(yq '.dependencies[] | [.name, .version, .repository] | @tsv' "$chart/Chart.lock")
  if [ -s "$sums" ] && ! sha256sum --check --strict "$sums"; then
    echo "$chart: a downloaded chart does not agree with the digest of its repository index" >&2
    exit 1
  fi
}

render() {
  local n=0 root chart value release
  local -a values args template
  mkdir -p "$RENDERED"
  for root in "${roots[@]}"; do
    n=$((n + 1))
    echo "kustomize build $root"
    kustomize build --enable-helm "$root" >"$work/render.yaml"
    write_objects "$work/render.yaml" "$RENDERED/$n-kustomize-$(basename "$root")"
  done
  for chart in "${charts[@]}"; do
    local generated_lock=0
    dependency_build "$chart"
    check_digests "$chart"
    if [ "$generated_lock" -eq 1 ]; then
      rm -f "$chart/Chart.lock"
    fi
    chart_inputs "$chart"
    mapfile -t values < <(find "$chart/ci" -maxdepth 1 -name '*-values.yaml' 2>/dev/null | sort)
    if [ "${#values[@]}" -eq 0 ]; then
      values=("")
    fi
    for value in "${values[@]}"; do
      n=$((n + 1))
      args=("${template[@]}")
      if [ -n "$value" ]; then
        args+=(--values "$value")
      fi
      echo "helm lint and helm template $chart ${value:-with the default values}"
      helm lint --strict "$chart" "${args[@]}"
      # Argo CD applies the CRDs of a chart and does not apply its test hooks.
      helm template "$release" "$chart" "${args[@]}" --include-crds --skip-tests >"$work/render.yaml"
      write_objects "$work/render.yaml" "$RENDERED/$n-helm-$release"
      if [ -f "$chart/.kube-linter-exclude" ]; then
        cp "$chart/.kube-linter-exclude" "$RENDERED/$n-helm-$release/.kube-linter-exclude"
      fi
    done
  done
  if [ "$n" -eq 0 ]; then
    note "No Kustomize root and no Helm chart, so no manifest was rendered."
  fi
}

# check_kubeconform: kubeconform on the rendered manifests. The locations after schema_location serve a
# built-in kind that it does not find, such as a kind of a new API group. kubeconform stops at a cache
# folder that does not exist.
check_kubeconform() {
  local cache="${KUBECONFORM_CACHE:-$work/kubeconform-cache}"
  if rendered; then
    mkdir -p "$cache"
    kubeconform -strict -summary -cache "$cache" -schema-location "$schema_location" \
      -schema-location default -schema-location "$schema_host/$crd_schema.json" "$RENDERED"
  fi
}

# exclude_lines FILE: non-empty lines of FILE that are not `#` comments, trimmed.
exclude_lines() {
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    if [ -n "$line" ]; then
      printf '%s\n' "$line"
    fi
  done <"$1"
}

check_kube_linter() {
  local -a global_exclude=() strict_targets=() scoped_dirs=() dir_exclude=()
  local name entry dir rc=0
  for name in "${kube_linter_exclude[@]}"; do
    global_exclude+=(--exclude "$name")
  done
  if ! rendered; then
    return 0
  fi
  for entry in "$RENDERED"/*; do
    [ -e "$entry" ] || continue
    if [ -d "$entry" ] && [ -f "$entry/.kube-linter-exclude" ]; then
      scoped_dirs+=("$entry")
    else
      strict_targets+=("$entry")
    fi
  done
  if [ "${#scoped_dirs[@]}" -eq 0 ]; then
    kube-linter lint --config "$kube_linter_config" "${global_exclude[@]}" "$RENDERED"
    return $?
  fi
  if [ "${#strict_targets[@]}" -gt 0 ]; then
    kube-linter lint --config "$kube_linter_config" "${global_exclude[@]}" "${strict_targets[@]}" || rc=1
  fi
  for dir in "${scoped_dirs[@]}"; do
    dir_exclude=("${global_exclude[@]}")
    while IFS= read -r name; do
      dir_exclude+=(--exclude "$name")
    done < <(exclude_lines "$dir/.kube-linter-exclude")
    kube-linter lint --config "$kube_linter_config" "${dir_exclude[@]}" "$dir" || rc=1
  done
  return "$rc"
}

# absolute PATH: the absolute form of the path PATH.
absolute() {
  (cd "$(dirname "$1")" && printf '%s/%s\n' "$(pwd)" "$(basename "$1")")
}

check_trivy() {
  local -a ignore=()
  case "$trivy_severity" in
    HIGH,CRITICAL | CRITICAL) ;;
    *)
      echo "The input TRIVY_SEVERITY '$trivy_severity' is not HIGH,CRITICAL or CRITICAL." >&2
      exit 1
      ;;
  esac
  if [ -n "$trivy_ignore_file" ]; then
    if [ ! -f "$trivy_ignore_file" ]; then
      echo "The trivy ignore file $trivy_ignore_file does not exist." >&2
      exit 1
    fi
    ignore=(--ignorefile "$(absolute "$trivy_ignore_file")")
  elif [ -f .trivyignore ]; then
    note "The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile."
  fi
  if rendered; then
    # trivy reads the default .trivyignore of its working folder, so the step runs it in the work
    # folder of the run, which holds no file of the caller (#46).
    if [ "$trivy_severity" = HIGH,CRITICAL ]; then
      (cd "$work" && trivy config --exit-code 1 --severity HIGH,CRITICAL "${ignore[@]}" "$(absolute "$RENDERED")")
    else
      # The report scan writes each HIGH and CRITICAL finding to the log, and its exit code changes
      # no result. The gate scan decides the step on the selected severities and writes no report.
      (cd "$work" && trivy config --exit-code 0 --severity HIGH,CRITICAL "${ignore[@]}" "$(absolute "$RENDERED")")
      (cd "$work" && trivy config --exit-code 1 --severity "$trivy_severity" --format table \
        --output /dev/null "${ignore[@]}" "$(absolute "$RENDERED")")
    fi
  fi
}

check_helm_unittest() {
  local chart release
  local -a template
  for chart in "${charts[@]}"; do
    if [ -d "$chart/tests" ]; then
      chart_inputs "$chart"
      untt "${template[@]}" "$chart"
    else
      note "$chart has no tests/ folder, so helm unittest did not run on it."
    fi
  done
}

# check_rule_text FILE: promtool check rules on the rule text of standard input, with FILE as the
# name of its source in the output.
check_rule_text() {
  echo "Checking $1"
  promtool check rules
}

# check_promtool: promtool check rules on each file of PROMTOOL_RULES, on each data value with a
# .yml or .yaml key of each rendered ConfigMap with the label prometheus-rule "true" (the keys that
# Prometheus loads), and on the .spec of each rendered PrometheusRule.
check_promtool() {
  local failed=0 file key
  if [ "${#rules[@]}" -gt 0 ]; then
    promtool check rules "${rules[@]}" || failed=1
  fi
  [ -d "$RENDERED" ] || return "$failed"
  while IFS= read -r -d '' file; do
    [ "$(yq '.kind + "/" + (.metadata.labels["prometheus-rule"] // "")' "$file")" = 'ConfigMap/true' ] || continue
    while IFS= read -r key; do
      [ -n "$key" ] || continue
      key="$key" yq '.data[strenv(key)]' "$file" | check_rule_text "$file ($key)" || failed=1
    done < <(yq '.data // {} | keys | .[] | select(test("\\.ya?ml$"))' "$file")
  done < <(find "$RENDERED" -type f -name 'ConfigMap-*.yaml' -print0 | sort -z)
  while IFS= read -r -d '' file; do
    [ "$(yq '.kind' "$file")" = PrometheusRule ] || continue
    yq '.spec' "$file" | check_rule_text "$file" || failed=1
  done < <(find "$RENDERED" -type f -name 'PrometheusRule-*.yaml' -print0 | sort -z)
  return "$failed"
}

if [ "$#" -eq 0 ]; then
  echo "Usage: $0 render|kubeconform|kube-linter|trivy|helm-unittest|promtool|all..." >&2
  exit 2
fi
for step in "$@"; do
  case "$step" in
    render) render ;;
    kubeconform) check_kubeconform ;;
    kube-linter) check_kube_linter ;;
    trivy) check_trivy ;;
    helm-unittest) check_helm_unittest ;;
    promtool) check_promtool ;;
    all)
      render
      check_kubeconform
      check_kube_linter
      check_trivy
      check_helm_unittest
      check_promtool
      ;;
    *)
      echo "Unknown step: $step" >&2
      exit 2
      ;;
  esac
done
