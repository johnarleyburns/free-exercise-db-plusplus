# fedbpp Python package

Standalone helpers for DB++, Workout ACTUAL, Workout PLAN 0.1/0.2, Volume TARGET, and derived analysis. Install from this directory with `pip install .` or use `pip install -e .` during development. Built wheels include their schemas and reference analysis implementation; they never import repository-level `src.*`. JSON Schema validation uses the optional `jsonschema` dependency.

Health interop projections for Garmin FIT, HealthKit, and Health Connect are
available through `export_health_workout`/`import_health_workout` and preserve
the exact ACTUAL as a sidecar. Install `pip install '.[fit]'` to enable the
official Garmin FIT binary encoder/decoder, then use `export_garmin_fit` and
`import_garmin_fit`.

From the repository root, `scripts/setup_python_venv.sh` creates or repairs
the project `.venv`, installs the PEP 517 build tools, and installs this
package in editable mode.

The application facade is `process_training_request()`. It accepts a
`TrainingRequest` or the equivalent JSON-shaped dictionary and dispatches an
explicit `resolve_intent`, `generate_from_intent`, `generate_plan`,
`evaluate_plan`, `derive_state`, `suggest_progression`, or `adapt_plan`
operation. See [the application guide](../../docs/APPLICATION-INTEGRATION.md)
and `examples/app-integration/python/example.py`.

The [external history/state/adaptation example](../../examples/app-integration/python/example.py)
uses the public facade with persisted canonical documents and an explicit
`asOf`; it does not infer adaptation from a generation request.

The v1.5 wheel embeds `exercise-relationships.json`. Load it outside a
repository checkout with `RelationshipRegistry.load()`. Family lookup,
members, related candidates, structural comparison, and DB++ coverage
differences are descriptive and never substitution advice.

```python
from fedbpp import (Database, Workout, Plan, VolumeTarget, analyze_plan,
                    compare_plans, compare_to_targets, compare_plan_actual)

db = Database.load("free-exercise-db-plusplus.json")
workout = Workout.load("examples/workout.example.json")
print(workout.effective_sets(db))
plan = Plan.load("examples/plans/periodized-0.2.json")
print(analyze_plan(plan, db)["nativeCycle"])
bench = db.get_exercise("Barbell_Bench_Press_-_Medium_Grip")

# v1.20 equipment-aware search: only exercises performable with this inventory.
hotel = {"dumbbell", "bench"}
chest = db.recommend_exercises(hotel, muscle="chest")
print([exercise.exercise_id for exercise in chest])
print(db.get_exercise("Pullups").required_setup)  # ["pull_up_bar"]
```

The helper never mutates source documents and does not infer energy, body mass, or muscle credits beyond DB++ direct/indirect/stabilizer semantics.


The installed wheel is standalone. Its PLAN analysis follows
`dbpp-default-volume-v1`, requires complete finite non-negative direct, indirect,
and stabilizer credits in database metadata, preserves absent range bounds, excludes
volume-ineligible exercises from resistance-volume totals, and exposes conservative
PLAN/ACTUAL load and effort comparisons. Scalar views use target, then min, then max
only when a representative is required. Advanced adherence is currently a Python
reference capability; Swift, Kotlin, and R documentation only claims the functions
each package implements.

## Evidence-annotated reference routines

`RoutineLibrary.load()` returns the packaged routine catalog with validated
PLAN documents, evidence basis, and citations:

```python
from fedbpp import RoutineLibrary

library = RoutineLibrary.load()
routine = library.routine_for_plan("preset-push")
print(routine.name, [c.title for c in routine.evidence.citations])
plans = library.plans_for("split-templates")
```

See [Evidence-annotated reference routines](../docs/WORKOUT-ROUTINES.md).
