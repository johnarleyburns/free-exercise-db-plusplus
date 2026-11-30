# Required setup and restricted-gym search

Free Exercise DB++ v1.20 adds an explicit, multi-valued `requiredSetup` array
to every exercise. It answers a practical question that the upstream
`source.equipment` string cannot answer reliably:

> What do I actually need on hand to perform this exercise?

Upstream stores one coarse value such as `barbell`, `dumbbell`, `body only`, or
`other`. That is not enough for a hotel gym, apartment gym, or small home
setup. A barbell bench press needs a barbell, a bench, and a way to unrack the
bar; a pull-up needs a pull-up bar; a box squat needs a rack and a box.

## Canonical equipment IDs

`requiredSetup` contains canonical IDs from the multilingual catalog in
[`resources/equipment.json`](../resources/equipment.json). The catalog is also
embedded in each database document under `metadata.equipment`, so consumers do
not need a second file at runtime.

Examples:

| Exercise | `requiredSetup` |
|---|---|
| Dumbbell Bench Press | `["dumbbell", "bench"]` |
| Barbell Bench Press - Medium Grip | `["barbell", "bench", "squat_rack"]` |
| Barbell Squat | `["barbell", "squat_rack"]` |
| Pullups | `["pull_up_bar"]` |
| Band Assisted Pull-Up | `["pull_up_bar", "resistance_band"]` |
| Bench Dips | `["bench"]` |
| Bodyweight Squat | `[]` |

An empty array means no external equipment is required. Floor space is not
modeled as equipment. `other_equipment` is used only when an upstream `other`
record cannot be classified conservatively.

### Aliases and normalization

The catalog includes English aliases, localized labels, and deterministic
normalization. These all resolve to `pull_up_bar`:

```text
pull-up bar
pullup bar
pull up bar
PULL UP BAR
chin-up bar
barra de dominadas
```

Plural and hyphen/space variants are accepted, so `dumbbells`, `dumbbell`,
`mancuernas`, and `halteres` all resolve to `dumbbell`.

### Capability implications

Some equipment satisfies a more general requirement:

- `adjustable_bench` and `decline_bench` satisfy `bench`.
- `power_rack` satisfies `squat_rack`.
- `pull_up_dip_station` satisfies both `pull_up_bar` and `dip_station`.

Implications are one-way. A flat bench does **not** satisfy an adjustable-bench
requirement, and a squat rack does **not** satisfy a power-rack-only exercise.

## Localization

Every catalog item has a display label in every supported locale:

```json
{
  "pull_up_bar": {
    "labels": {
      "en": "Pull-Up Bar",
      "es": "Barra de dominadas",
      "de": "Klimmzugstange",
      "ja": "懸垂バー",
      "ar": "بار عقلة"
    }
  }
}
```

Exercise instructions are also localized. Each exercise carries
`localizedInstructions` for every non-English supported locale, with
locale -> base language -> English fallback. The instructions are machine
translated, checked in ahead of build time, and explicitly marked:

```json
{
  "es": {
    "instructions": ["..."],
    "sourceRefs": ["google-translate"],
    "reviewStatus": "provisional",
    "machineTranslated": true
  }
}
```

They are useful for search, display, and equipment-aware recommendations, but
they are **not** native-reviewed. The build never calls a translation service,
and no machine-translated string is relabeled as reviewed.

## Searching by available equipment

### Python

```python
from fedbpp import Database

db = Database.load("free-exercise-db-plusplus.json")

# A hotel room with dumbbells and a flat bench.
hotel = {"dumbbell", "bench"}
for exercise in db.recommend_exercises(hotel, muscle="chest"):
    print(exercise.exercise_id, exercise.setup_labels(db.equipment, "en"))

# Search names/aliases and require the same inventory.
matches = db.search_exercises("press", available_equipment=hotel)

# Partial matches are available for substitution workflows.
partial = db.exercises_for_available_equipment({"barbell"}, include_partial=True)
```

### Swift

```swift
let db = try FEDatabase.bundled()
let hotel: Set<String> = ["dumbbell", "bench"]
let chest = db.recommendExercises(availableEquipment: hotel, muscle: "chest")
let matches = db.findExercises(containing: "press", availableEquipment: hotel)
```

### Kotlin

```kotlin
val db = Database.bundled()
val hotel = setOf("dumbbell", "bench")
val chest = db.recommendExercises(hotel, muscle = "chest")
val matches = db.findExercises("press", availableEquipment = hotel)
```

### R

```r
db <- load_database()
hotel <- c("dumbbell", "bench")
chest <- recommend_exercises(db, hotel, muscle = "chest")
matches <- search_exercises(db, "press", available_equipment = hotel)
```

## What the hotel filter does and does not do

With `{"dumbbell", "bench"}`:

- includes Dumbbell Bench Press, Dumbbell Flyes, Dumbbell Bicep Curl, and
  bodyweight floor work;
- excludes Barbell Bench Press, Barbell Squat, Pullups, and cable/machine work;
- excludes incline/decline dumbbell work unless `adjustable_bench` or
  `decline_bench` is supplied.

With `{"dumbbell", "bench", "pull_up_bar"}` it adds pull-ups, chin-ups, hanging
leg raises, and other bar-dependent bodyweight work.

The array model intentionally requires all listed items. It does not express
alternatives. For example, an inverted row can use a rack bar or a Smith
machine, but its record names `squat_rack` as the conservative common setup.
Callers that model substitutions should use the relationship artifact and a
partial-match workflow.

## Inference and review

`requiredSetup` is inferred from:

1. the preserved upstream `source.equipment` value;
2. the exercise name;
3. the upstream English instructions;
4. an explicit override table for ambiguous or special-case records.

The inference is conservative: support equipment is added when the name or
instructions require it, and unrecognized `other` records are marked
`other_equipment` rather than treated as bodyweight work. The build validates
that every ID exists in the catalog, every array is unique, and every
localized label/instruction catalog covers every exercise.

This is a deterministic annotation layer, not a claim of native gym review.
Use `reports/REVIEW.md`, the catalog, and the override table in
[`src/equipment_setup.py`](../src/equipment_setup.py) as the review entry
points when refining a specific exercise.
