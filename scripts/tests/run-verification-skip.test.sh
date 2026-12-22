#!/bin/bash
set -u

here="$(cd "$(dirname "$0")" && pwd)"
runner="$here/../run-verification.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fails=0

assert_eq() {
  if [ "$2" != "$3" ]; then
    echo "FAIL: $1: expected [$3] got [$2]"
    fails=$((fails + 1))
  else
    echo "ok: $1"
  fi
}

run_config() {
  local dir="$work/$1"
  mkdir -p "$dir"
  cat > "$dir/verification.yaml"
  (cd "$dir" && bash "$runner" verification.yaml > out.txt)
  echo $? > "$dir/rc"
  summary="$(find "$dir/tmp/verification" -name summary.json | head -1)"
}

field() {
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$summary" "$1"
}

run_config skip <<'YAML'
version: 1
stages:
  - name: gated
    command: exit 78
  - name: real
    command: true
YAML
assert_eq "skip: runner exit code" "$(cat "$work/skip/rc")" "0"
assert_eq "skip: overallStatus" "$(field 'd["overallStatus"]')" "passed"
assert_eq "skip: gated status" "$(field 'd["stages"][0]["status"]')" "skipped"
assert_eq "skip: gated reason" "$(field 'd["stages"][0]["skipReason"]')" "requested"
assert_eq "skip: next stage ran" "$(field 'd["stages"][1]["status"]')" "passed"
assert_eq "skip: not halted" "$(field 'd["haltedEarly"]')" "False"
assert_eq "skip: no failures" "$(field 'd["failedStages"]')" "[]"
assert_eq "skip: headline" "$(field 'd["headline"]')" "Passed 1 of 2 stage(s); skipped: gated"

run_config fail <<'YAML'
version: 1
stages:
  - name: gated
    command: exit 78
  - name: broken
    command: exit 3
  - name: after
    command: true
YAML
assert_eq "fail: runner exit code" "$(cat "$work/fail/rc")" "1"
assert_eq "fail: failedStages" "$(field 'd["failedStages"]')" "['broken']"
assert_eq "fail: halted" "$(field 'd["haltedEarly"]')" "True"
assert_eq "fail: requested skip reason" "$(field 'd["stages"][0]["skipReason"]')" "requested"
assert_eq "fail: halted skip reason" "$(field 'd["stages"][2]["skipReason"]')" "halted"
assert_eq "fail: headline" "$(field 'd["headline"]')" "Failed at broken: exit code 3; skipped: gated,after"

run_config plain <<'YAML'
version: 1
stages:
  - name: one
    command: true
YAML
assert_eq "plain: headline" "$(field 'd["headline"]')" "All 1 stage(s) passed"

exit "$fails"
