#!/bin/sh
# Everything that can be checked without a phone. The parts do not need each other, so they run side by side; each says its own result.
set -u
cd "$(dirname "$0")/.."
. tools/sdk.sh
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
run() { name=$1; shift; ( "$@" > "$out/$name" 2>&1; echo $? > "$out/$name.code" ) & }

run generated node tools/generate.mjs --check
run rules node tools/check-source.mjs
run tools node --test tools/
run format dart format --output=none --set-exit-if-changed lib test
wait
# these two share one lock of Flutter's
run analyze flutter analyze
wait
run tests flutter test
wait

failed=0
for name in generated rules tools format analyze tests; do
  if [ "$(cat "$out/$name.code")" = 0 ]; then echo "  $name: ok"; else failed=1; echo "  $name: FAILED"; tail -40 "$out/$name"; fi
done
exit $failed
