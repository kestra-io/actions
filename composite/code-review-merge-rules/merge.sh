#!/usr/bin/env bash
# Merge the repository .opencodereview/rule.json with the organization rules into one OCR rule file.
# Used by the action (see action.yml) and locally: run it from the repository to review, then pass the printed path
# to OCR, e.g. `ocr review --from main --rule "$(path/to/merge.sh)"` or `ocr delegate rule --rule "$(...)" <files>`.
set -euo pipefail

ORGANIZATION_DIR="${ORGANIZATION_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/.opencodereview}"
cd "$(git rev-parse --show-toplevel)"
RUNNER_TEMP="${RUNNER_TEMP:-$(mktemp -d)}"

# resolve <rule.json> <root> <output>: the rule file with each file reference replaced by its content.
resolve() {
  local file="$1" root entry ref path
  root=$(realpath "$2")
  : > "$RUNNER_TEMP/entries.jsonl"
  while IFS= read -r entry; do
    ref=$(jq -r '.rule // "" | select(test("^[^ \n]+\\.(md|txt|markdown)$"; "i"))' <<< "$entry")
    if [ -n "$ref" ]; then
      path=$(realpath -m "$root/$ref")
      if [ "${ref#/}" != "$ref" ] || [ "${path#"$root"/}" = "$path" ] || [ ! -f "$path" ]; then
        echo "::error::Rule file '$ref' of $file is missing or outside $root"
        exit 1
      fi
      entry=$(jq -c --rawfile text "$path" '.rule = ($text | rtrimstr("\n"))' <<< "$entry")
    fi
    echo "$entry" >> "$RUNNER_TEMP/entries.jsonl"
  done < <(jq -c '.rules[]?' "$file")
  jq -s --slurpfile source "$file" '{include: ($source[0].include // []), exclude: ($source[0].exclude // []), rules: .}' \
    "$RUNNER_TEMP/entries.jsonl" > "$3"
}

repository_rule=.opencodereview/rule.json
organization_rule="$ORGANIZATION_DIR/rule.json"
# kestra-io/actions reviews itself with its own organization rules: do not join them twice.
if [ ! -f "$repository_rule" ] || [ "$(realpath "$repository_rule")" = "$(realpath "$organization_rule")" ]; then
  echo '{}' > "$RUNNER_TEMP/repository-source.json"
else
  cp "$repository_rule" "$RUNNER_TEMP/repository-source.json"
fi

resolve "$RUNNER_TEMP/repository-source.json" . "$RUNNER_TEMP/repository-rule.json"
resolve "$organization_rule" "$ORGANIZATION_DIR/.." "$RUNNER_TEMP/organization-rule.json"

jq -s '
  def join_same_path:
    reduce .[] as $entry ([];
      if ($entry.rule // "") == "" and ($entry.merge_system_rule // false | not) then .
      else (map(.path) | index($entry.path)) as $i
        | if $i == null then . + [$entry]
          else .[$i].rule = ([.[$i].rule, $entry.rule] | map(select(. != "")) | join("\n\n"))
            | .[$i].merge_system_rule = ((.[$i].merge_system_rule // false) or ($entry.merge_system_rule // false))
          end
      end);
  {
    include: ((.[0].include // []) + (.[1].include // []) | unique),
    exclude: ((.[0].exclude // []) + (.[1].exclude // []) | unique),
    rules: ((.[0].rules // []) + (.[1].rules // []) | join_same_path)
  }' "$RUNNER_TEMP/repository-rule.json" "$RUNNER_TEMP/organization-rule.json" > "$RUNNER_TEMP/rule.json"

echo "$RUNNER_TEMP/rule.json"
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  echo "rule-file=$RUNNER_TEMP/rule.json" >> "$GITHUB_OUTPUT"
fi
