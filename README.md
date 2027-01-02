# Free Exercise DB++

Free Exercise DB++ is a self-contained, evidence-audited annotation layer over
[yuhonas/free-exercise-db](https://github.com/yuhonas/free-exercise-db).

It preserves every upstream exercise record and adds normalized movement classification,
muscle-role annotations, resistance-volume eligibility, confidence, and embedded evidence
provenance for training apps, coaches, researchers, and fitness software.

Current release: **v1.23.0**

## See it in an app

[Cladiron: Workout Coach](https://apps.apple.com/app/id6776911562) uses this database for its exercise library, muscle
counts and equipment filters. It is free and [open source](https://github.com/johnarleyburns/parso-workout-ios-app),
for iPhone, iPad and Apple Watch.

## Restricted gyms and required setup

Every exercise now carries a `requiredSetup` array drawn from a multilingual
equipment catalog. This lets an app answer: “what can I do with only dumbbells
and a bench?”

```python
from fedbpp import Database

db = Database.load("free-exercise-db-plusplus.json")
hotel = {"dumbbell", "bench"}
chest = db.recommend_exercises(hotel, muscle="chest")
```

`requiredSetup` distinguishes benches, racks, pull-up bars, dip stations,
boxes, bands, and other setup items that the upstream single equipment string
does not capture. Aliases normalize `pullup bar`, `pull-up bar`, and
`pull up bar` to the same canonical ID. Equipment labels and exercise
instructions are translated into every supported locale.

See [Required setup and restricted-gym search](docs/REQUIRED-SETUP.md) for the
vocabulary, inference rules, localization status, and Python/Swift/Kotlin/R
examples.

## Evidence-annotated reference routines

The package also ships a small routine library for apps that need a vetted
starting point. Every routine names its evidence basis, carries at least one
peer-reviewed citation, and uses stable DB++ exercise IDs. The exact routines
that were not tested as single protocols are labeled `evidence_based_principles`
rather than being presented as directly proven.

```python
from fedbpp import RoutineLibrary

library = RoutineLibrary.load()
routine = library.routine_for_plan("preset-push")
print(routine.name, [citation.title for citation in routine.evidence.citations])
```

See [Evidence-annotated reference routines](docs/WORKOUT-ROUTINES.md) for the
evidence policy, the included routines, and the Swift/Python/Kotlin/R APIs.

## Build an app with DB++

Use the explicit application contract to resolve intent, generate or evaluate a
PLAN, derive state, and request an advisory adaptation:

- [Application integration guide](docs/APPLICATION-INTEGRATION.md)
- [Swift / iOS getting started](docs/SWIFT-GETTING-STARTED.md)
- [Runnable Swift history/state/adaptation example](examples/app-integration/swift/Sources/AppIntegration/main.swift)
- [Kotlin / Android/JVM API](docs/KOTLIN-API.md)
- [Python package guide](packages/python/README.md)
- [R research API](docs/R-API.md)

```swift
import FreeExerciseDBPlusPlus
let engine = try TrainingEngine.bundled()
let intent = WorkoutIntent(goal: "hypertrophy")
let request = TrainingRequest(requestId: "request-1", operation: .generateFromIntent,
                              intent: intent, asOf: "2026-08-28T12:00:00Z")
let result = try engine.processTrainingRequest(request)
```

Branch on `result.status`; clarification, invalid, unsatisfiable, generated,
state, progression, and advisory revision outcomes are normal structured
results. See the linked guide for persistence and history-aware adaptation.

## Download

**Database:**  
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/free-exercise-db-plusplus.json

**Database JSON Schema:**  
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/free-exercise-db-plusplus.schema.json

**Equipment catalog:**

https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/resources/equipment.json

**Exercise relationships:**
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/exercise-relationships.json

**Exercise relationship schema:**
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/exercise-relationships.schema.json

**Workout interchange schema:**  
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/workout.schema.json

**Routine library:** https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/resources/workout-routines.json

**Routine library schema:** https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/workout-routines.schema.json

**Workout PLAN schema:**
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/workout-plan.schema.json

**Volume TARGET schema:**
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/volume-target.schema.json

**TrainingProfile schema:**
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/training-profile.schema.json

**CoachDecision schema:**
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/coach-decision.schema.json

**WorkoutIntent schema:**
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/workout-intent.schema.json

**Interop mapping schema:**
https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/interop-mapping.schema.json

**Versioned releases:**  
https://github.com/johnarleyburns/free-exercise-db-plusplus/releases

Consumers need only `free-exercise-db-plusplus.json` at runtime. The schemas are optional
validation tools; evidence provenance is embedded directly in the database.

## Multilingual exercise names

The database keeps stable English `exerciseId` values and adds semantic,
locale-specific names under `localizedNames`. The v1.18.0 catalog registers
`es`, `de`, `zh-Hans`, `zh-Hant`, `pt-BR`, `fr`, `ja`, `ko`, `hi`, `ar`, `he`,
`ru`, `nl`, and `it`, with deterministic fallback from a requested locale to
its base language and then English. Names retain source references and an
explicit `reviewStatus`; native-reviewed, provisional, and untranslated
fallback entries are never conflated.

Python, Swift, and Kotlin expose locale-aware preferred-name, alias, and search
helpers. The locale tags are BCP-47 compatible, including Android per-app
language tags and Apple/iPhone localization tags. See
[the localization plan and provenance policy](docs/MULTILINGUAL-EXERCISE-NAMES-PLAN.md).

## What DB++ adds

Each exercise preserves the complete upstream record under `source` and adds:

- training type, modality, sport context, and competition-movement classification;
- canonical movement patterns;
- `direct`, `indirect`, and `stabilizers` muscle roles;
- `volumeEligible`;
- mapping confidence and review reasons;
- evidence references.

The vendor-neutral catalog expansion process is documented in
[docs/CATALOG-EXPANSION.md](docs/CATALOG-EXPANSION.md). It includes the full
reviewed catalog of additional cable, functional-trainer, selectorized, and
plate-loaded exercises, including `Cable_Push_Pull`, plus the annual procedure
for reviewing current manufacturer catalogs.

## Exercise images

Every one of the 938 exercises now has two image paths in `source.images`
(`<exerciseId>/0.jpg` and `<exerciseId>/1.jpg`). The 873 upstream records keep
their upstream paths, resolved under
`https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/`.
The 65 DB++ catalog-addition records commit their two reviewed images under
`exercises/` in this repository, resolved under
`https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/exercises/`.

DB++-owned images are CC0 1.0 Universal or CC BY-SA 4.0. Per-exercise credits,
license links, original asset URLs, modifications, and match-confidence notes
are in [docs/IMAGE-CREDITS.md](docs/IMAGE-CREDITS.md). The upstream
free-exercise-db licensing caveat still applies to the 873 upstream image sets.

DB++ uses one effective-set convention:

| Muscle role | Set credit |
|---|---:|
| Direct | 1.0 |
| Indirect | 0.5 |
| Stabilizer | 0.0 |

These are analytical credits for volume accounting, not a claim that hypertrophy or fatigue
is literally linear. See [docs/METHODOLOGY.md](docs/METHODOLOGY.md).

## Quick start

Download the current database:

```bash
curl -L   https://raw.githubusercontent.com/johnarleyburns/free-exercise-db-plusplus/main/free-exercise-db-plusplus.json   -o free-exercise-db-plusplus.json
```

### Python

```python
import json

with open("free-exercise-db-plusplus.json", encoding="utf-8") as f:
    db = json.load(f)

bench = db["exercises"]["Barbell_Bench_Press_-_Medium_Grip"]

print(bench["annotation"]["direct"])
print(bench["annotation"]["indirect"])
print(db["metadata"]["setCredits"])
```

The public fedbpp package provides runnable examples under [examples/python](examples/python/): load a DB++ database and PLAN, calculate effective muscle sets, compare a PLAN with a TARGET, compare PLAN vs ACTUAL, and compare two PLANs. Analysis uses dbpp-default-volume-v1 and reads direct/indirect/stabilizer credits from metadata.setCredits; the shipped defaults are 1.0 / 0.5 / 0.0.

### Swift 6 / iOS

For Apple applications, the Foundation-only Swift Package is the recommended
drop-in domain engine. It bundles its offline resources, so callers do not need
repository-relative paths, Python, a subprocess, or a network service. See the
[Swift application API guide](docs/SWIFT-API.md).

```swift
import Foundation
import FreeExerciseDBPlusPlus

let engine = try TrainingEngine.bundled()
let intent = WorkoutIntent(goal: "hypertrophy", environment: "commercial_gym",
                           schedule: WorkoutSchedule(cycleLengthDays: 7,
                                                     sessionsPerCycle: IntRange(target: 3)))
let validation = engine.validateIntent(intent)
let result = engine.generatePlanFromIntent(intent)
```

The lower-level Codable example below remains useful when an app only needs to
decode database records directly.

Swift `Codable` can decode only the fields your app needs; unknown DB++ fields are ignored
by default.

### Kotlin/JVM / Android

The Kotlin package provides the same offline native training engine for Android,
plain JVM, server-side JVM, and unit-test consumers. It bundles canonical
resources and has no Android SDK dependency in its semantic core. See the
[Kotlin API guide](docs/KOTLIN-API.md).

```kotlin
val engine = TrainingEngine.bundled()
val resolved = engine.resolveIntent(intent)
val result = engine.generatePlanFromIntent(intent)
```

### R research / statistical analysis

R provides the full offline engine through an idiomatic list-and-data.frame
interface. It bundles the canonical database and relationships and requires
only `jsonlite`.

```r
library(fedbpp)
db <- load_database()
relationships <- load_relationships()
intent <- read_workout_intent("intent.json")
resolved <- resolve_intent(intent, db, relationships=relationships)
next_week <- generate_plan_from_intent(intent, db, relationships=relationships)
history <- read_training_history("history.json")
current_plan <- read_workout_plan("current-plan.json")
state <- derive_training_state(history, db,
  as_of="2026-08-28T12:00:00Z", window="last_28_days",
  relationships=relationships)
proposal <- adapt_plan(resolved$resolvedProfile, resolved$resolvedTarget,
  current_plan, history, db, relationships=relationships,
  as_of="2026-08-28T12:00:00Z")
```

```swift
import Foundation

struct Database: Decodable, Sendable {
    let metadata: Metadata
    let exercises: [String: Exercise]
}

struct Metadata: Decodable, Sendable {
    let schemaVersion: String
    let converterVersion: String
    let setCredits: SetCredits
}

struct SetCredits: Decodable, Sendable {
    let direct: Double
    let indirect: Double
    let stabilizer: Double
}

struct Exercise: Decodable, Sendable {
    let exerciseId: String
    let annotation: Annotation
}

struct Annotation: Decodable, Sendable {
    let patterns: [String]
    let direct: [String]
    let indirect: [String]
    let stabilizers: [String]
    let volumeEligible: Bool
    let confidence: String
}
```

## Build from upstream

Requires Python 3.12+. The converter itself uses the standard library; JSON Schema
validation requires `jsonschema`.

```bash
python -m pip install jsonschema

curl -L   https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json   -o exercises.json

python src/convert_fedb_to_fedbpp.py   exercises.json   free-exercise-db-plusplus.json   --schema free-exercise-db-plusplus.schema.json   --completeness full
```

## Repository layout

```text
.
├── README.md
├── LICENSE
├── free-exercise-db-plusplus.json
├── free-exercise-db-plusplus.schema.json
├── workout.schema.json
├── src/
├── tests/
├── docs/
│   └── history/
├── reports/
├── examples/
├── fixtures/
├── mappings/
└── .github/workflows/
```

The main JSON and schemas intentionally remain at the repository root so raw GitHub URLs stay
short and stable for consumers.

## Documentation

- [Application integration contract](docs/APPLICATION-INTEGRATION.md)
- [Swift getting started](docs/SWIFT-GETTING-STARTED.md)
- [Swift API](docs/SWIFT-API.md)
- [Kotlin API](docs/KOTLIN-API.md)
- [Python package API](packages/python/README.md)
- [R research API](docs/R-API.md)
- [Methodology](docs/METHODOLOGY.md)
- [Canonical catalog expansion](docs/CATALOG-EXPANSION.md)
- [Design](docs/DESIGN.md)
- [Evidence policy](docs/EVIDENCE.md)
- [1.0 compatibility contract](docs/COMPATIBILITY.md)
- [Versioning](docs/VERSIONING.md)
- [Swift application API](docs/SWIFT-API.md)
- [Release checklist](docs/RELEASE-CHECKLIST.md)
- [Current review report](reports/REVIEW.md)
- [Current rule audit](reports/RULE-AUDIT.md)
- [Current mapping audit](reports/MAPPING-AUDIT.md)
- [Current evidence audit](reports/EVIDENCE-AUDIT.md)

## Version 1.0 contract

Free Exercise DB++ v1.0.0 freezes the public consumer contract described in
[`docs/COMPATIBILITY.md`](docs/COMPATIBILITY.md).

The Git release version, `converterVersion`, and `schemaVersion` are intentionally independent:
they identify the project release, generator implementation, and JSON contract revision
respectively. Breaking changes to the 1.0 consumer contract require a new major project release.

## Confidence and evidence

- `high` — deterministic and evidence-backed or explicitly reviewed.
- `medium` — intentional uncertainty from complex-event bookkeeping, indirect evidence, or a
  small number of retained ambiguous mappings.
- `low` — unresolved; release CI is designed to keep used unresolved mappings at zero.

Every used canonical pattern must have non-provisional evidence before CI can pass.
Evidence provenance is embedded in `metadata.evidence` in the main JSON.

## Workout interchange

`workout.schema.json` defines Workout ACTUAL interchange schemas 0.2.0 and 0.3.0: sessions, custom exercises, laterality, structures, macro-segments, and consistent quantity objects. Workout observations reference DB++ exercise definitions using `exerciseId` when available.

Documentation: [Workout interchange guide](docs/WORKOUT-INTERCHANGE.md)

Workout PLAN prescriptions: [PLAN guide](docs/WORKOUT-PLAN.md), [PLAN examples](examples/plans/)

Volume targets and coverage analysis: [TARGET guide](docs/VOLUME-TARGETS.md), [target examples](examples/targets/)

Training context and deterministic plan evaluation: [TrainingProfile](docs/TRAINING-PROFILE.md), [PlanEvaluation](docs/PLAN-EVALUATION.md)

Structured request resolution: [WorkoutIntent](docs/WORKOUT-INTENT.md),
[goal resolution](docs/GOAL-RESOLUTION.md), and
[environment profiles](docs/ENVIRONMENT-PROFILES.md). WorkoutIntent is a
portable structured artifact; natural-language/LLM integration belongs in the
consuming application, not DB++.

Deterministic PLAN proposals: [Plan generation](docs/PLAN-GENERATION.md),
[Planning policies](docs/PLANNING-POLICIES.md).

Derived state and advisory progression: [TrainingState](docs/TRAINING-STATE.md),
[Progression policies](docs/PROGRESSION-POLICIES.md), [CoachDecision](docs/COACH-DECISIONS.md).

PLAN comparison: [PLAN-vs-PLAN guide](docs/PLAN-COMPARISON.md)
PLAN adherence: [PLAN-vs-ACTUAL guide](docs/PLAN-ACTUAL.md)
Normative semantics: [analysis contract](docs/ANALYSIS-SEMANTICS.md)

Longitudinal trainer/research analysis: [longitudinal guide](docs/LONGITUDINAL-ANALYSIS.md)
and [research workflows](docs/RESEARCH-WORKFLOWS.md). For example,
`analyze_periods(TrainingHistory("S001", plans, workouts), db,
period="calendar_week", timezone="America/New_York")` produces deterministic
subject-period-muscle rows without requiring pandas.

Examples: [workout example matrix](examples/workouts/) and [examples/workout.example.json](examples/workout.example.json)

## Exercise families and relationships (v1.5)

The optional `exercise-relationships.json` artifact groups stable exercise IDs
into curated families and records descriptive variation dimensions:

```text
Barbell_Bench_Press_-_Medium_Grip → bench_press → Dumbbell_Bench_Press
```

Family membership is taxonomic/descriptive. It does not mean physiological
equivalence, valid substitution, or automatic replacement of a planned
exercise. Existing explicit PLAN/ACTUAL substitution semantics remain
authoritative. Load it with `fedbpp.RelationshipRegistry`; the artifact has
its own independent schema version and is not required by existing analysis.

## Interoperability (v1.3)

v1.3 provides operational import/export adapters for the DB++ health-data boundary. The adapters preserve the complete canonical ACTUAL document in a target-native sidecar while emitting a useful Garmin FIT, HealthKit, or Health Connect projection. Health Connect session categories are not advertised as exercise identities. Inspect `mappings/`, `docs/interop/`, and `reports/interop/`.

Python lookup: `from fedbpp import MappingRegistry; registry = MappingRegistry.load(); registry.lookup_external("garmin-fit", "exercise_name.bench_press.DUMBBELL_BENCH_PRESS")`. Operational FHIR and health-data conversion are available with `from fedbpp import import_workout, export_workout`; strict mode is the default. Garmin FIT binary support is optional because Garmin’s SDK is separately licensed; install the Python extra with `pip install '.[fit]'` from `packages/python`. Swift also exposes native HealthKit and FIT targets, while Kotlin/JVM, R, and C expose host-neutral sidecar contracts for Android, Apple, Garmin-C-SDK, or other platform hosts. See [import/export](docs/interop/IMPORT-EXPORT.md), the [health-data adapter guide](docs/interop/HEALTH-DATA-ADAPTERS.md), and the [CLI](docs/interop/CLI.md).

## CI and releases

The build workflow:

1. downloads current upstream Free Exercise DB;
2. checks upstream ID compatibility;
3. builds and validates DB++;
4. verifies reproducibility;
5. runs release-contract, golden-mapping, and medium-confidence policy tests;
6. validates evidence/confidence invariants;
7. generates reports under `reports/`;
8. commits generated public outputs.

The release workflow verifies that the tagged commit matches the reviewed upstream snapshot
before publishing release assets and SHA-256 checksums.

## License

Released under the [Unlicense](LICENSE).


### Analysis semantic contract

PLAN/ACTUAL/TARGET analysis uses the named `dbpp-default-volume-v1` counting policy and authoritative `metadata.setCredits`. It preserves prescription ranges—including unspecified bounds—excludes `volumeEligible=false` exercises from resistance-volume totals while reporting them in completeness diagnostics, separates unplanned ACTUAL work, and records reproducibility provenance. See the [normative analysis semantics](docs/ANALYSIS-SEMANTICS.md).


## Adaptive coaching (v1.9)

The packaged Python API exposes deterministic advisory coaching: `from fedbpp.coaching import adapt_plan, COACHING_POLICIES`. It derives or accepts canonical TrainingState, emits explainable CoachDecision records, and returns an immutable proposed PLAN only after canonical validation and evaluation. DB++ never assigns, activates, sends, persists, or accepts a proposal. See [Adaptive coaching](docs/ADAPTIVE-COACHING.md).

Non-English exercise names, including provisional translations, are allowed in releases with their review status preserved. Native review is encouraged rather than required for publication; schema, ID, provenance and localization integrity checks remain mandatory. See [localization release policy](translations/README.md#release-policy-2026-11-16).
