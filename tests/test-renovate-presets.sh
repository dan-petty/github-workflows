#!/usr/bin/env bash
# Tests of the Renovate preset renovate/base.json and renovate/k8s.json, which read each file with jq.
# Run it from the repository root: tests/test-renovate-presets.sh. Each case checks a relation
# between the rules of the presets: which rule gives the topic of a title, which rule gives a file the
# prefix of the vulnerability rule, which rule or manager leaves a file to another owner, and what a
# pattern of a custom manager captures from a line. No case compares a setting to its value.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failures=0
cases=0

# Each manager names a repository in its own form, and the title takes that name. Each form of
# dan-petty/infra and of dan-petty/github-workflows gets a topic that starts with the short name of
# its repository, so that the title stays within the 72 characters of the title check (a summary of
# about 60 after the prefix). The last rule that sets a topic and can match the form gives the
# topic: a rule with no matchPackageNames can match each name.
# topic_case REPOSITORY: each form of the name of dan-petty/REPOSITORY gets a topic that starts with
# dan-petty/REPOSITORY.
topic_case() {
  cases=$((cases + 1))
  if jq -e --arg repo "dan-petty/$1" '
    .packageRules as $rules
    | [range(0; $rules | length) | select($rules[.].commitMessageTopic != null)] as $topics
    | all($repo, "github.com/\($repo)", "https://github.com/\($repo)", "https://github.com/\($repo).git";
        . as $name
        | [$topics[] as $i | $rules[$i]
          | select(.matchPackageNames == null or any(.matchPackageNames[];
              . as $p | if startswith("/") then ($name | test($p[1:-1])) else . == $name end))
          | $i] as $matches
        | ($matches | length) > 0
          and ($rules[$matches | max].commitMessageTopic | startswith($repo)))
  ' "$root/renovate/base.json" >/dev/null 2>&1; then
    echo "ok   renovate/base.json: each form of the name dan-petty/$1 gets the topic dan-petty/$1"
  else
    echo "FAIL renovate/base.json: a form of the name dan-petty/$1 keeps its own name in the title"
    failures=$((failures + 1))
  fi
}
topic_case infra
topic_case github-workflows

# Renovate gives each setting to the last rule that matches. A package that a rule groups by name, such
# as a tool that has a pin of the datasource docker, leaves the group of the Docker pins only when its
# rule comes after the group rule of the datasource docker. The indexes come from the file.
cases=$((cases + 1))
if jq -e '
  .packageRules as $rules
  | ([range(0; $rules | length) | select($rules[.].groupName != null and ($rules[.].matchDatasources // []) == ["docker"])] | max) as $docker
  | [range(0; $rules | length) | select($rules[.].groupName != null and $rules[.].matchPackageNames != null)] as $packages
  | $docker != null and ($packages | length) > 0 and all($packages[]; . > $docker)
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: each rule that groups a package comes after the group of the docker pins"
else
  echo "FAIL renovate/base.json: a rule that groups a package comes before the group of the docker pins"
  failures=$((failures + 1))
fi

# The copier update of the repository template gets the topic dan-petty/github-workflows template,
# so that its title differs from the update of a caller of the same release.
cases=$((cases + 1))
if jq -e '
  .packageRules as $rules
  | [range(0; $rules | length) | select($rules[.].commitMessageTopic != null)
    | select(($rules[.].matchManagers // ["copier"]) | index("copier") != null)
    | select($rules[.].matchPackageNames == null or any($rules[.].matchPackageNames[];
        . as $p | startswith("/") and ("https://github.com/dan-petty/github-workflows.git" | test($p[1:-1]))))]
  | length > 0 and $rules[max].commitMessageTopic == "dan-petty/github-workflows template"
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: the copier update gets the topic dan-petty/github-workflows template"
else
  echo "FAIL renovate/base.json: the copier update has no topic of its own"
  failures=$((failures + 1))
fi

# The copier update runs `copier update` on a clean branch. In the group infra, the other managers
# change files of the branch first, and copier stops ("Destination repository is dirty", #216).
# So each rule of renovate/k8s.json that sets the group infra leaves the copier manager out.
cases=$((cases + 1))
if jq -e '
  [.packageRules[] | select(.groupName == "infra")] as $groups
  | ($groups | length) > 0 and all($groups[]; (.matchManagers // []) | index("!copier") != null)
' "$root/renovate/k8s.json" >/dev/null 2>&1; then
  echo "ok   renovate/k8s.json: the group infra leaves the copier update out"
else
  echo "FAIL renovate/k8s.json: the group infra takes the copier update"
  failures=$((failures + 1))
fi

# A digest or tag bump of an image under k8s/bases/ is a chore(deps) commit, and the Releases table of
# README.md gives a chore commit no release of its own (#417). So a consumer that pins a release tag
# waits for another fix or feat commit to take the new image. A package rule of renovate/k8s.json gives
# each update of a file under k8s/bases/ the prefix of the vulnerability rule of renovate/base.json, so
# release-please gives the merge the next patch version. The case reads the last rule that sets a prefix
# and matches a file of k8s/bases/, as Renovate gives a setting to the last rule that matches.
cases=$((cases + 1))
if jq -e --slurpfile base "$root/renovate/base.json" '
  .packageRules as $rules
  | [range(0; $rules | length)
    | select($rules[.].commitMessagePrefix != null)
    | select(any(($rules[.].matchFileNames // [])[];
        . as $p | "k8s/bases/cloudflared/kustomization.yaml" | test($p | gsub("\\*\\*"; ".*"))))] as $matches
  | ($matches | length) > 0
    and $rules[$matches | max].commitMessagePrefix == $base[0].vulnerabilityAlerts.commitMessagePrefix
' "$root/renovate/k8s.json" >/dev/null 2>&1; then
  echo "ok   renovate/k8s.json: a base image update takes the fix prefix of the vulnerability rule"
else
  echo "FAIL renovate/k8s.json: a base image update takes the fix prefix of the vulnerability rule"
  failures=$((failures + 1))
fi

# The custom manager of renovate/k8s.json reads the PostgreSQL image of a CloudNativePG Cluster
# (spec.imageName). An image that carries a digest (image:tag@sha256:...) must give the digest as
# currentDigest, so that Renovate reads the pin that the file holds and does not plan a new pin
# (dan-petty/homelab#838). The case runs the pattern on a line with a digest, on a line without a
# digest, and on a deeper field that the pattern must leave alone.
cases=$((cases + 1))
digest="sha256:$(printf 'a%.0s' {1..64})"
if jq -e --arg digest "$digest" '
  [.customManagers[].matchStrings[] | select(contains("imageName"))] as $patterns
  | ($patterns | length) == 1
  | . and ($patterns[0] as $pattern
    | ("\n  imageName: ghcr.io/cloudnative-pg/postgresql:17.5@" + $digest + "\n" | capture($pattern)) as $pinned
    | ("\n  imageName: ghcr.io/cloudnative-pg/postgresql:17.5\n" | capture($pattern)) as $plain
    | $pinned.depName == "ghcr.io/cloudnative-pg/postgresql"
      and $pinned.currentValue == "17.5"
      and $pinned.currentDigest == $digest
      and $plain.currentValue == "17.5"
      and $plain.currentDigest == null
      and ([("\n    imageName: postgres:17\n" | capture($pattern))] | length) == 0)
' "$root/renovate/k8s.json" >/dev/null 2>&1; then
  echo "ok   renovate/k8s.json: the imageName pattern captures the digest of a pinned image"
else
  echo "FAIL renovate/k8s.json: the imageName pattern leaves the digest of a pinned image out of currentDigest"
  failures=$((failures + 1))
fi

# A major version of PostgreSQL needs a plan: CloudNativePG runs pg_upgrade, and a backup from before the
# upgrade cannot restore a point in time after it. So the last rule that decides about an approval and
# matches a major of the database image asks for one, and a minor update still merges itself.
cases=$((cases + 1))
if jq -e '
  def approval($type): [.packageRules[]
    | select(.dependencyDashboardApproval != null)
    | select(any((.matchPackageNames // ["*"])[]; . == "*" or . == "ghcr.io/cloudnative-pg/postgresql"))
    | select((.matchUpdateTypes // [$type]) | index($type) != null)] | last | .dependencyDashboardApproval // false;
  approval("major") == true and approval("minor") == false and approval("digest") == false
' "$root/renovate/k8s.json" >/dev/null 2>&1; then
  echo "ok   renovate/k8s.json: a major of the PostgreSQL image waits for an approval"
else
  echo "FAIL renovate/k8s.json: a major of the PostgreSQL image merges itself"
  failures=$((failures + 1))
fi

# The repository template of dan-petty/github-workflows renders callers of the workflows of this
# repository, and the copier update moves their pins with the other files of the template. So a rule
# of base.json turns off the github-actions manager for the pin of dan-petty/github-workflows in each
# of these files: each pin has one owner. Two owners make the copier update conflict (#225, #344). The
# rule names no other file, because nobody would then move the pin of that file. The list comes from
# the template: each workflow file that calls a workflow of this repository.
callers="$(cd "$root/templates/repository" &&
  grep -lE '^ *uses: dan-petty/github-workflows/' .github/workflows/* |
  sed 's/\.jinja$//' | jq -Rnc '[inputs] | sort')"
cases=$((cases + 1))
if jq -e --argjson callers "$callers" '
  any(.packageRules[]; .enabled == false
    and ((.matchManagers // []) | index("github-actions") != null)
    and ((.matchPackageNames // []) | index("dan-petty/github-workflows") != null)
    and ($callers | length) > 0 and ((.matchFileNames // []) | sort) == $callers)
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: Renovate leaves each caller of the template to the copier update"
else
  echo "FAIL renovate/base.json: no rule leaves exactly the callers of the template to the copier update: $callers"
  failures=$((failures + 1))
fi

# The workflows and the template left infra (#217): a newer release of infra has neither. So a rule
# of base.json turns off the github-actions manager and the copier manager for each form of the
# name of infra, in each file, with no other condition.
cases=$((cases + 1))
if jq -e '
  any(.packageRules[]; . as $rule | .enabled == false
    and ((.matchManagers // []) | sort) == ["copier", "github-actions"]
    and (keys - ["description", "enabled", "matchManagers", "matchPackageNames"] == [])
    and all("dan-petty/infra", "https://github.com/dan-petty/infra.git";
      . as $name | any($rule.matchPackageNames[]?; . as $p | startswith("/") and ($name | test($p[1:-1])))))
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: Renovate leaves each caller and each template render of infra alone"
else
  echo "FAIL renovate/base.json: Renovate moves a caller or a template render of infra"
  failures=$((failures + 1))
fi

# The docker datasource gives an image the topic "<name> Docker tag". A long name of Docker Hub
# (otel/opentelemetry-collector-contrib) then makes a summary of more than 60 characters, so the title can pass the 72 characters of the
# title check, and the commit subject of a pull request with one commit is checked too (#239). The topic
# comes from the last rule that matches a name of the docker datasource and sets a topic. A rule with
# a matchManagers cannot decide for an image of each manager, so only the rules with no manager count.
# docker_topic CONFIG; NAME: the topic of that rule, or null.
# shellcheck disable=SC2016  # jq variables, not shell variables
docker_topic='
  def docker_topic($cfg; $name):
    $cfg.packageRules as $rules
    | [range(0; $rules | length) | select($rules[.].commitMessageTopic != null)
      | select(($rules[.].matchManagers // []) == [])
      | select(($rules[.].matchDatasources // ["docker"]) | index("docker") != null)
      | select($rules[.].matchPackageNames == null or any($rules[.].matchPackageNames[];
          . as $p | if startswith("/") then ($name | test($p[1:-1])) else . == $name end))] as $matches
    | if ($matches | length) > 0 then $rules[$matches | max].commitMessageTopic else null end;
'

# An image of Docker Hub has no host, so its topic is its full name with no "Docker tag" words.
# The summary of a tag update then fits in 60 characters: "update <name> to v0.166.0".
cases=$((cases + 1))
if jq -e "$docker_topic"'
  . as $cfg | all("otel/opentelemetry-collector-contrib", "searxng/searxng", "postgres";
    . as $name | docker_topic($cfg; $name) as $topic
    | $topic != null
      and ($topic | contains("Docker") | not)
      and ($topic | startswith("{{{depName}}}")))
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: the Docker Hub image topic is the full image name"
else
  echo "FAIL renovate/base.json: a Docker Hub image topic is not the full image name"
  failures=$((failures + 1))
fi

cases=$((cases + 1))
if jq -e "$docker_topic"'
  . as $cfg | all("otel/opentelemetry-collector-contrib", "searxng/searxng", "postgres";
    . as $name | docker_topic($cfg; $name) as $topic
    | $topic != null
      and (("update \($name) to v0.166.0" | length) <= 60))
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: the Docker Hub image title fits 60 characters"
else
  echo "FAIL renovate/base.json: a Docker Hub image title passes 60 characters"
  failures=$((failures + 1))
fi

# The rule of a Docker Hub image must not match an image with a registry host: for such an image,
# the last rule that sets a topic is not the full-name topic.
cases=$((cases + 1))
if jq -e "$docker_topic"'
  . as $cfg | all("ghcr.io/cloudnative-pg/postgresql", "docker.io/searxng/searxng", "quay.io/example/app/service";
    docker_topic($cfg; .) as $topic
    | $topic != null and $topic != "{{{depName}}}")
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: the Docker Hub rule does not match a registry host"
else
  echo "FAIL renovate/base.json: the Docker Hub rule matches an image with a registry host"
  failures=$((failures + 1))
fi

# An image with a registry host keeps the two-part topic and the word "Docker tag" (the rule above
# for a Docker Hub image must not match it).
cases=$((cases + 1))
if jq -e "$docker_topic"'
  . as $cfg | all("ghcr.io/cloudnative-pg/postgresql", "docker.io/searxng/searxng", "quay.io/example/app/service";
    docker_topic($cfg; .) as $topic
    | $topic != null and ($topic | contains("Docker tag")) and ($topic | contains("replace")))
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: a registry-host image keeps the two-part topic"
else
  echo "FAIL renovate/base.json: a registry-host image lost the two-part topic"
  failures=$((failures + 1))
fi

# The title of an update is "chore(deps): update <topic> to <version>", and the title check refuses a
# title of more than 72 characters. The case takes the topic of the last rule that matches an update
# and fills in its name, as Renovate does: replace 'PATTERN' '$N' or '' and the word of a digest. An
# update with no rule keeps the longer topic of Renovate ("pre-commit hook ...", "Terraform ...").
# title_case MANAGER DATASOURCE DEP_TYPE UPDATE_TYPE NAME VERSION: the title of that update fits.
# shellcheck disable=SC2016  # jq variables, not shell variables
title_of='
  def any_of($list; $value): $list == null or any($list[];
    . as $p | if startswith("/") then ($value | test($p[1:-1])) else . == $value or . == "*" end);
  def fill($name; $type):
    (if contains("{{{replace ") then
      capture("^(?<head>.*)\\{\\{\\{replace \u0027(?<from>[^\u0027]*)\u0027 \u0027(?<to>[^\u0027]*)\u0027 depName\\}\\}\\}(?<tail>.*)$") as $r
      | $r.head
        + (if $r.to == "" then ($name | sub($r.from; ""))
          else ($name | [match($r.from).captures[].string][($r.to[1:] | tonumber) - 1]) end)
        + $r.tail
    else sub("\\{\\{\\{depName\\}\\}\\}"; $name) end)
    | if contains("{{#if ") then
      capture("^(?<head>.*)\\{\\{#if \\(equals updateType \u0027digest\u0027\\)\\}\\}(?<digest>.*)\\{\\{else\\}\\}(?<tag>.*)\\{\\{/if\\}\\}$") as $r
      | $r.head + (if $type == "digest" then $r.digest else $r.tag end)
    else . end;
  [.packageRules[] | select(.commitMessageTopic != null)
    | select(any_of(.matchManagers; $manager) and any_of(.matchDatasources; $source)
      and any_of(.matchDepTypes; $kind) and any_of(.matchPackageNames; $name) and any_of(.matchDepNames; $name))]
  | if length == 0 then "no rule gives a topic"
    else (last.commitMessageTopic | fill($name; $type)) as $topic | "chore(deps): update \($topic) to \($version)" end
'
title_case() {
  cases=$((cases + 1))
  local title
  title="$(jq -r --arg manager "$1" --arg source "$2" --arg kind "$3" --arg type "$4" --arg name "$5" \
    --arg version "$6" "$title_of" "$root/renovate/base.json")" || title="no title"
  if [[ "$title" == "chore(deps): update "* && "${#title}" -le 72 ]]; then
    echo "ok   renovate/base.json: the title of $5 fits the title check: $title"
  else
    echo "FAIL renovate/base.json: the title of $5 does not fit the title check: $title"
    failures=$((failures + 1))
  fi
}
title_case kustomize docker "" digest ghcr.io/example/my-web-site.com/event-stream 1234567
title_case kustomize docker "" minor ghcr.io/example/my-web-site.com/event-stream v1.24.3
title_case pre-commit github-tags repository minor commitizen-tools/commitizen v4.21.1
title_case github-actions github-tags action minor suzuki-shunsuke/github-action-renovate-config-validator v2.10.0
title_case github-actions docker container digest ghcr.io/example-organization-with-a-long-name/my-web-site.com/app 1234567
title_case terraform terraform-module module major terraform-google-modules/kubernetes-engine/google v48
title_case terraform terraform-module module minor Azure/avm-res-containerservice-managedcluster/azurerm v0.10.0

# A devcontainer.json holds an image and features. Only a feature has the word feature in its title.
cases=$((cases + 1))
image_title="$(jq -r --arg manager devcontainer --arg source docker --arg kind image --arg type major \
  --arg name mcr.microsoft.com/devcontainers/python --arg version v3 "$title_of" "$root/renovate/base.json")"
feature_title="$(jq -r --arg manager devcontainer --arg source docker --arg kind feature --arg type major \
  --arg name ghcr.io/devcontainers/features/docker-in-docker --arg version v4 "$title_of" "$root/renovate/base.json")"
if [[ "$image_title" != *" feature "* && "$feature_title" == *" feature docker-in-docker "* ]]; then
  echo "ok   renovate/base.json: only a feature of a dev container has the word feature in its title"
else
  echo "FAIL renovate/base.json: the image of a dev container has the title: $image_title"
  failures=$((failures + 1))
fi

# A repository can pin one release of dan-petty/github-workflows two times: in a caller of a workflow
# and as the source of a pre-commit hook. Both updates have the same title, so they come in one pull
# request: the last rule that sets a group and matches is the same for both managers.
cases=$((cases + 1))
if jq -e '
  .packageRules as $rules
  | [("github-actions", "pre-commit") as $manager
    | [range(0; $rules | length)
      | select($rules[.].groupName != null)
      | select(($rules[.].matchManagers // [$manager]) | index($manager) != null)
      | select(($rules[.].matchDatasources // ["github-tags"]) | index("github-tags") != null)
      | select(($rules[.].matchPackageNames // ["dan-petty/github-workflows"]) | index("dan-petty/github-workflows") != null)]
    | max] as $groups
  | $groups[0] != null and $groups[0] == $groups[1]
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: the callers and the hooks of one github-workflows release move in one pull request"
else
  echo "FAIL renovate/base.json: the callers and the hooks of one github-workflows release move in two pull requests"
  failures=$((failures + 1))
fi

# devtools makes several releases a day, and each dev container pins one of its stack images. A group
# branch takes the schedule of its first update, so a schedule holds for an image only when the same
# rule gives the image its group. So for a stack image, in a devcontainer.json and in a Dockerfile,
# the last rule that sets a group and the last rule that sets a schedule are one rule, and no other
# package can join the group: each name that the rule matches is a stack image of devtools. The rule
# has no other condition and does not turn the updates off. The image of the CI jobs, devtools itself,
# gets no schedule from this preset.
# shellcheck disable=SC2016  # jq variables, not shell variables
cases=$((cases + 1))
if jq -e '
  def names($name): any(.matchPackageNames[]?;
    if startswith("/") then . as $p | $name | test($p[1:-1])
    elif . == "*" then true
    elif endswith("/*") then . as $p | $name | startswith($p[:-1]) and (ltrimstr($p[:-1]) | contains("/") | not)
    else . == $name end) or .matchPackageNames == null;
  .packageRules as $rules
  | def last_rule($manager; $name; $key):
      [range(0; $rules | length) as $i | $rules[$i]
        | select(.[$key] != null)
        | select((.matchManagers // [$manager]) | index($manager) != null)
        | select((.matchDatasources // ["docker"]) | index("docker") != null)
        | select((.matchDepTypes // ["image"]) | index("image") != null)
        | select(names($name)) | $i] | max;
  all(("devcontainer", "dockerfile") as $manager
      | ("base", "fullstack", "rust") as $stack | [$manager, "ghcr.io/dan-petty/devtools/\($stack)"];
      last_rule(.[0]; .[1]; "schedule") as $weekly
      | $weekly != null
        and $weekly == last_rule(.[0]; .[1]; "groupName")
        and all($rules[$weekly].matchPackageNames[]; startswith("ghcr.io/dan-petty/devtools/"))
        and ($rules[$weekly] | .enabled != false and (keys | map(select(startswith("match"))) == ["matchPackageNames"])))
  and last_rule("github-actions"; "ghcr.io/dan-petty/devtools"; "schedule") == null
' "$root/renovate/base.json" >/dev/null; then
  echo "ok   renovate/base.json: the stack images of devtools wait for their schedule on a branch of their own"
else
  echo "FAIL renovate/base.json: a stack image of devtools has no schedule or shares its branch"
  failures=$((failures + 1))
fi

# The terraform manager reads the versions of hashicorp/terraform for required_version, but the
# repositories run OpenTofu (#373). So a rule of base.json turns off the terraform manager for the
# dependency type required_version, in each file, with no other condition. The root
# tf/github/dan-petty pins the version of OpenTofu of the CI image, and each lower bound of
# tf/modules and tf/examples stays at or below that pin, so the bound names an OpenTofu release.
cases=$((cases + 1))
if jq -e '
  any(.packageRules[]; .enabled == false
    and ((.matchManagers // []) | index("terraform") != null)
    and ((.matchDepTypes // []) | index("required_version") != null)
    and (keys - ["description", "enabled", "matchManagers", "matchDepTypes"] == []))
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: Renovate leaves required_version to the version of OpenTofu"
else
  echo "FAIL renovate/base.json: Renovate raises required_version with the versions of hashicorp/terraform"
  failures=$((failures + 1))
fi

# A Kustomize base or component under k8s/ can leave its Deployment image untagged and set the
# tag and digest in images: of kustomization.yaml. Without a tag filter, pinDigests on kubernetes
# pins :latest digests onto those untagged Deployment lines (#421). So every rule of
# renovate/k8s.json that enables pinDigests for kubernetes must restrict matchCurrentValue to
# non-empty tags, and every Deployment whose kustomization.yaml sets images: keeps its image field
# untagged and unpinned.
cases=$((cases + 1))
if jq -e '
  [.packageRules[]
    | select(.pinDigests == true and ((.matchManagers // []) | index("kubernetes") != null))] as $rules
  | ($rules | length) > 0
    and all($rules[]; (.matchCurrentValue // null) as $m
      | ($m | if type == "array" then . else [$m] end) as $patterns
      | ($patterns | length) > 0
        and any($patterns[]; type == "string" and startswith("/") and (. as $p | "1.25" | test($p[1:-1])))
        and all($patterns[]; type == "string" and startswith("/") and (. as $p | "" | test($p[1:-1]) | not)))
' "$root/renovate/k8s.json" >/dev/null 2>&1; then
  echo "ok   renovate/k8s.json: pinDigests on kubernetes matches tagged images and skips untagged ones"
else
  echo "FAIL renovate/k8s.json: pinDigests on kubernetes can match untagged images"
  failures=$((failures + 1))
fi

# Every Renovate update enables GitHub native auto-merge with squash merge so pull requests merge
# as soon as the required checks of the main ruleset pass, without waiting for a later Renovate run
# or a Dependency Dashboard approval gate. The one gate is in k8s.json: a major version of the
# PostgreSQL image (above).
cases=$((cases + 1))
if jq -e '
  .automerge == true
  and .automergeType == "pr"
  and .automergeStrategy == "squash"
  and .platformAutomerge == true
  and .vulnerabilityAlerts.automerge == true
  and .vulnerabilityAlerts.automergeType == "pr"
  and .vulnerabilityAlerts.automergeStrategy == "squash"
  and .vulnerabilityAlerts.platformAutomerge == true
  and any(.packageRules[];
    (.matchPackageNames // []) == ["*"]
    and .automerge == true
    and .automergeType == "pr"
    and .automergeStrategy == "squash"
    and .platformAutomerge == true)
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: every update enables GitHub native squash auto-merge"
else
  echo "FAIL renovate/base.json: platformAutomerge or squash strategy is not enabled across all scopes"
  failures=$((failures + 1))
fi

cases=$((cases + 1))
if jq -e '
  all(.packageRules[]; (.dependencyDashboardApproval // false) == false and .automerge != false)
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: no package rule disables automerge or gates on Dependency Dashboard approval"
else
  echo "FAIL renovate/base.json: a package rule disables automerge or requires Dependency Dashboard approval"
  failures=$((failures + 1))
fi

# A Python update that uv cannot lock opens no pull request: the rule of a manager with a lock file
# sets prCreation to status-success, so Renovate opens the pull request only when the status
# renovate/artifacts is green. A branch has no other status, because the CI of a repository runs on
# pull_request. So the file reports that status on each branch (statusCheckWhen.artifactError is
# always) and each rule with status-success counts it as a pass (internalChecksAsSuccess is true).
# Without both, a good update never opens.
cases=$((cases + 1))
if jq -e '
  [.packageRules[] | select(.prCreation == "status-success")] as $holds
  | ($holds | length) > 0
    and .statusCheckWhen.artifactError == "always"
    and all($holds[]; .internalChecksAsSuccess == true)
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: a rule that holds a pull request until a status is green counts that status"
else
  echo "FAIL renovate/base.json: a rule that holds a pull request has no green status to wait for"
  failures=$((failures + 1))
fi

# Renovate opens the pull request of a held branch only in a run that does not push to the branch. With
# automerge, the default of rebaseWhen pushes each branch again after each commit on main. In a
# repository with many commits a green update then never opens, and its branch keeps one of the slots of
# prConcurrentLimit. So each rule with status-success sets a rebaseWhen that leaves such a branch alone.
cases=$((cases + 1))
if jq -e '
  [.packageRules[] | select(.prCreation == "status-success")] as $holds
  | ($holds | length) > 0
    and all($holds[]; .rebaseWhen as $when | ["conflicted", "never"] | index($when) != null)
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: a rule that holds a pull request leaves the branch alone when main moves"
else
  echo "FAIL renovate/base.json: a rule that holds a pull request pushes the branch again when main moves"
  failures=$((failures + 1))
fi

# An open pull request must follow main, so that a red one gets new checks after a fault of main ends
# (dan-petty/infra#306). A rule that leaves a held branch alone sets keepUpdatedLabel to a label that
# the preset gives each pull request. A held branch has no pull request, so it has no label.
cases=$((cases + 1))
if jq -e '
  .labels as $labels
  | [.packageRules[] | select(.rebaseWhen == "conflicted" or .rebaseWhen == "never")] as $still
  | ($still | length) > 0
    and all($still[]; .keepUpdatedLabel as $label | $labels | index($label) != null)
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: an open pull request follows main, also when its rule leaves a held branch alone"
else
  echo "FAIL renovate/base.json: an open pull request stays red after a fault of main ends"
  failures=$((failures + 1))
fi

# A group is one branch, so one update that uv cannot lock holds each other update of its group. The
# group of the Python minor and patch updates leaves out each manager that a rule holds with
# status-success, so each of its updates has its own branch and opens when it locks.
cases=$((cases + 1))
if jq -e '
  [.packageRules[] | select(.prCreation == "status-success") | .matchManagers[]] as $held
  | [.packageRules[] | select(.groupName == "python dependencies")] as $groups
  | ($held | length) > 0 and ($groups | length) > 0
    and all($groups[]; . as $g | all($held[]; . as $m | ($g.matchManagers // []) | index("!" + $m) != null))
' "$root/renovate/base.json" >/dev/null 2>&1; then
  echo "ok   renovate/base.json: the Python group leaves out each manager that holds a pull request"
else
  echo "FAIL renovate/base.json: the Python group takes a manager that holds a pull request"
  failures=$((failures + 1))
fi

echo "$((cases - failures)) of $cases cases passed"
[ "$failures" -eq 0 ]
