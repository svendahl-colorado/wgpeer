#!/usr/bin/env bats
# 03-105: the traceability generator itself, run on a small made-up repository.

setup() {
  repo="$BATS_TEST_TMPDIR/repo"
  mkdir -p "$repo/test" "$repo/tools" "$repo/docs"
  cp "$BATS_TEST_DIRNAME/../tools/traceability.sh" "$repo/tools/"
  cat >"$repo/SPEC.md" <<'SPEC'
| ID | Requirement | Priority | Release | Source | Test |
|---|---|---|---|---|---|
| AC-01 | first | must | v1.0.0 | x | x |
| AC-02 | second | should | v1.0.0 | x | x |
SPEC
  cat >"$repo/THREAT-MODEL.md" <<'TM'
| ID | Threat | STRIDE | Controls today | Tests |
|---|---|---|---|---|
| T01 | a threat | I | x | x |
TM
  printf '@test "AC-01, T01: covered" {\n  true\n}\n' >"$repo/test/a.bats"
}

@test "03-105: writes docs/traceability.md with each ID and the tests that name it" {
  run "$repo/tools/traceability.sh"
  [ "$status" -eq 0 ]
  grep -qF '| AC-01 | must | test/a.bats: AC-01, T01: covered |' "$repo/docs/traceability.md"
  grep -qF '| T01 | threat | test/a.bats: AC-01, T01: covered |' "$repo/docs/traceability.md"
}

@test "03-105: a should-AC with no test is listed as none and does not fail" {
  run "$repo/tools/traceability.sh"
  [ "$status" -eq 0 ]
  grep -qF '| AC-02 | should | none |' "$repo/docs/traceability.md"
}

@test "03-105: a must-AC with no test fails and is named" {
  printf '@test "T01: only the threat" {\n  true\n}\n' >"$repo/test/a.bats"
  run "$repo/tools/traceability.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"AC-01 (must) has no test"* ]]
}

@test "03-105: a threat with no test fails and is named" {
  printf '@test "AC-01: only the AC" {\n  true\n}\n' >"$repo/test/a.bats"
  run "$repo/tools/traceability.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"T01 (threat) has no test"* ]]
}

@test "03-105: --check passes when docs/traceability.md is current" {
  "$repo/tools/traceability.sh"
  run "$repo/tools/traceability.sh" --check
  [ "$status" -eq 0 ]
}

@test "03-105: --check fails when docs/traceability.md is out of date" {
  "$repo/tools/traceability.sh"
  printf '@test "AC-01, AC-02, T01: now covers both" {\n  true\n}\n' >"$repo/test/a.bats"
  run "$repo/tools/traceability.sh" --check
  [ "$status" -eq 1 ]
  [[ "$output" == *"docs/traceability.md is out of date"* ]]
}

@test "03-105: a SPEC.md with no AC rows fails" {
  printf '# no table\n' >"$repo/SPEC.md"
  run "$repo/tools/traceability.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no AC rows found in SPEC.md"* ]]
}

@test "03-105: a missing THREAT-MODEL.md stops the script" {
  rm "$repo/THREAT-MODEL.md"
  run "$repo/tools/traceability.sh"
  [ "$status" -eq 2 ]
  [[ "$output" == *"THREAT-MODEL.md not found"* ]]
}

@test "03-105: a priority written Must still needs a test" {
  sed -i 's/| must |/| Must |/' "$repo/SPEC.md"
  printf '@test "T01: only the threat" {\n  true\n}\n' >"$repo/test/a.bats"
  run "$repo/tools/traceability.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"AC-01 (must) has no test"* ]]
}

@test "03-105: an unknown priority fails" {
  sed -i 's/| should |/| maybe |/' "$repo/SPEC.md"
  run "$repo/tools/traceability.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"AC-02 has an unknown priority 'maybe'"* ]]
}
