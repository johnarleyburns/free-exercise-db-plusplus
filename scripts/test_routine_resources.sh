#!/usr/bin/env bash
# Canonical routine data is mirrored into every language package. Keep the
# copies byte-identical and run the container/PLAN/evidence contract tests.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

canonical="$repo/resources/workout-routines.json"
for packaged in \
  "$repo/packages/swift/FreeExerciseDBPlusPlus/Sources/FreeExerciseDBPlusPlus/Resources/workout-routines.json" \
  "$repo/packages/python/fedbpp/data/workout-routines.json" \
  "$repo/packages/kotlin/fedbpp/fedbpp/src/main/resources/workout-routines.json" \
  "$repo/packages/r/fedbpp/inst/extdata/workout-routines.json"; do
  cmp "$canonical" "$packaged"
done

cmp "$repo/workout-routines.schema.json" \
    "$repo/packages/swift/FreeExerciseDBPlusPlus/Sources/FreeExerciseDBPlusPlus/Resources/workout-routines.schema.json"
cmp "$repo/workout-routines.schema.json" \
    "$repo/packages/python/fedbpp/schemas/workout-routines.schema.json"

python3 "$repo/tests/test_routines.py"
echo "routine resources and contracts ok"
