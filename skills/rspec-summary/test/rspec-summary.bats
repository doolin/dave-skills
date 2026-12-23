#!/usr/bin/env bats
# Tests for skills/rspec-summary/rspec-summary.rb — the full-run digest.
# Every test feeds a synthetic rspec log; --run is never exercised
# against a real suite.

load ../../../test/test_helper

script() {
  echo "$SUBJECT_DIR/rspec-summary.rb"
}

# Tests that cd into $TEST_TMPDIR leave it before it is removed, so the
# next test's shells do not start in a deleted directory.
teardown() {
  cd /
  rm -rf "$TEST_TMPDIR"
}

write_log() {
  cat > "$TEST_TMPDIR/rspec.log" <<'EOF'
Randomized with seed 4242

Failures:

  1) Thing does stuff
     Failure/Error: expect(1).to eq(2)

Finished in 12.3 seconds (files took 1.9 seconds to load)
3361 examples, 24 failures, 81 pending

Failed examples:

rspec ./spec/e2e/page_cancel_spec.rb:12 # cancel
rspec ./spec/e2e/page_cancel_spec.rb:30 # cancel again
rspec ./spec/e2e/project_board_spec.rb:8 # board
rspec ./spec/models/page_spec.rb:44 # page

Coverage report generated for RSpec to coverage/index.html
Line coverage: 5625 / 5625 (100.00%)
Branch coverage: 1397 / 1397 (100.00%)
EOF
}

@test "--help exits 0 with usage" {
  run "$(script)" --help
  [ "$status" -eq 0 ]
  assert_output_contains "Usage: rspec-summary.rb"
}

@test "unknown option exits 10" {
  run "$(script)" --bogus
  [ "$status" -eq 10 ]
  assert_output_contains "unknown option"
}

@test "two positional args exits 10" {
  run "$(script)" a.log b.log
  [ "$status" -eq 10 ]
}

@test "missing log exits 11 with a hint" {
  run "$(script)" "$TEST_TMPDIR/absent.log"
  [ "$status" -eq 11 ]
  assert_output_contains "no log at"
}

@test "log without a summary line exits 11" {
  echo "Randomized with seed 1" > "$TEST_TMPDIR/partial.log"
  run "$(script)" "$TEST_TMPDIR/partial.log"
  [ "$status" -eq 11 ]
  assert_output_contains "no rspec summary line"
}

@test "prints tally, both coverage lines, and failures by directory" {
  write_log
  run "$(script)" "$TEST_TMPDIR/rspec.log"
  [ "$status" -eq 0 ]
  assert_output_contains "3361 examples, 24 failures, 81 pending"
  assert_output_contains "Line coverage: 5625 / 5625 (100.00%)"
  assert_output_contains "Branch coverage: 1397 / 1397 (100.00%)"
  assert_output_contains "   3  spec/e2e"
  assert_output_contains "   1  spec/models"
}

@test "directories sorted by failure count, then name" {
  write_log
  run "$(script)" "$TEST_TMPDIR/rspec.log"
  e2e_line=$(echo "$output" | grep -n 'spec/e2e' | cut -d: -f1)
  models_line=$(echo "$output" | grep -n 'spec/models' | cut -d: -f1)
  [ "$e2e_line" -lt "$models_line" ]
}

@test "--files adds per-file counts" {
  write_log
  run "$(script)" --files "$TEST_TMPDIR/rspec.log"
  [ "$status" -eq 0 ]
  assert_output_contains "Failures by file:"
  assert_output_contains "   2  spec/e2e/page_cancel_spec.rb"
}

@test "without --files the per-file section is absent" {
  write_log
  run "$(script)" "$TEST_TMPDIR/rspec.log"
  [[ "$output" != *"Failures by file:"* ]]
}

@test "reads SimpleCov 0.22's coverage lines as it reads 1.x's" {
  cat > "$TEST_TMPDIR/old.log" <<'EOF'
Finished in 1.0 seconds
12 examples, 0 failures
Coverage report generated for RSpec to /repo/coverage. 10 / 10 LOC (100.0%) covered.
Line Coverage: 100.0% (10 / 10)
Branch Coverage: 50.0% (1 / 2)
EOF
  run "$(script)" "$TEST_TMPDIR/old.log"
  [ "$status" -eq 0 ]
  assert_output_contains "Line Coverage: 100.0% (10 / 10)"
  assert_output_contains "Branch Coverage: 50.0% (1 / 2)"
}

@test "a floor breach is not mistaken for a coverage total, in either format" {
  cat > "$TEST_TMPDIR/breach.log" <<'EOF'
12 examples, 0 failures
Line Coverage: 98.4% (61 / 62)
Line coverage (98.40%) is below the expected minimum coverage (100.00%).
EOF
  run "$(script)" "$TEST_TMPDIR/breach.log"
  [ "$status" -eq 0 ]
  [ "$(echo "$output" | grep -c '^Line ')" -eq 1 ]
  assert_output_contains "FLOOR: Line coverage (98.40%) is below"
}

@test "coverage floor breach is surfaced as FLOOR" {
  write_log
  echo "Line coverage (98.40%) is below the expected minimum coverage (100.00%)." >> "$TEST_TMPDIR/rspec.log"
  run "$(script)" "$TEST_TMPDIR/rspec.log"
  assert_output_contains "FLOOR: Line coverage (98.40%) is below"
}

@test "SimpleCov abort is surfaced as ABORTED" {
  write_log
  echo "Stopped processing SimpleCov as a previous error not related to SimpleCov has been detected" >> "$TEST_TMPDIR/rspec.log"
  run "$(script)" "$TEST_TMPDIR/rspec.log"
  assert_output_contains "ABORTED: Stopped processing SimpleCov"
}

# --run against a stub `bundle` on PATH: proves the log is written,
# the stale resultset is cleared, the summary is printed, and the
# suite's exit status is mirrored.
stub_bundle() {
  mkdir -p "$TEST_TMPDIR/bin"
  cat > "$TEST_TMPDIR/bin/bundle" <<'EOF'
#!/usr/bin/env bash
echo "Finished in 0.1 seconds"
echo "2 examples, 1 failure"
echo "rspec ./spec/e2e/x_spec.rb:1 # x"
echo "Line coverage: 1 / 2 (50.00%)"
echo "Branch coverage: 0 / 1 (0.00%)"
exit 1
EOF
  chmod +x "$TEST_TMPDIR/bin/bundle"
}

@test "--run writes the log, clears the resultset, summarizes, mirrors exit 1" {
  stub_bundle
  mkdir -p "$TEST_TMPDIR/coverage"
  echo '{}' > "$TEST_TMPDIR/coverage/.resultset.json"
  cd "$TEST_TMPDIR"
  PATH="$TEST_TMPDIR/bin:$PATH" run "$(script)" --run
  [ "$status" -eq 1 ]
  [ -f "$TEST_TMPDIR/tmp/rspec-full.log" ]
  [ ! -f "$TEST_TMPDIR/coverage/.resultset.json" ]
  assert_output_contains "2 examples, 1 failure"
  assert_output_contains "   1  spec/e2e"
  assert_output_contains "rspec exit: 1"
}

# --coverage against a fixture resultset in a fixture repo: two
# entries, as parallel runs leave them. "RSpec-2" is the newer; it
# misses line 3 and an else arm of lib/thing.rb that "RSpec-1" ran.
write_resultset() {
  mkdir -p "$TEST_TMPDIR/coverage" "$TEST_TMPDIR/lib/deep"
  printf 'a\nb\nc\nd\n' > "$TEST_TMPDIR/lib/thing.rb"
  printf 'a\n' > "$TEST_TMPDIR/lib/deep/whole.rb"
  printf 'a\n' > "$TEST_TMPDIR/lib/unloaded.rb"
  cat > "$TEST_TMPDIR/coverage/.resultset.json" <<EOF
{
  "RSpec-1": { "timestamp": 1798000000, "coverage": {
    "$TEST_TMPDIR/lib/thing.rb": { "lines": [1, null, 1, 1],
      "branches": { "[:if, 0, 3, 4, 3, 20]": { "[:then, 1, 3, 10, 3, 12]": 1, "[:else, 2, 3, 15, 3, 20]": 1 } } },
    "$TEST_TMPDIR/lib/deep/whole.rb": { "lines": [1], "branches": {} } } },
  "RSpec-2": { "timestamp": 1798000600, "coverage": {
    "$TEST_TMPDIR/lib/thing.rb": { "lines": [1, null, 0, 0],
      "branches": { "[:if, 0, 3, 4, 3, 20]": { "[:then, 1, 3, 10, 3, 12]": 2, "[:else, 2, 3, 15, 3, 20]": 0 } } },
    "/elsewhere/checkout/lib/deep/whole.rb": { "lines": [3], "branches": {} } } }
}
EOF
}

@test "--coverage reads the newest entry and names it with its timestamp" {
  write_resultset
  cd "$TEST_TMPDIR"
  run "$(script)" --coverage lib/thing.rb
  [ "$status" -eq 1 ]
  assert_output_contains 'newest of 2 entries: "RSpec-2" ('
  [[ "$output" != *'"RSpec-1"'* ]]
  assert_output_contains "lib/thing.rb"
  assert_output_contains "lines     1 / 3 (33.33%)"
  assert_output_contains "branches  1 / 2 (50.00%)"
  assert_output_contains "uncovered lines: 3-4"
  assert_output_contains "uncovered branches: 3 if/else"
}

@test "--coverage --all-entries sums every entry" {
  write_resultset
  cd "$TEST_TMPDIR"
  run "$(script)" --coverage --all-entries lib/thing.rb
  [ "$status" -eq 0 ]
  assert_output_contains '2 of 2 merged entries: "RSpec-1" ('
  assert_output_contains "lines     3 / 3 (100.00%)"
  assert_output_contains "branches  2 / 2 (100.00%)"
  [[ "$output" != *"uncovered"* ]]
}

@test "--coverage exits 0 when every file is at 100%, matching a key from another checkout" {
  write_resultset
  cd "$TEST_TMPDIR"
  run "$(script)" --coverage lib/deep/whole.rb
  [ "$status" -eq 0 ]
  assert_output_contains "lines     1 / 1 (100.00%)"
  assert_output_contains "branches  0 / 0 (100.00%)"
}

@test "--coverage takes a directory as every .rb under it, and an absolute path" {
  write_resultset
  cd "$TEST_TMPDIR"
  run "$(script)" --coverage "$TEST_TMPDIR/lib"
  [ "$status" -eq 1 ]
  assert_output_contains "lib/deep/whole.rb"
  assert_output_contains "lib/thing.rb"
  assert_output_contains "lib/unloaded.rb"
  assert_output_contains "not in the resultset"
}

@test "--resultset reads another path" {
  write_resultset
  mv "$TEST_TMPDIR/coverage/.resultset.json" "$TEST_TMPDIR/other.json"
  cd "$TEST_TMPDIR"
  run "$(script)" --coverage --resultset other.json lib/deep/whole.rb
  [ "$status" -eq 0 ]
  assert_output_contains "other.json: newest of 2 entries"
}

@test "--coverage reads SimpleCov 0.17's bare lines array" {
  mkdir -p "$TEST_TMPDIR/coverage" "$TEST_TMPDIR/lib"
  printf 'a\nb\n' > "$TEST_TMPDIR/lib/old.rb"
  echo "{\"RSpec\":{\"timestamp\":1,\"coverage\":{\"$TEST_TMPDIR/lib/old.rb\":[1,0]}}}" > "$TEST_TMPDIR/coverage/.resultset.json"
  cd "$TEST_TMPDIR"
  run "$(script)" --coverage lib/old.rb
  [ "$status" -eq 1 ]
  assert_output_contains "lines     1 / 2 (50.00%)"
  assert_output_contains "uncovered lines: 2"
}

@test "--coverage with no FILE, an unknown option, or a FILE that names nothing exits 10" {
  write_resultset
  cd "$TEST_TMPDIR"
  run "$(script)" --coverage
  [ "$status" -eq 10 ]
  run "$(script)" --coverage --files lib/thing.rb
  [ "$status" -eq 10 ]
  run "$(script)" --coverage lib/absent.rb
  [ "$status" -eq 10 ]
  assert_output_contains "no file at lib/absent.rb"
  run "$(script)" --coverage --resultset
  [ "$status" -eq 10 ]
}

@test "--resultset or --all-entries without --coverage exits 10" {
  run "$(script)" --all-entries
  [ "$status" -eq 10 ]
  run "$(script)" --resultset x.json
  [ "$status" -eq 10 ]
}

@test "--coverage with no resultset, or one that does not parse, exits 11" {
  mkdir -p "$TEST_TMPDIR/lib"
  printf 'a\n' > "$TEST_TMPDIR/lib/a.rb"
  cd "$TEST_TMPDIR"
  run "$(script)" --coverage lib/a.rb
  [ "$status" -eq 11 ]
  assert_output_contains "no resultset at coverage/.resultset.json"
  echo '{' > "$TEST_TMPDIR/bad.json"
  run "$(script)" --coverage --resultset bad.json lib/a.rb
  [ "$status" -eq 11 ]
  assert_output_contains "does not parse"
}

@test "a green log prints no failure section" {
  cat > "$TEST_TMPDIR/green.log" <<'EOF'
Finished in 1.0 seconds
12 examples, 0 failures
Line coverage: 10 / 10 (100.00%)
Branch coverage: 2 / 2 (100.00%)
EOF
  run "$(script)" "$TEST_TMPDIR/green.log"
  [ "$status" -eq 0 ]
  assert_output_contains "12 examples, 0 failures"
  [[ "$output" != *"Failures by"* ]]
}
