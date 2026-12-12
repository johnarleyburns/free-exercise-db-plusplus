import XCTest
@testable import FreeExerciseDBPlusPlus

final class RoutineLibraryTests: XCTestCase {
  func testBundledLibraryLoadsEveryRoutineAndPlan() throws {
    let library = try RoutineLibrary.bundled()
    XCTAssertEqual(library.schemaVersion, "0.1.0")
    XCTAssertEqual(library.libraryVersion, "1.0.0")
    XCTAssertEqual(library.routines.count, 9)
    XCTAssertEqual(library.plans.count, 35)
  }

  func testEveryRoutineResolvesItsPlansAndCitations() throws {
    let library = try RoutineLibrary.bundled()
    for routine in library.routines {
      XCTAssertFalse(routine.plans.isEmpty, routine.routineId)
      XCTAssertFalse(routine.evidence.citations.isEmpty, routine.routineId)
      XCTAssertFalse(routine.evidence.claim.isEmpty, routine.routineId)
      XCTAssertFalse(routine.evidence.basis.isEmpty, routine.routineId)
      for reference in routine.plans {
        XCTAssertNotNil(library.plan(for: reference.planId), reference.planId)
        XCTAssertTrue(["fixed", "choose_at_start"].contains(reference.schemeSelection))
      }
    }
  }

  func testPublishedPlanIDsStayStable() throws {
    let library = try RoutineLibrary.bundled()
    let expected: Set<String> = [
      "preset-5x5-1a", "preset-5x5-1b", "preset-5x5-2a", "preset-5x5-2b",
      "preset-push", "preset-pull", "preset-legs", "preset-upper", "preset-lower",
      "preset-chest", "preset-back-bi",
      "preset-cali-push", "preset-cali-pull", "preset-cali-legs",
      "preset-oly-snatch", "preset-oly-cj", "preset-oly-mixed",
      "preset-531-squat", "preset-531-bench", "preset-531-deadlift", "preset-531-press",
      "preset-dup-heavy", "preset-dup-hypertrophy", "preset-dup-power",
      "preset-lp-w1", "preset-lp-w2", "preset-lp-w3", "preset-lp-w4",
      "preset-cluster",
      "preset-ppl-push-a", "preset-ppl-pull-a", "preset-ppl-legs-a",
      "preset-ppl-push-b", "preset-ppl-pull-b", "preset-ppl-legs-b",
    ]
    XCTAssertEqual(Set(library.plans.map(\.planId)), expected)
  }

  func testEveryPlanUsesARealExerciseAndOrderedPrescriptions() throws {
    let library = try RoutineLibrary.bundled()
    let database = try FEDatabase.bundled()
    for plan in library.plans {
      XCTAssertFalse(plan.sessions.isEmpty, plan.planId)
      for session in plan.sessions {
        XCTAssertFalse(session.exercises.isEmpty, plan.planId)
        for exercise in session.exercises {
          let id = try XCTUnwrap(exercise.exerciseId, plan.planId)
          XCTAssertNoThrow(try database.getExercise(id), "\(plan.planId): \(id)")
          XCTAssertNotNil(exercise.order, plan.planId)
        }
      }
    }
  }

  func testRoutineLookupAndFlexibleSchemeSelection() throws {
    let library = try RoutineLibrary.bundled()
    let routine = try XCTUnwrap(library.routine(for: "preset-push"))
    XCTAssertEqual(routine.routineId, "split-templates")
    XCTAssertEqual(library.plans(for: routine.routineId).count, 7)
    let flexible = try XCTUnwrap(routine.plans.first { $0.planId == "preset-push" })
    XCTAssertEqual(flexible.schemeSelection, "choose_at_start")
    let fixed = try XCTUnwrap(routine.plans.first { $0.planId == "preset-upper" })
    XCTAssertEqual(fixed.schemeSelection, "choose_at_start")
  }

  func testDirectlyStudiedRoutinesAreMarkedConservatively() throws {
    let library = try RoutineLibrary.bundled()
    let byId = Dictionary(uniqueKeysWithValues: library.routines.map { ($0.routineId, $0) })
    XCTAssertTrue(try XCTUnwrap(byId["daily-undulating-periodization"]).evidence.isDirectlyStudied)
    XCTAssertTrue(try XCTUnwrap(byId["olympic-weightlifting"]).evidence.isDirectlyStudied)
    XCTAssertFalse(try XCTUnwrap(byId["five-by-five"]).evidence.isDirectlyStudied)
    XCTAssertFalse(try XCTUnwrap(byId["five-three-one"]).evidence.isDirectlyStudied)
  }
}
