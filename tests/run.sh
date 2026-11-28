#!/usr/bin/env bash
# Offline tests: run the mod's code against mock game objects, headless, no headset and no game needed.
#   tests/run.sh /path/to/Godot_v4.1.1-stable_linux.x86_64            # all suites
#   tests/run.sh /path/to/godot two_hand_stolen_items self_aim_mouth   # only these suites
#   JOBS=2 tests/run.sh /path/to/godot                                 # (iteration 41) run 2 suites at a time
# A suite passes when its result lines (the ones that start with a capital letter and a digit, e.g. "S3 ...") equal tests/expected/<suite>.txt
# (object ids like #123 are ignored). Every suite runs in its own copy of tests/project with its own user folder
# (app_userdata/vr_mod_tests_<suite>), so suites can run side by side without sharing a settings file.
# KEEP_OUT=<folder> keeps each suite's full output there.
GODOT=${1:?usage: tests/run.sh /path/to/godot [suite ...]}
shift
HERE=$(cd "$(dirname "$0")" && pwd)
MOD="$HERE/../vr_boot.gd"
JOBS=${JOBS:-1}
SUITES=("$@")
if [ ${#SUITES[@]} -eq 0 ]; then
  for f in "$HERE"/suites/*.gd; do SUITES+=("$(basename "$f" .gd)"); done
fi
TMP=$(mktemp -d)
run_one() {
  local s=$1
  local proj="$TMP/proj_$s"
  mkdir -p "$proj"
  sed "s#config/name=\"vr_mod_tests\"#config/name=\"vr_mod_tests_$s\"#" "$HERE/project/project.godot" > "$proj/project.godot"
  for base in "$HOME/.local/share/godot" "$HOME/Library/Application Support/Godot" "$APPDATA/Godot"; do
    rm -f "$base/app_userdata/vr_mod_tests_$s/vr_mod/vr_tutorial.cfg" "$base/app_userdata/vr_mod_tests_$s/vr_mod/vr_settings.cfg" "$base/app_userdata/vr_mod_tests_$s/vr_mod/vr_grips.cfg" 2>/dev/null
  done
  sed "s#@MOD@#$MOD#g;s#@MOCKS@#$HERE/mocks#g" "$HERE/suites/$s.gd" > "$TMP/$s.gd"
  timeout 60 "$GODOT" --headless --path "$proj" -s "$TMP/$s.gd" > "$TMP/$s.out" 2>&1
  grep -E '^[A-Z][0-9a-z]* ' "$TMP/$s.out" | sed -E 's/#-?[0-9]+//g' > "$TMP/$s.res"
  local errs; errs=$(grep -c 'SCRIPT ERROR' "$TMP/$s.out")
  if diff -q "$TMP/$s.res" "$HERE/expected/$s.txt" > /dev/null 2>&1; then
    echo "PASS  $s  (script errors: $errs)" > "$TMP/$s.verdict"
  else
    { echo "FAIL  $s  (script errors: $errs)"; diff "$TMP/$s.res" "$HERE/expected/$s.txt" 2>&1 | head -10; } > "$TMP/$s.verdict"
  fi
}
running=0
for s in "${SUITES[@]}"; do
  run_one "$s" &
  running=$((running + 1))
  if [ "$running" -ge "$JOBS" ]; then wait -n; running=$((running - 1)); fi
done
wait
fail=0
for s in "${SUITES[@]}"; do
  cat "$TMP/$s.verdict"
  grep -q '^FAIL' "$TMP/$s.verdict" && fail=1
done
[ -n "$KEEP_OUT" ] && cp "$TMP"/*.out "$KEEP_OUT"/ 2>/dev/null
rm -rf "$TMP"
exit $fail
