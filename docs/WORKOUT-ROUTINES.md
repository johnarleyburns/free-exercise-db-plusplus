# Evidence-annotated reference routines

Free Exercise DB++ ships a small, curated routine library alongside the
exercise database. It exists so apps do not have to re-author the same
programs, exercise IDs, and citations in every client. The library is additive:
it does not change the database schema, the PLAN schema, or any existing
workout artifact.

- Canonical data: [`resources/workout-routines.json`](../resources/workout-routines.json)
- Container schema: [`workout-routines.schema.json`](../workout-routines.schema.json)
- Plan documents: each embedded plan validates against
  [`workout-plan.schema.json`](../workout-plan.schema.json)

## Why this belongs in DB++

The exercise vocabulary and the PLAN interchange already live here. Putting the
reference routines here gives consumers:

1. stable DB++ exercise IDs instead of app-specific movement names;
2. one reviewed copy of each plan, validated in CI;
3. citations stored next to the prescription rather than in a separate app
   release; and
4. the same data in the Python, Swift, Kotlin, and R packages.

It is not a program marketplace. The library is deliberately small and every
entry must clear the evidence policy below.

## Evidence policy

Named routines are not automatically "scientifically proven." The library makes
the distinction explicit with `evidence.basis`:

| Basis | Meaning |
| --- | --- |
| `direct_protocol_trial` | The routine, or a close variant of its defining structure, was tested as a protocol. |
| `direct_comparison_trial` | A defining modality or training method was directly compared with an alternative. |
| `meta_analysis` | A meta-analysis supports the programming principle the routine applies. |
| `systematic_review` | A systematic review supports the structure the routine applies. |
| `evidence_based_principles` | The exact routine was not tested as one protocol; it is built from cited principles. |

Every routine must have:

- at least one peer-reviewed citation with authors, year, title, source, URL,
  and evidence type;
- a one-sentence `claim` that does not exceed what the cited study measured;
- a `basis` that matches the claim; and
- a note when the exact template was not tested as a single protocol.

A citation to a study about multiple-set training does **not** make a named
5x5 program a directly tested protocol. That routine is marked
`evidence_based_principles`, and the note says so.

## What is included

| Routine | Plans | Evidence basis | Anchor citation |
| --- | ---: | --- | --- |
| 5x5 Program | 4 | Evidence-based principles | Krieger 2010 (multiple-set meta-analysis) |
| 5/3/1 | 4 | Evidence-based principles | Rhea & Alderman 2004 (periodization meta-analysis) |
| Split Templates | 7 | Evidence-based principles | Schoenfeld, Grgic & Krieger 2019 (frequency meta-analysis) |
| PPL (6-Day) | 6 | Evidence-based principles | Schoenfeld, Grgic & Krieger 2019 (frequency meta-analysis) |
| Calisthenics | 3 | Evidence-based principles | Calatayud et al. 2015 (push-up vs. bench press) |
| Olympic Lifting | 3 | Direct comparison trial | Channell & Barfield 2008 (Olympic vs. traditional training) |
| DUP | 3 | Direct protocol trial | Zourdos et al. 2016 (modified DUP) |
| Linear Periodization | 4 | Evidence-based principles | Williams et al. 2017 (periodization meta-analysis) |
| Cluster Set Training | 1 | Systematic review | Tufano, Brown & Haff 2017 (cluster-set structures) |

The plans use the same stable keys that Cadence/Cladiron already persisted, for
example `preset-5x5-1a` and `preset-push`. Those keys are consumer
compatibility surface: do not rename a published `planId` without an explicit
migration.

### What is intentionally excluded

- **German Volume Training (10x10).** Amirthalingam et al. (2017) studied a
  modified GVT program and found no advantage over 5x10. It is not shipped as a
  recommended routine; a consumer that wants it can author it locally.
- **Commercial named programs without peer-reviewed trials.** A popular brand
  name is not evidence.
- **Routines that cannot be expressed with stable DB++ exercise IDs.**
- **Routines whose only support is a blog, coach assertion, or anecdote.**

## Data model

```json
{
  "schemaVersion": "0.1.0",
  "libraryVersion": "1.0.0",
  "routines": [
    {
      "routineId": "five-by-five",
      "revisionId": "five-by-five-r1",
      "name": "5x5 Program",
      "summary": "…",
      "category": "beginner_strength",
      "evidence": {
        "basis": "evidence_based_principles",
        "claim": "…",
        "principles": ["multiple_sets", "progressive_overload"],
        "citations": [
          {
            "citationId": "krieger2010",
            "authors": "Krieger",
            "year": 2010,
            "title": "…",
            "source": "…",
            "url": "https://doi.org/…",
            "evidenceType": "meta_analysis"
          }
        ]
      },
      "plans": [
        { "planId": "preset-5x5-1a", "schemeSelection": "fixed" }
      ]
    }
  ],
  "plans": [
    { "schemaVersion": "0.2.0", "planId": "preset-5x5-1a", "…": "…" }
  ]
}
```

`schemeSelection` is `fixed` when the plan carries its own sets and reps, and
`choose_at_start` when the plan is a movement template whose set/rep scheme is
chosen by the user at launch.

## APIs

### Swift

```swift
import FreeExerciseDBPlusPlus

let library = try RoutineLibrary.bundled()
let routine = library.routine(for: "preset-push")
let plans = library.plans(for: "split-templates")
for citation in routine?.evidence.citations ?? [] {
    print(citation.title)
}
```

### Python

```python
from fedbpp import RoutineLibrary

library = RoutineLibrary.load()
routine = library.routine_for_plan("preset-push")
plans = library.plans_for("split-templates")
for citation in routine.evidence.citations:
    print(citation.title)
```

### Kotlin

```kotlin
val library = RoutineLibrary.bundled()
val routine = library.routineForPlan("preset-push")
val plans = library.plansFor("split-templates")
```

### R

```r
library <- load_routine_library()
routine <- routine_for_plan(library, "preset-push")
plans <- routine_plans(library, "split-templates")
```

## Adding or changing a routine

1. Add the PLAN document to `plans` and validate it against
   `workout-plan.schema.json`.
2. Add the routine metadata and at least one peer-reviewed citation.
3. Set `evidence.basis` conservatively and write a claim the study supports.
4. Add a note when the exact template was not tested as one protocol.
5. Run `bash scripts/test_routine_resources.sh` and the language package tests.
6. Update `CHANGELOG.md` and the release notes. Treat `planId` changes as
   compatibility events.
