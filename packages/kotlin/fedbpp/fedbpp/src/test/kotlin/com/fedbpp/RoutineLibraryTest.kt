package com.fedbpp

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

class RoutineLibraryTest {
    @Test fun bundledLibraryLoadsEveryRoutineAndPlan() {
        val library = RoutineLibrary.bundled()
        assertEquals("0.1.0", library.schemaVersion)
        assertEquals("1.0.0", library.libraryVersion)
        assertEquals(9, library.routines.size)
        assertEquals(35, library.plans.size)
    }

    @Test fun everyRoutineResolvesPlansAndCitations() {
        val library = RoutineLibrary.bundled()
        for (routine in library.routines) {
            assertTrue(routine.plans.isNotEmpty(), routine.routineId)
            assertTrue(routine.evidence.citations.isNotEmpty(), routine.routineId)
            assertTrue(routine.evidence.claim.isNotBlank(), routine.routineId)
            for (reference in routine.plans) {
                assertNotNull(library.plan(reference.planId), reference.planId)
                assertTrue(reference.schemeSelection in setOf("fixed", "choose_at_start"))
            }
        }
    }

    @Test fun routineLookupAndDirectEvidenceAreCorrect() {
        val library = RoutineLibrary.bundled()
        assertEquals("split-templates", library.routineForPlan("preset-push")?.routineId)
        assertEquals(7, library.plansFor("split-templates").size)
        assertTrue(library.routine("daily-undulating-periodization")!!.evidence.isDirectlyStudied)
        assertTrue(library.routine("olympic-weightlifting")!!.evidence.isDirectlyStudied)
        assertFalse(library.routine("five-by-five")!!.evidence.isDirectlyStudied)
    }

    @Test fun everyPlanUsesStableExerciseIds() {
        val library = RoutineLibrary.bundled()
        val database = Database.bundled()
        for (plan in library.plans) {
            for (session in plan.sessions) {
                for (exercise in session.exercises) {
                    val id = assertNotNull(exercise.exerciseId, plan.planId)
                    database.getExercise(id)
                }
            }
        }
    }
}
