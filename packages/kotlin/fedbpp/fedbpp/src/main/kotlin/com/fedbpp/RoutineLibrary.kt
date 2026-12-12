package com.fedbpp

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

/** A published reference cited by a routine's evidence annotation. */
@Serializable data class RoutineCitation(
    val citationId: String,
    val authors: String,
    val year: Int,
    val title: String,
    val source: String,
    val url: String,
    val doi: String? = null,
    val evidenceType: String
)

/**
 * How a routine is grounded in the cited literature.
 * `evidence_based_principles` means the exact routine was not tested as one
 * protocol; the cited research supports the programming principles it applies.
 */
@Serializable data class RoutineEvidence(
    val basis: String,
    val claim: String,
    val principles: List<String> = emptyList(),
    val citations: List<RoutineCitation>
) {
    val isDirectlyStudied: Boolean
        get() = basis == "direct_protocol_trial" || basis == "direct_comparison_trial"
}

/** A plan that belongs to a routine and how its scheme is selected. */
@Serializable data class RoutinePlanReference(
    val planId: String,
    val schemeSelection: String
)

/** One evidence-annotated reference routine. */
@Serializable data class ReferenceRoutine(
    val routineId: String,
    val revisionId: String,
    val name: String,
    val summary: String,
    val category: String,
    val tags: List<String> = emptyList(),
    val notes: String? = null,
    val evidence: RoutineEvidence,
    val plans: List<RoutinePlanReference>
)

/**
 * The bundled evidence-annotated routine library. Plans are ordinary DB++
 * [WorkoutPlan] documents, so callers can feed them directly into PLAN
 * analysis, evaluation, and generation-aware app flows.
 */
@Serializable data class RoutineLibrary(
    val schemaVersion: String,
    val libraryVersion: String,
    val description: String? = null,
    val routines: List<ReferenceRoutine>,
    val plans: List<WorkoutPlan>
) {
    fun plan(planId: String): WorkoutPlan? = plans.firstOrNull { it.planId == planId }

    fun routine(routineId: String): ReferenceRoutine? =
        routines.firstOrNull { it.routineId == routineId }

    fun routineForPlan(planId: String): ReferenceRoutine? =
        routines.firstOrNull { routine -> routine.plans.any { it.planId == planId } }

    fun plansFor(routineId: String): List<WorkoutPlan> =
        routine(routineId)?.plans?.mapNotNull { plan(it.planId) } ?: emptyList()

    companion object {
        private val json = Json { ignoreUnknownKeys = true }

        fun load(text: String): RoutineLibrary = json.decodeFromString(text)

        fun bundled(): RoutineLibrary {
            val stream = RoutineLibrary::class.java.classLoader
                .getResourceAsStream("workout-routines.json")
                ?: error("workout-routines.json is not packaged")
            return stream.use { load(it.bufferedReader().readText()) }
        }
    }
}
