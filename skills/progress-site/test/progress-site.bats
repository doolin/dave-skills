#!/usr/bin/env bats
# Tests for skills/progress-site: the reference dev server and page,
# copied into a fixture repository the way a project copies them
# (dev -> bin/dev, site/ -> site/), checked, then served on a free
# port and asked for each kind of route.

load ../../../test/test_helper

REPO=""
SERVER_PID=""

fixture_repo() {
  REPO="$TEST_TMPDIR/repo"
  mkdir -p "$REPO/bin" "$REPO/.development" "$REPO/renders" "$REPO/original" "$REPO/docs"
  cp "$SUBJECT_DIR/dev" "$REPO/bin/dev"
  cp -R "$SUBJECT_DIR/site" "$REPO/site"
  cat > "$REPO/.development/site.json" <<'EOF'
{ "title": "Test game", "port": 4799, "roots": ["renders", ".development", "docs"],
  "svgs": [ { "name": "Map", "path": "renders/map.svg" } ],
  "docs": [ { "name": "Notes", "path": "docs/notes.md" } ],
  "links": [ { "name": "Elsewhere", "url": "http://127.0.0.1:1", "start": "`run it`" } ] }
EOF
  cat > "$REPO/.development/progress.json" <<'EOF'
{ "title": "Test game",
  "components": [ { "id": "map", "name": "Map",
                    "items": [ { "name": "Hexes", "status": "done", "evidence": "renders/map.svg" } ] },
                  { "id": "counters", "name": "Counters", "items": [] } ] }
EOF
  printf '# Changelog\n\n- 2026-12-08 — Hexes\n  drawn.\n' > "$REPO/.development/changelog.md"
  printf '# Notes\n\nThe sum $\\sum_i w_i$.\n' > "$REPO/docs/notes.md"
  echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"/>' > "$REPO/renders/map.svg"
  echo 'camera original' > "$REPO/original/photo.md"
}

# Starts bin/dev on a free port; sets PORT once it has said where.
start_server() {
  "$REPO/bin/dev" 0 > "$TEST_TMPDIR/server.out" 2>&1 &
  SERVER_PID=$!
  for _ in $(seq 50); do
    grep -q '^http://' "$TEST_TMPDIR/server.out" && break
    sleep 0.1
  done
  PORT=$(sed -n 's|^http://127\.0\.0\.1:\([0-9]*\).*|\1|p' "$TEST_TMPDIR/server.out")
  [ -n "$PORT" ]
}

status_of() {
  curl -s --path-as-is -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT$1"
}

teardown() {
  if [ -n "$SERVER_PID" ]; then
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
  rm -rf "$TEST_TMPDIR"
}

@test "--check passes a good site.json and progress file" {
  fixture_repo
  run "$REPO/bin/dev" --check
  [ "$status" -eq 0 ]
  assert_output_contains "ok"
}

@test "--check names a status outside the closed set and exits 1" {
  fixture_repo
  sed -i.bak 's/"done"/"finished"/' "$REPO/.development/progress.json"
  run "$REPO/bin/dev" --check
  [ "$status" -eq 1 ]
  assert_output_contains 'status "finished" is not one of done, running, next, review, blocked, planned'
  assert_output_contains "1 fault"
}

@test "--check notes a named file not built yet without failing" {
  fixture_repo
  rm "$REPO/renders/map.svg"
  run "$REPO/bin/dev" --check
  [ "$status" -eq 0 ]
  assert_output_contains "not built: renders/map.svg"
}

@test "refuses an argument it does not know" {
  fixture_repo
  run "$REPO/bin/dev" --nope
  [ "$status" -eq 2 ]
  assert_output_contains "usage"
}

@test "serves the page, its script, and the vendored KaTeX" {
  fixture_repo
  start_server
  [ "$(status_of /)" = 200 ]
  [ "$(status_of /assets/site.js)" = 200 ]
  [ "$(status_of /assets/doc.js)" = 200 ]
  [ "$(status_of /assets/vendor/katex/katex.min.js)" = 200 ]
  [ "$(status_of /assets/vendor/katex/fonts/KaTeX_Main-Regular.woff2)" = 200 ]
}

@test "answers the API: site, progress, changelog, state" {
  fixture_repo
  start_server
  run curl -s "http://127.0.0.1:$PORT/api/site"
  assert_output_contains '"title":"Test game"'
  assert_output_contains '"statuses":["done","running","next","review","blocked","planned"]'
  run curl -s "http://127.0.0.1:$PORT/api/changelog"
  assert_output_contains '"text":"Hexes drawn.","date":"2026-12-08"'
  run curl -s "http://127.0.0.1:$PORT/api/state"
  assert_output_contains '"svg0":'
  assert_output_contains '"doc0":'
}

# A stand-in for Chrome: records its arguments one per line, writes the
# --screenshot file, and prints Chrome's kind of noise plus one line
# that is not noise.
fake_chrome() {
  mkdir -p "$TEST_TMPDIR/fakebin"
  cat > "$TEST_TMPDIR/fakebin/$1" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$(dirname "$0")/args"
for arg in "$@"; do
  case "$arg" in --screenshot=*) out="${arg#--screenshot=}"; printf 'PNG' > "$out" ;; esac
done
echo "[123:456:1223/105800.123456:ERROR:gpu_init.cc(1)] noise" >&2
echo "3 bytes written to file $out" >&2
echo "Trying to load the allocator multiple times. This is *not* supported." >&2
echo "a line worth reading" >&2
EOF
  chmod +x "$TEST_TMPDIR/fakebin/$1"
}

@test "--shot takes a view of the running site with Chrome from PATH" {
  fixture_repo
  start_server
  fake_chrome chromium
  run env PATH="$TEST_TMPDIR/fakebin:$PATH" "$REPO/bin/dev" --shot "http://127.0.0.1:$PORT/#/view/0?print=off" "$REPO/renders/site/a/b.png"
  [ "$status" -eq 0 ]
  [ -f "$REPO/renders/site/a/b.png" ]
  assert_output_contains "$REPO/renders/site/a/b.png"
  assert_output_contains "a line worth reading"
  [[ "$output" != *"noise"* ]]
  [[ "$output" != *"bytes written"* ]]
  [[ "$output" != *"allocator"* ]]
  grep -qx -- '--headless=new' "$TEST_TMPDIR/fakebin/args"
  grep -qx -- '--window-size=1600,1100' "$TEST_TMPDIR/fakebin/args"
  grep -qx -- '--virtual-time-budget=10000' "$TEST_TMPDIR/fakebin/args"
  grep -qx -- "http://127.0.0.1:$PORT/#/view/0?print=off" "$TEST_TMPDIR/fakebin/args"
}

@test "--shot builds the URL from site.json's port for a hash, and takes --size" {
  fixture_repo
  start_server
  sed -i.bak "s/\"port\": 4799/\"port\": $PORT/" "$REPO/.development/site.json"
  fake_chrome my-chrome
  CHROME_PATH="$TEST_TMPDIR/fakebin/my-chrome" run "$REPO/bin/dev" --shot '#/view/0?print=off' "$REPO/renders/shot.png" --size 800x600
  [ "$status" -eq 0 ]
  grep -qx -- "http://127.0.0.1:$PORT/#/view/0?print=off" "$TEST_TMPDIR/fakebin/args"
  grep -qx -- '--window-size=800,600' "$TEST_TMPDIR/fakebin/args"
}

@test "--shot says so and exits 1 when nothing answers, and starts no server" {
  fixture_repo
  fake_chrome chromium
  run env PATH="$TEST_TMPDIR/fakebin:$PATH" "$REPO/bin/dev" --shot '#/view/0' "$REPO/renders/shot.png"
  [ "$status" -eq 1 ]
  assert_output_contains "nothing answers at http://127.0.0.1:4799/#/view/0"
  [ ! -f "$TEST_TMPDIR/fakebin/args" ]
}

@test "--shot refuses a view that is neither a hash nor a local URL, and a bad --size" {
  fixture_repo
  run "$REPO/bin/dev" --shot 'https://example.com/' "$REPO/renders/shot.png"
  [ "$status" -eq 2 ]
  assert_output_contains "VIEW is a hash"
  run "$REPO/bin/dev" --shot '#/view/0' "$REPO/renders/shot.png" --size big
  [ "$status" -eq 2 ]
  assert_output_contains "--size takes WxH"
  run "$REPO/bin/dev" --shot '#/view/0'
  [ "$status" -eq 2 ]
  assert_output_contains "usage"
}

@test "serves a file under a root, and nothing else" {
  fixture_repo
  start_server
  [ "$(status_of /files/renders/map.svg)" = 200 ]
  [ "$(status_of /files/original/photo.md)" = 404 ]
  [ "$(status_of /files/renders/../original/photo.md)" = 404 ]
  [ "$(status_of /files/renders/../bin/dev)" = 404 ]
  [ "$(status_of /assets/vendor/../../.development/site.json)" = 404 ]
}
