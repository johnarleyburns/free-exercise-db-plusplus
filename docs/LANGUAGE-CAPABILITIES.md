# Language capabilities

v1.11 completed the Python reference engine and full Swift semantic engine
parity. v1.12 completed the Swift SPM application-grade API and packaging
hardening. v1.13 completed the native Kotlin/JVM engine port. v1.14 completed
the native R research/analysis engine. v1.15 completes the shared application
integration contract over all four engines.

| Capability | Python | Swift | Kotlin/JVM | R |
| --- | --- | --- | --- | --- |
| WorkoutIntent decode + validation | full | full native | full native | full native |
| Intent resolution (policies/defaults/status) | full | full native | full native | full native |
| TARGET merge/relational validation | full | full native | full native | full native |
| TrainingProfile/history integration | full | full native, adherence-rich | full native, adherence-rich | full native, research views |
| Plan generation from intent | full | full native production generator | full native production generator | full native deterministic generator |
| Plan evaluation | full | full native | full native | full native |
| Progression and CoachDecision | full | full native | full native | full native |
| Adaptive coaching | full | full native | full native | full native |
| Application request/result facade | full | full typed | full typed | full named-list |
| Equipment-aware search/recommendations | full | full native | full native | full native |
| Evidence-annotated reference routines | full | full | full | full |
| Full health-data sidecar interop (FIT/HealthKit/Health Connect) | full projections; optional Garmin FIT binary SDK | full envelope + HealthKit bridge + FIT target | full envelope/projection; Android host bridge required | full sidecar envelope helpers |

The repository also now includes a small portable C ABI under `packages/c` for
retaining the canonical sidecar and dispatching to host-native SDKs. C is not
one of the four semantic engine implementations and cannot call HealthKit or
Health Connect directly.

Python, Swift, Kotlin, and R are offline and do not invoke network services or an
LLM. Swift, Kotlin, and R include policy defaults, weekday mapping, deterministic equipment
overrides, profile equipment precedence, partial TARGET merge/validation,
stable provenance, structured conflicts, full history/state semantics,
production generation, progression, and adaptive coaching.

Canonical Python-authored evaluation, history, progression, generation, and
adaptation fixtures are consumed by all four implementations under the shared
comparison policy. Native timestamp comparisons are offset-aware and exclude
future observations.

The fixture oracle is `fixtures/cross-language/`; Python remains the semantic
oracle. Swift, Kotlin, and R consume the same canonical fixtures.

## Required setup and localized instructions

v1.20 adds a canonical `requiredSetup` array to every exercise and a
multilingual equipment catalog under `metadata.equipment`. All four engines
expose alias normalization, capability implications, exact-inventory filtering,
partial-match filtering, and recommendation ranking. `requiredSetup` uses
canonical IDs; upstream `source.equipment` remains preserved for compatibility.

Each exercise also exposes localized instruction arrays under
`localizedInstructions`. Resolution is `requested locale -> base language ->
en`. Instruction translations are machine translated, provisional, and
explicitly flagged; consumers must not present them as native-reviewed. See
[Required setup and restricted-gym search](REQUIRED-SETUP.md).

## Localized exercise names

The v1.19.0 database preserves canonical English exercise IDs while exposing
locale-specific `preferred`, `aliases`, `searchOnly`, `sourceRefs`, and
`reviewStatus` values. Supported locale tags are:

`en`, `es`, `de`, `zh-Hans`, `zh-Hant`, `pt-BR`, `fr`, `ja`, `ko`, `hi`, `ar`,
`he`, `ru`, `nl`, and `it`.

Python `Database`, Swift `FEDatabase`, and Kotlin `Database` provide preferred
name, alias, and locale-aware search helpers. Locale resolution is
`requested locale -> base language -> en`; Chinese region tags select the
appropriate Simplified or Traditional script. Canonical IDs remain the stable
research key, so localized display names never replace identity.
