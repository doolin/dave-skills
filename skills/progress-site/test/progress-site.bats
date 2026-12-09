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

@test "serves a file under a root, and nothing else" {
  fixture_repo
  start_server
  [ "$(status_of /files/renders/map.svg)" = 200 ]
  [ "$(status_of /files/original/photo.md)" = 404 ]
  [ "$(status_of /files/renders/../original/photo.md)" = 404 ]
  [ "$(status_of /files/renders/../bin/dev)" = 404 ]
  [ "$(status_of /assets/vendor/../../.development/site.json)" = 404 ]
}
