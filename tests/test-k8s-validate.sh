#!/usr/bin/env bash
# Tests of scripts/k8s-validate.sh. Run it with `tests/test-k8s-validate.sh`. It runs
# the script with kustomize, helm, yq, kubeconform and trivy.
#
# The cases: a test chart renders its one dependency with the values template of its folder, and
# the render adds no repository for it; the render writes each object to its own file; the render
# makes a failed download of a chart or of a repository index again, at most three times; a locked
# chart with two HTTP repositories renders, also a second time with one repository config; an
# unreachable repository stops the render; the render compares each downloaded chart with the
# digest of its repository index, stops at a chart with other bytes, and writes a note for an index
# entry with no digest; kubeconform accepts a CustomResourceDefinition; with a full schema cache
# kubeconform needs no network, a resource with no schema still fails, and the cache folder exists
# before kubeconform starts; a trivy ignore file admits only the findings that it names, on the
# objects that it names; the kube-linter exclusion turns off only the checks that it names; and the
# step promtool checks the rules of each rendered ConfigMap with the label prometheus-rule "true" and
# of each rendered PrometheusRule, and the rule files of PROMTOOL_RULES. The charts and the Kustomize
# root come from tests/fixtures/, and the test writes the other files, so it needs no file of a
# consumer. The cases of a download use python3 as chart repositories on the loopback address.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
validate="$root/scripts/k8s-validate.sh"
fixtures="$root/tests/fixtures"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
ignore="$work/trivyignore.yaml"

failures=0
cases=0

pass() {
  cases=$((cases + 1))
  echo "ok   $1"
}

fail() {
  cases=$((cases + 1))
  failures=$((failures + 1))
  echo "FAIL $1"
  if [ -f "$work/log" ]; then
    sed 's/^/     /' "$work/log" | tail -20
  fi
}

# run WANT NAME COMMAND...: run COMMAND and compare its exit code with WANT.
run() {
  local want="$1" name="$2" got=0
  shift 2
  "$@" >"$work/log" 2>&1 || got=$?
  if [ "$got" -eq "$want" ]; then
    pass "$name"
  else
    fail "$name: exit $got, want $want"
  fi
}

# says NAME TEXT: the output of the last run has the line TEXT.
says() {
  if grep -qF -- "$2" "$work/log"; then
    pass "$1"
  else
    fail "$1: the output has no line $2"
  fi
}

# expect NAME FILE EXPRESSION WANT: the yq expression EXPRESSION on FILE gives the text WANT.
expect() {
  local got
  got="$(yq "$3" "$2" 2>&1)" || true
  if [ "$got" = "$4" ]; then
    pass "$1"
  else
    fail "$1: got $got, want $4"
  fi
}

# The test chart of a values template, with the chart tests/fixtures/charts/example as its
# dependency.
template="$work/helm/demo"
mkdir -p "$template/test-chart/templates"
printf 'host: template.example.com\n' >"$template/values.yaml"
printf '{}\n' >"$template/test-chart/values.yaml"
cat >"$template/test-chart/Chart.yaml" <<EOF
apiVersion: v2
name: test-chart
version: 0.1.0
dependencies:
  - name: example
    version: 0.1.0
    repository: file://$fixtures/charts/example
EOF
out="$work/test-chart"
: >"$work/test-chart-repositories.yaml"
run 0 "a test chart renders" env HELM_REPOSITORY_CONFIG="$work/test-chart-repositories.yaml" \
  HELM_CHARTS="$template/test-chart" RENDERED="$out" "$validate" render
expect "a test chart renders its dependency with the values template, as a release of the dependency" \
  "$out/1-helm-example/ConfigMap-example-example.yaml" '.data.url' 'https://template.example.com/'
expect "the render adds no repository for a dependency with a file repository" \
  "$work/test-chart-repositories.yaml" '.repositories // [] | length' 0

# A test chart with two dependencies has no one name for the values template.
yq -i '.dependencies += [.dependencies[0] | .alias = "second"]' "$template/test-chart/Chart.yaml"
rm -rf "$template/test-chart/Chart.lock" "$template/test-chart/charts"
run 1 "a test chart with two dependencies stops the render" \
  env HELM_CHARTS="$template/test-chart" RENDERED="$work/two" "$validate" render
says "the render names the rule of a test chart" "a test chart needs one dependency and the values template"

out="$work/kustomize"
run 0 "a Kustomize root renders" env KUSTOMIZE_ROOTS="$fixtures/k8s/tests/example/" RENDERED="$out" \
  "$validate" render
expect "the render writes each object to the file <namespace>/<kind>-<name>.yaml" \
  "$out/1-kustomize-example/example/PersistentVolumeClaim-example.yaml" '.kind + "/" + .metadata.name' \
  'PersistentVolumeClaim/example'
files="$(find "$out" -type f -name '*.yaml' | wc -l)"
objects="$(kustomize build "$fixtures/k8s/tests/example" | yq ea '[.] | length')"
if [ "$files" -eq "$objects" ]; then
  pass "the render writes one file for each object"
else
  fail "the render writes one file for each object: $files files, $objects objects"
fi
# A chart with an object in a namespace of its own.
namespaced="$work/namespaced"
mkdir -p "$namespaced/templates"
printf 'apiVersion: v2\nname: namespaced\nversion: 0.1.0\n' >"$namespaced/Chart.yaml"
printf '{}\n' >"$namespaced/values.yaml"
printf 'apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: settings\n  namespace: example-db\n' \
  >"$namespaced/templates/configmap.yaml"
out="$work/namespaced-out"
run 0 "a chart renders" env HELM_CHARTS="$fixtures/charts/example
$namespaced" RENDERED="$out" "$validate" render
expect "the render writes a namespaced object to the folder of its namespace" \
  "$out/2-helm-namespaced/example-db/ConfigMap-settings.yaml" '.metadata.namespace' 'example-db'

# Two objects with one kind, namespace and name would write one file.
twice="$work/twice"
mkdir -p "$twice/templates"
printf 'apiVersion: v2\nname: twice\nversion: 0.1.0\n' >"$twice/Chart.yaml"
printf '{}\n' >"$twice/values.yaml"
for _ in 1 2; do
  printf -- '---\napiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: same\n'
done >"$twice/templates/configmaps.yaml"
run 1 "two objects with one file stop the render" env HELM_CHARTS="$twice" RENDERED="$work/twice-out" "$validate" render
says "the render names the file of the two objects" "more than one object with the file ConfigMap-same.yaml"

# A chart repository on the loopback address serves the charts of its folder STATE/charts. It
# writes the path of each request to its file STATE/requests. Its file STATE/failures-tgz or
# STATE/failures-yaml says how many of the next requests for a file with that suffix, a chart or the
# index, it answers as GitHub answers an expired link of a release asset (#57).
cat >"$work/serve.py" <<'EOF'
import functools
import http.server
import pathlib
import sys

state = pathlib.Path(sys.argv[1])


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        with (state / "requests").open("a") as requests:
            requests.write(self.path + "\n")
        counter = state / ("failures-" + self.path.rsplit(".", 1)[-1])
        failures = int(counter.read_text()) if counter.exists() else 0
        if failures:
            counter.write_text(str(failures - 1))
            self.send_error(618, "jwt:expired")
            return
        super().do_GET()


handler = functools.partial(Handler, directory=str(state / "charts"))
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
(state / "port").write_text(str(server.server_port))
server.serve_forever()
EOF
servers=()
trap 'kill "${servers[@]}" 2>/dev/null || true; rm -rf "$work"' EXIT

# serve NAME CHART...: package each chart folder CHART into the chart repository $work/NAME, write
# its index, start it, and set served to its URL.
serve() {
  local state="$work/$1" chart
  shift
  mkdir -p "$state/charts"
  python3 -I "$work/serve.py" "$state" 2>"$state/log" &
  servers+=("$!")
  for _ in $(seq 100); do
    [ -s "$state/port" ] && break
    sleep 0.1
  done
  served="http://127.0.0.1:$(cat "$state/port")"
  for chart in "$@"; do
    helm package "$chart" --destination "$state/charts" >/dev/null
  done
  helm repo index "$state/charts" --url "$served"
}

# The chart repository of the chart tests/fixtures/charts/example.
serve chart-repository "$fixtures/charts/example"
url="$served"

# parent NAME DEPENDENCY...: write a new chart $work/NAME with one dependency of version 0.1.0 for
# each DEPENDENCY, which is a chart name and a repository URL joined by "@".
parent() {
  local chart="$work/$1" dependency
  shift
  mkdir -p "$chart/templates"
  printf 'apiVersion: v2\nname: %s\nversion: 0.1.0\ndependencies:\n' "$(basename "$chart")" >"$chart/Chart.yaml"
  for dependency in "$@"; do
    printf '  - name: %s\n    version: 0.1.0\n    repository: %s\n' "${dependency%%@*}" "${dependency#*@}" \
      >>"$chart/Chart.yaml"
  done
  printf '{}\n' >"$chart/values.yaml"
}

# helm_env NAME COMMAND...: run COMMAND with the empty Helm folders $work/NAME-helm, so no download
# comes from a cache and no repository of the user changes.
helm_env() {
  local home="$work/$1-helm"
  shift
  env HELM_CACHE_HOME="$home/cache" HELM_CONFIG_HOME="$home/config" HELM_DATA_HOME="$home/data" "$@"
}

# render_chart NAME: render the chart $work/NAME into $work/NAME-out, with the Helm folders of NAME.
render_chart() {
  helm_env "$1" env HELM_CHARTS="$work/$1" RENDERED="$work/$1-out" "$validate" render
}

# download NAME SUFFIX FAILURES [LOCK]: render a new chart NAME, whose one dependency comes from the
# chart repository, which fails the next FAILURES requests for a file with the suffix SUFFIX. LOCK is
# the Chart.lock of the chart, if it has one.
download() {
  parent "$1" "example@$url"
  if [ -n "${4-}" ]; then
    cp "$4" "$work/$1/Chart.lock"
  fi
  printf '0' >"$work/chart-repository/failures-tgz"
  printf '0' >"$work/chart-repository/failures-yaml"
  printf '%s' "$3" >"$work/chart-repository/failures-$2"
  : >"$work/chart-repository/requests"
  render_chart "$1"
}

# downloads NAME WANT: the last download case asked the chart repository for the chart WANT times.
downloads() {
  local got
  got="$(grep -c '\.tgz$' "$work/chart-repository/requests" || true)"
  if [ "$got" -eq "$2" ]; then
    pass "$1"
  else
    fail "$1: $got downloads, want $2"
  fi
}

run 0 "the render makes a failed chart download again" download once tgz 1
says "the render reports the failed attempt" \
  "$work/once: the dependency build failed (attempt 1 of 3), next attempt in 5 s"
downloads "the render downloads the chart two times after one failure" 2
expect "the render has the object of the chart that it downloaded again" \
  "$work/once-out/1-helm-once/ConfigMap-once-example.yaml" '.kind' 'ConfigMap'
says "the render compares the downloaded chart with the digest of its index" \
  "$work/once/charts/example-0.1.0.tgz: OK"

run 1 "the render stops when each chart download fails" download always tgz 99
says "the render shows the status of the failed download" "618 jwt:expired"
says "the render names the chart and the number of attempts" \
  "$work/always: the dependency build failed after 3 attempts"
downloads "the render downloads the chart three times, then stops" 3

# The test charts of a consumer have a Chart.lock, with which helm dependency build downloads from no
# repository that helm repo add did not add. The lock comes from the first render above.
run 0 "the render makes a failed index download of a locked chart again" \
  download locked yaml 1 "$work/once/Chart.lock"
says "the render shows the status of the failed index download" "index.yaml : 618 jwt:expired"
downloads "the render downloads the chart of the locked chart one time" 1

# A locked chart with two dependencies from two HTTP repositories (#66): the second repository holds
# the chart second. helm dependency update writes the Chart.lock with Helm folders of their own,
# and the test then deletes the downloaded charts, so the render downloads each chart again.
mkdir -p "$work/second/templates"
printf 'apiVersion: v2\nname: second\nversion: 0.1.0\n' >"$work/second/Chart.yaml"
printf '{}\n' >"$work/second/values.yaml"
printf 'apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: {{ .Release.Name }}-second\n' \
  >"$work/second/templates/configmap.yaml"
serve second-repository "$work/second"
second_url="$served"
parent pair "example@$url" "second@$second_url"
helm_env pair-lock helm dependency update "$work/pair" >/dev/null
rm -rf "$work/pair/charts"
repositories="$work/pair-helm/config/repositories.yaml"
run 0 "a locked chart with two HTTP repositories renders" render_chart pair
expect "the render has the object of the first repository" \
  "$work/pair-out/1-helm-pair/ConfigMap-pair-example.yaml" '.kind' 'ConfigMap'
expect "the render has the object of the second repository" \
  "$work/pair-out/1-helm-pair/ConfigMap-pair-second.yaml" '.kind' 'ConfigMap'
says "the render compares the chart of the second repository with the digest of its index" \
  "$work/pair/charts/second-0.1.0.tgz: OK"
expect "the render adds each HTTP repository of the chart" "$repositories" \
  '[.repositories[].url] | sort | join(" ")' "$(printf '%s\n' "$url" "$second_url" | LC_ALL=C sort | paste -sd ' ')"
rm -rf "$work/pair/charts"
run 0 "a second render with one repository configuration passes" render_chart pair
expect "the second render keeps one entry for each repository" "$repositories" '.repositories | length' 2

parent unreachable "example@http://localhost:1"
run 1 "an unreachable repository stops the render" render_chart unreachable
says "the render names the URL of the unreachable repository" "http://localhost:1"

# A chart repository whose archive of the chart example has other bytes than the digest of its
# index (#65): after the index, the test packages the chart again with another description. helm
# dependency build does not compare the two.
cp -R "$fixtures/charts/example" "$work/changed"
serve changed-repository "$work/changed"
changed_url="$served"
yq -i '.description = "The chart example with other bytes."' "$work/changed/Chart.yaml"
helm package "$work/changed" --destination "$work/changed-repository/charts" >/dev/null
parent changed-bytes "example@$changed_url"
run 1 "a chart with other bytes than the digest of its index stops the render" render_chart changed-bytes
says "the render names the chart with other bytes" "$work/changed-bytes/charts/example-0.1.0.tgz: FAILED"

yq -i 'del(.entries[][].digest)' "$work/changed-repository/charts/index.yaml"
parent no-digest "example@$changed_url"
run 0 "a chart whose index entry has no digest renders" render_chart no-digest
says "the render writes a note for an index entry with no digest" \
  "$work/no-digest: the index of $changed_url has no digest of example 0.1.0"

# kubeconform finds the schema of a CustomResourceDefinition.
mkdir -p "$work/crd"
cat >"$work/crd/crd.yaml" <<'EOF'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: widgets.example.com
spec:
  group: example.com
  names:
    kind: Widget
    plural: widgets
  scope: Namespaced
  versions:
    - name: v1
      served: true
      storage: true
      schema:
        openAPIV3Schema:
          type: object
EOF
blocked=(NO_PROXY= no_proxy= HTTP_PROXY=http://127.0.0.1:1 HTTPS_PROXY=http://127.0.0.1:1)
run 0 "kubeconform accepts a CustomResourceDefinition" \
  env RENDERED="$work/crd" KUBECONFORM_CACHE="$work/crd-schemas" "$validate" kubeconform
run 0 "kubeconform: a second run with the cache of the first run needs no network" \
  env "${blocked[@]}" RENDERED="$work/crd" KUBECONFORM_CACHE="$work/crd-schemas" "$validate" kubeconform

# The schema cache of kubeconform (#320), with no network: a proxy that refuses each connection blocks
# the schema host. kubeconform names a cached schema by the SHA-256 of its URL. The cache holds one
# schema of each source: a built-in kind, a custom resource and CustomResourceDefinition.
schemas="$work/schemas"
mkdir -p "$schemas" "$work/cached" "$work/tmp"
for path in \
  yannh/kubernetes-json-schema/master/master-standalone-strict/configmap-v1.json \
  datreeio/CRDs-catalog/main/longhorn.io/recurringjob_v1beta2.json \
  yannh/kubernetes-json-schema/master/master/customresourcedefinition-apiextensions-v1.json; do
  name="$(printf 'https://raw.githubusercontent.com/%s' "$path" | sha256sum | cut -d ' ' -f 1)"
  printf '{"type": "object", "required": ["metadata"]}\n' >"$schemas/$name"
done
# manifest FILE API_VERSION KIND: write an object with the name example to the render folder.
manifest() {
  printf 'apiVersion: %s\nkind: %s\nmetadata:\n  name: example\n' "$2" "$3" >"$work/cached/$1.yaml"
}
manifest configmap v1 ConfigMap
manifest recurringjob longhorn.io/v1beta2 RecurringJob
cp "$work/crd/crd.yaml" "$work/cached/crd.yaml"
# cached_step [VARIABLE...]: the step kubeconform on these objects, with the schema host blocked.
cached_step() {
  env "${blocked[@]}" TMPDIR="$work/tmp" RENDERED="$work/cached" "$@" "$validate" kubeconform
}
run 0 "kubeconform: a full cache needs no network" cached_step KUBECONFORM_CACHE="$schemas"
says "kubeconform: each resource has its schema from the cache" "Valid: 3, Invalid: 0, Errors: 0, Skipped: 0"
manifest widget example.com/v1 Widget
run 1 "kubeconform: a schema that the host refuses fails the step" cached_step KUBECONFORM_CACHE="$schemas"
says "kubeconform: the error names the resource of the refused schema" "Widget example failed validation"
says "kubeconform: the other resources stay valid" "Valid: 3, Invalid: 0, Errors: 1, Skipped: 0"

# A host that answers 404 to each schema location: the resource has no schema. A refused connection is
# another error, which also fails with -ignore-missing-schemas. This kubeconform asks the chart
# repository of the first cases, which holds no schema, in place of the schema host.
mkdir -p "$work/no-schema" "$work/no-schema-bin"
mv "$work/cached/widget.yaml" "$work/no-schema/"
cat >"$work/no-schema-bin/kubeconform" <<EOF_KUBECONFORM
#!/usr/bin/env bash
args=("\${@//https:\/\/raw.githubusercontent.com/$url}")
exec "$(command -v kubeconform)" "\${args[@]/#default/$url/default.json}"
EOF_KUBECONFORM
chmod +x "$work/no-schema-bin/kubeconform"
run 1 "kubeconform: a resource with no schema fails" \
  env PATH="$work/no-schema-bin:$PATH" RENDERED="$work/no-schema" KUBECONFORM_CACHE= "$validate" kubeconform
says "kubeconform: the error names the resource with no schema" \
  "Widget example failed validation: could not find schema for Widget"

# The folder of the cache exists before kubeconform starts, because kubeconform stops at a folder that
# does not exist. This kubeconform prints the folder and fails when it does not exist.
mkdir -p "$work/bin"
cat >"$work/bin/kubeconform" <<'EOF_KUBECONFORM'
#!/usr/bin/env bash
while [ "$#" -gt 1 ] && [ "$1" != -cache ]; do
  shift
done
echo "cache folder: ${2-}"
[ -d "${2-}" ]
EOF_KUBECONFORM
chmod +x "$work/bin/kubeconform"
run 0 "kubeconform: the step makes the folder of KUBECONFORM_CACHE before kubeconform starts" \
  cached_step PATH="$work/bin:$PATH" KUBECONFORM_CACHE="$work/new/schemas"
says "kubeconform: the step gives the folder of KUBECONFORM_CACHE to kubeconform" \
  "cache folder: $work/new/schemas"
run 0 "kubeconform: with no KUBECONFORM_CACHE, the cache folder exists before kubeconform starts" \
  cached_step PATH="$work/bin:$PATH" KUBECONFORM_CACHE=
says "kubeconform: with no KUBECONFORM_CACHE, the cache folder is in the work folder of the run" \
  "cache folder: $work/tmp/"

# cluster_role FOLDER NAME RESOURCE: write a ClusterRole NAME that can update RESOURCE to the render
# folder FOLDER, as the render step does.
cluster_role() {
  rm -rf "$work/trivy"
  mkdir -p "$work/trivy/$1"
  {
    printf 'apiVersion: rbac.authorization.k8s.io/v1\nkind: ClusterRole\nmetadata:\n  name: %s\n' "$2"
    if [ "$3" = secrets ]; then
      printf 'rules:\n  - apiGroups: [""]\n    resources: [secrets]\n    verbs: [get, update]\n'
    else
      printf 'rules:\n  - apiGroups: [admissionregistration.k8s.io]\n    resources: [%s]\n    verbs: [update]\n' "$3"
    fi
  } >"$work/trivy/$1/ClusterRole-$2.yaml"
}

trivy_step() {
  env RENDERED="$work/trivy" TRIVY_IGNORE_FILE="$ignore" "$validate" trivy
}

# A trivy ignore file in the form of a consumer: each entry names one finding ID on the file of one
# object of one release, with a statement and an expiry date.
cat >"$ignore" <<'EOF2'
misconfigurations:
  - id: KSV-0041
    paths:
      - "*-helm-demo/ClusterRole-demo-controller.yaml"
    statement: The controller of the test writes Secrets in each namespace.
    expired_at: 2999-12-31
  - id: KSV-0114
    paths:
      - "*-helm-demo/ClusterRole-demo-webhook.yaml"
    statement: The webhook of the test writes its CA bundle into its webhook configurations.
    expired_at: 2999-12-31
EOF2

cluster_role 1-helm-demo demo-controller secrets
run 0 "trivy: the accepted KSV-0041 on ClusterRole demo-controller passes" trivy_step
cluster_role 1-helm-demo demo-webhook validatingwebhookconfigurations
run 0 "trivy: the accepted KSV-0114 on ClusterRole demo-webhook passes" trivy_step
cluster_role 1-helm-demo demo-controller validatingwebhookconfigurations
run 1 "trivy: KSV-0114 on ClusterRole demo-controller fails" trivy_step
cluster_role 1-helm-demo demo-view secrets
run 1 "trivy: KSV-0041 on another ClusterRole of the release fails" trivy_step
cluster_role 1-helm-other demo-controller secrets
run 1 "trivy: KSV-0041 on ClusterRole demo-controller of another release fails" trivy_step
cluster_role 1-helm-demo demo-controller secrets
run 1 "trivy: the findings fail with no ignore file" env RENDERED="$work/trivy" "$validate" trivy
run 1 "trivy: an ignore file that does not exist stops the step" \
  env RENDERED="$work/trivy" TRIVY_IGNORE_FILE="$work/no-file.yaml" "$validate" trivy
says "trivy: the step names the ignore file that does not exist" "$work/no-file.yaml does not exist"

# workload FOLDER KIND NAME: write a workload KIND NAME with no probe to the render folder FOLDER.
workload() {
  rm -rf "$work/kube-linter"
  mkdir -p "$work/kube-linter/$1"
  local extra=""
  if [ "$2" = "StatefulSet" ]; then
    extra="serviceName: $3-headless
  updateStrategy:
    type: RollingUpdate"
  else
    extra="strategy:
    type: RollingUpdate"
  fi
  cat >"$work/kube-linter/$1/$2-$3.yaml" <<EOF
apiVersion: apps/v1
kind: $2
metadata:
  name: $3
spec:
  replicas: 1
  $extra
  selector:
    matchLabels:
      app: $3
  template:
    metadata:
      labels:
        app: $3
    spec:
      serviceAccountName: default
      automountServiceAccountToken: false
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: app
          image: app:1.0.0
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop:
                - ALL
          resources:
            requests:
              cpu: 100m
              memory: 128Mi
            limits:
              memory: 128Mi
          ports:
            - containerPort: 8080
          readinessProbe:
            httpGet:
              path: /ready
              port: 8080
EOF
  cat >"$work/kube-linter/$1/NetworkPolicy-$3.yaml" <<EOF
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: $3
spec:
  podSelector: {}
  policyTypes:
    - Ingress
    - Egress
EOF
}

# kl_step [EXCLUDE]: the step kube-linter, with the check names of EXCLUDE, one on each line.
kl_step() {
  env RENDERED="$work/kube-linter" KUBE_LINTER_EXCLUDE="${1-}" "$validate" kube-linter
}

# The workload has no liveness probe: kube-linter reports it, and the option --exclude of kube-linter
# turns the check off for each object.
workload 1-helm-demo Deployment demo-operator
run 1 "kube-linter: a workload with no liveness probe fails" kl_step
run 0 "kube-linter: an excluded no-liveness-probe passes" kl_step no-liveness-probe
run 0 "kube-linter: each line of the exclusion is one check" \
  kl_step "$(printf 'no-readiness-probe\nno-liveness-probe\n\n')"
run 1 "kube-linter: a check that is not excluded still fails" kl_step no-readiness-probe
run 1 "kube-linter: a name that is no check excludes nothing" kl_step no-such-check

# A floating test chart with version "*" and no Chart.lock resolves the latest upstream chart from
# an HTTP repository, verifies its index digest, renders it, and leaves no Chart.lock behind (#196).
floating="$work/helm/floating-demo"
mkdir -p "$floating/test-chart/templates"
printf 'host: floating.example.com\n' >"$floating/values.yaml"
printf '{}\n' >"$floating/test-chart/values.yaml"
cat >"$floating/test-chart/Chart.yaml" <<EOF
apiVersion: v2
name: test-chart
version: 0.1.0
dependencies:
  - name: example
    version: "*"
    repository: $url
EOF
out_float="$work/floating-out"
: >"$work/floating-repositories.yaml"
run 0 "a floating test chart without Chart.lock renders against the latest HTTP chart" \
  env HELM_REPOSITORY_CONFIG="$work/floating-repositories.yaml" \
  HELM_CHARTS="$floating/test-chart" RENDERED="$out_float" "$validate" render
expect "the floating test chart renders its dependency with the values template" \
  "$out_float/1-helm-example/ConfigMap-example-example.yaml" '.data.url' 'https://floating.example.com/'
if [ ! -f "$floating/test-chart/Chart.lock" ]; then
  pass "the floating test chart leaves no generated Chart.lock in the checkout"
else
  fail "the floating test chart left Chart.lock behind in the checkout"
fi

# Per-chart .kube-linter-exclude scopes exclusions to only that rendered chart folder (#199).
printf '# Upstream chart omits liveness probe\nno-liveness-probe\n\n' >"$work/kube-linter/1-helm-demo/.kube-linter-exclude"
run 0 "kube-linter: per-chart .kube-linter-exclude turns off its check on that chart" kl_step
workload 2-helm-strict Deployment strict-operator
run 1 "kube-linter: per-chart .kube-linter-exclude does not leak to another rendered chart" kl_step
printf 'no-liveness-probe\n' >"$work/kube-linter/2-helm-strict/.kube-linter-exclude"
run 0 "kube-linter: each chart with its own .kube-linter-exclude passes independently" kl_step
run 0 "kubeconform ignores .kube-linter-exclude sidecar files" \
  env RENDERED="$work/kube-linter" "$validate" kubeconform
run 0 "trivy config ignores .kube-linter-exclude sidecar files" \
  env RENDERED="$work/kube-linter" "$validate" trivy
rm -rf "$work/kube-linter/2-helm-strict" "$work/kube-linter/1-helm-demo/.kube-linter-exclude"

# Render copies a chart's .kube-linter-exclude into its rendered directory.
printf '# comment\nno-liveness-probe\n' >"$floating/test-chart/.kube-linter-exclude"
out_excl="$work/excl-out"
run 0 "render copies .kube-linter-exclude from the chart folder" \
  env HELM_REPOSITORY_CONFIG="$work/floating-repositories.yaml" \
  HELM_CHARTS="$floating/test-chart" RENDERED="$out_excl" "$validate" render
if [ -f "$out_excl/1-helm-example/.kube-linter-exclude" ]; then
  pass "rendered folder holds the chart's .kube-linter-exclude file"
else
  fail "rendered folder did not receive .kube-linter-exclude"
fi

# The step promtool checks the rules of each rendered rule ConfigMap and PrometheusRule (#183), with
# PROMTOOL_RULES empty.
good_rule='groups:
  - name: example
    rules:
      - record: job:up:sum
        expr: sum by (job) (up)'
bad_rule='groups:
  - name: example
    rules:
      - record: job:up:sum
        expr: sum by (job) (up'
rules_dir="$work/promtool/1-kustomize-example/example"
mkdir -p "$rules_dir"
# rule_configmap FILE LABEL RULE: a ConfigMap with the label prometheus-rule=LABEL (none when LABEL
# is empty), the key example.yaml with the text RULE, and the key notes.txt with text that is no rule.
rule_configmap() {
  {
    printf 'apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: example-rules\n  namespace: example\n'
    [ -z "$2" ] || printf '  labels:\n    prometheus-rule: "%s"\n' "$2"
    printf 'data:\n  notes.txt: |\n    this text is no rule\n  example.yaml: |\n'
    printf '%s\n' "$3" | sed 's/^/    /'
  } >"$1"
}
# rule_object FILE RULE: a PrometheusRule whose .spec is the text RULE.
rule_object() {
  {
    printf 'apiVersion: monitoring.coreos.com/v1\nkind: PrometheusRule\nmetadata:\n  name: example\n  namespace: example\nspec:\n'
    printf '%s\n' "$2" | sed 's/^/  /'
  } >"$1"
}
promtool_step() { env -u PROMTOOL_RULES RENDERED="$work/promtool" "$validate" promtool; }
configmap="$rules_dir/ConfigMap-example-rules.yaml"
object="$rules_dir/PrometheusRule-example.yaml"
rule_configmap "$configmap" true "$bad_rule"
run 1 "promtool: a malformed rule in a rule ConfigMap stops the step" promtool_step
says "promtool: the output names the rule ConfigMap" "Checking $configmap"
rule_configmap "$configmap" true "$good_rule"
run 0 "promtool: a valid rule in a rule ConfigMap passes" promtool_step
rule_configmap "$configmap" "" "$bad_rule"
run 0 "promtool: a ConfigMap without the label passes, also with a malformed rule" promtool_step
rm "$configmap"
rule_object "$object" "$bad_rule"
run 1 "promtool: a malformed rule in a PrometheusRule stops the step" promtool_step
says "promtool: the output names the PrometheusRule" "Checking $object"
rule_object "$object" "$good_rule"
run 0 "promtool: a valid rule in a PrometheusRule passes" promtool_step
rm "$object"
rule_configmap "$configmap" true "$good_rule"
rule_object "$object" "$bad_rule"
run 1 "promtool: a valid ConfigMap does not hide a malformed PrometheusRule" promtool_step
rm -rf "$work/promtool"
mkdir -p "$work/promtool"
run 0 "promtool: an empty render folder passes" promtool_step
printf '%s\n' "$bad_rule" >"$work/bad.rules.yaml"
run 1 "promtool: a listed malformed rule file stops the step" \
  env PROMTOOL_RULES="$work/bad.rules.yaml" RENDERED="$work/promtool" "$validate" promtool
printf '%s\n' "$good_rule" >"$work/good.rules.yaml"
run 0 "promtool: a listed valid rule file passes" \
  env PROMTOOL_RULES="$work/good.rules.yaml" RENDERED="$work/promtool" "$validate" promtool

echo "$((cases - failures)) of $cases cases passed"
[ "$failures" -eq 0 ]
