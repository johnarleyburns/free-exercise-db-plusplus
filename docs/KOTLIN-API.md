# Kotlin API

The Kotlin package is a plain JVM module for Android applications, server-side
JVM code, command-line tools, and unit tests. The semantic core is offline,
deterministic, independent of the Android SDK, and bundles canonical resources.

## Installation and facade

Run `./packages/kotlin/fedbpp/gradlew --no-daemon test --project-dir packages/kotlin/fedbpp`.
Applications can depend on the `fedbpp` module or its JVM artifact. The
application boundary is `TrainingRequest` plus the extension
`engine.processTrainingRequest(request)`; it uses the same explicit operation
names and result statuses as the Python, Swift, and R facades.

```kotlin
import com.fedbpp.*
import java.time.Instant

val engine = TrainingEngine.bundled()
val intent = WorkoutIntent(
    goal = "hypertrophy",
    environment = "commercial_gym",
    schedule = WorkoutSchedule(
        cycleLengthDays = 7,
        sessionsPerCycle = IntRangeValue(target = 5),
        preferredWeekdays = listOf("monday", "tuesday", "wednesday", "thursday", "saturday")
    )
)
val resolution = engine.resolveIntent(intent)
val generated = engine.generatePlanFromIntent(intent)
val plan = generated.generation?.plan
val evaluation = plan?.let { engine.evaluatePlan(it) }
```

Exercise display names and search are locale-aware and use the same BCP-47
tags Android exposes for per-app language preferences:

```kotlin
val database = Database.bundled()
val locale = Locale.forLanguageTag("es-MX")
val bench = database.findExercises("banca", locale).first()
val displayName = bench.preferredName(locale)
```

Use `exerciseId` as the stable persisted/research identity; localized names are
display and search fields with deterministic base-language and English fallback.

For transport-neutral JSON, decode a request with kotlinx.serialization and
dispatch it explicitly:

```kotlin
val request = TrainingRequest(
    requestId = "request-1", operation = TrainingOperation.GENERATE_FROM_INTENT,
    intent = intent, asOf = "2026-08-28T12:00:00Z"
)
val result = engine.processTrainingRequest(request)
when (result.status) {
    "needs_clarification" -> println(result.missingInformation)
    "generated", "generated_with_target_gaps" -> println(result.plan)
    "invalid", "unsatisfiable" -> println(result.issues)
    else -> println(result.status)
}
```

The facade also exposes `validateIntent`, `deriveTrainingState`,
`suggestProgression`, and `adaptPlan`. Normal application inputs and results are
typed Kotlin models; raw JSON overloads are interoperability escape hatches.

## History, state, and adaptation

Use `java.time.Instant` for `asOf`. History filtering is instant-based,
including offset-aware timestamps and future observations.

```kotlin
val state = engine.deriveTrainingState(
    history, Instant.parse("2026-08-28T12:00:00Z"), target = target
)
val decisions = engine.suggestProgression(plan!!, state)
val adapted = engine.adaptPlan(
    PlanAdaptationRequest(profile, target, plan, history, state,
        Instant.parse("2026-08-28T12:00:00Z"))
)
```

Adaptation proposes a revision and does not activate or mutate the supplied
plan.

For a complete external consumer, see
[`examples/app-integration/kotlin/src/main/kotlin/AppIntegration.kt`](../examples/app-integration/kotlin/src/main/kotlin/AppIntegration.kt).
It decodes the canonical persisted application request, derives state, inspects
progression, and explicitly submits `ADAPT_PLAN`, including normal
`no_change`, proposal, insufficient-data, and invalid status handling.

## Serialization, resources, and boundaries

Use `kotlinx.serialization` serializers on the public data classes.
`WorkoutPlan` and `PlanEvaluation` preserve canonical JSON documents so
optional fields, null/missing distinctions, provenance, and array order survive
round trips. `TrainingEngine.bundled()` loads package resources directly; no
repository-relative path or network connection is required.

Identical inputs, database, policy, and timestamps produce stable semantic
JSON. The core uses no current time, random IDs, Python, subprocesses,
reflection-required behavior, network, LLM, or Android classes. Android-only
adapters belong in the application layer.

## Evidence-annotated reference routines

`RoutineLibrary.bundled()` loads the packaged catalog. Each routine keeps its
evidence basis and citations next to its PLAN references:

```kotlin
val routines = RoutineLibrary.bundled()
val group = routines.routineForPlan("preset-push")
group?.evidence?.citations?.forEach { println(it.title) }
val plans = routines.plansFor("split-templates")
```

Plans are ordinary `WorkoutPlan` documents. See
[Evidence-annotated reference routines](WORKOUT-ROUTINES.md).
