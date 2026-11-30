import XCTest

@testable import FreeExerciseDBPlusPlus

/// Locate the repository from either a SwiftPM test bundle or a direct CLI run.
/// SwiftPM may launch the XCTest binary outside the checkout, so the process
/// working directory alone is not a reliable fixture anchor.
func repositoryRoot() -> URL {
  let candidates = [
    URL(fileURLWithPath: #filePath),
    URL(fileURLWithPath: FileManager.default.currentDirectoryPath),
  ]
  if let root = candidates.lazy
    .flatMap({ url in sequence(first: url, next: { $0.deletingLastPathComponent() }) })
    .first(where: { url in
      FileManager.default.fileExists(atPath: url.appendingPathComponent("free-exercise-db-plusplus.json").path)
        && FileManager.default.fileExists(atPath: url.appendingPathComponent("fixtures/cross-language").path)
    }) {
    return root
  }
  fatalError("Unable to locate the Free Exercise DB++ repository fixtures")
}

final class FreeExerciseDBPlusPlusTests: XCTestCase {
  func testEngineValueCanCrossConcurrencyBoundary() async throws {
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    let count = await Task.detached { engine.database.count }.value
    XCTAssertEqual(count, 0)
  }

  func testTrainingStateExcludesFutureWorkoutOnSameUTCDate() throws {
        let history: JSONValue = .object([
            "subjectId": .string("s"), "plans": .array([]), "planActivations": .array([]),
            "workouts": .array([
                .object(["startTime": .string("2026-08-25T11:00:00Z"), "exercises": .array([.object(["exerciseId": .string("before"), "sets": .array([.object(["completed": .bool(true)])])])])]),
                .object(["startTime": .string("2026-08-25T13:00:00Z"), "exercises": .array([.object(["exerciseId": .string("after"), "sets": .array([.object(["completed": .bool(true)])])])])])
            ])
        ])
        XCTAssertEqual(Set(deriveTrainingState(history, asOf: "2026-08-25T12:00:00Z").objectValue!["exerciseState"]!.objectValue!.keys), Set(["before"]))
    }

  func testDatabaseLoadsAndQueries() throws {
    let root = repositoryRoot()
    let db = try FEDatabase.load(url: root.appendingPathComponent("free-exercise-db-plusplus.json"))
    XCTAssertGreaterThan(db.count, 800)
    XCTAssertEqual(try db.getExercise("Bench_Dips").exerciseId, "Bench_Dips")
    XCTAssertFalse(db.findExercises(containing: "bench").isEmpty)
    XCTAssertTrue(db.exercisesForMovementPattern("horizontal_press").contains { $0.exerciseId == "Barbell_Bench_Press_-_Medium_Grip" })
    XCTAssertTrue(db.exercisesForEquipment("barbell").contains { $0.exerciseId == "Barbell_Bench_Press_-_Medium_Grip" })
  }

  func testRequiredSetupAliasesAndRestrictedGymSearch() throws {
    let root = repositoryRoot()
    let db = try FEDatabase.load(url: root.appendingPathComponent("free-exercise-db-plusplus.json"))
    XCTAssertEqual(try db.getExercise("Pullups").requiredSetupIDs, ["pull_up_bar"])
    XCTAssertEqual(Set(try db.getExercise("Barbell_Bench_Press_-_Medium_Grip").requiredSetupIDs), ["barbell", "bench", "squat_rack"])
    XCTAssertEqual(db.normalizeEquipment("pullup bar"), "pull_up_bar")
    XCTAssertEqual(db.normalizeEquipment("PULL-UP BAR"), "pull_up_bar")
    XCTAssertEqual(db.normalizeEquipment("dumbbells"), "dumbbell")
    XCTAssertEqual(db.equipmentLabel("pull_up_bar", locale: Locale(identifier: "es")), "Barra de dominadas")

    let inventory: Set<String> = ["dumbbell", "bench"]
    let recommended = Set(db.recommendExercises(availableEquipment: inventory).map(\.exerciseId))
    XCTAssertTrue(recommended.contains("Dumbbell_Bench_Press"))
    XCTAssertTrue(recommended.contains("Pushups"))
    XCTAssertFalse(recommended.contains("Barbell_Bench_Press_-_Medium_Grip"))
    XCTAssertFalse(recommended.contains("Pullups"))
    let search = db.findExercises(containing: "press", availableEquipment: inventory)
    XCTAssertTrue(search.contains { $0.exerciseId == "Dumbbell_Bench_Press" })
    XCTAssertFalse(search.contains { $0.exerciseId == "Barbell_Bench_Press_-_Medium_Grip" })
  }

  func testLocalizedInstructionsHaveFallback() throws {
    let root = repositoryRoot()
    let db = try FEDatabase.load(url: root.appendingPathComponent("free-exercise-db-plusplus.json"))
    let exercise = try db.getExercise("Pullups")
    XCTAssertEqual(exercise.instructions(for: Locale(identifier: "es")).count, exercise.instructions(for: Locale(identifier: "en")).count)
    XCTAssertTrue(exercise.instructions(for: Locale(identifier: "es")).joined(separator: " ").lowercased().contains("barra"))
    XCTAssertEqual(exercise.localizedInstructionEntry(for: Locale(identifier: "es"))?.machineTranslated, true)
    XCTAssertEqual(exercise.instructions(for: Locale(identifier: "xx-YY")), exercise.instructions(for: Locale(identifier: "en")))
  }

  func testOffsetAwareTimestampParsingAndFutureBoundaries() throws {
    XCTAssertNotNil(parseOffsetAwareTimestamp("2026-08-25T12:00:00Z"))
    XCTAssertEqual(parseOffsetAwareTimestamp("2026-08-25T12:00:00-05:00")?.offsetSeconds, -18_000)
    XCTAssertEqual(parseOffsetAwareTimestamp("2026-08-25T12:00:00-04:00")?.offsetSeconds, -14_400)
    XCTAssertNil(parseOffsetAwareTimestamp("2026-08-25T12:00:00"))
    let history: JSONValue = .object([
      "subjectId": .string("s"), "workouts": .array([
        .object(["sessionId": .string("before"), "startTime": .string("2026-08-25T15:30:00Z"), "exercises": .array([])]),
        .object(["sessionId": .string("after"), "startTime": .string("2026-08-25T16:30:00Z"), "exercises": .array([])])
      ])
    ])
    let state = deriveTrainingState(history, asOf: "2026-08-25T12:00:00-04:00")
    XCTAssertEqual(state.objectValue?["provenance"]?.objectValue?["asOf"], .string("2026-08-25T12:00:00-04:00"))
    XCTAssertEqual(parseOffsetAwareTimestamp("2026-08-25T15:30:00Z")!.date < parseOffsetAwareTimestamp("2026-08-25T12:00:00-04:00")!.date, true)
    XCTAssertEqual(parseOffsetAwareTimestamp("2026-08-25T16:30:00Z")!.date > parseOffsetAwareTimestamp("2026-08-25T12:00:00-04:00")!.date, true)
  }

  func testOffsetAwareTimestampHandlesDSTAdjacentInstantBoundary() throws {
    let history: JSONValue = .object([
      "subjectId": .string("s"), "workouts": .array([
        .object(["sessionId": .string("before"), "startTime": .string("2026-03-08T06:00:00Z"), "exercises": .array([])]),
        .object(["sessionId": .string("after"), "startTime": .string("2026-03-08T07:00:00Z"), "exercises": .array([])])
      ])
    ])
    let state = deriveTrainingState(history, asOf: "2026-03-08T01:30:00-05:00")
    XCTAssertEqual(state.objectValue?["historyWindow"]?.objectValue?["start"], .string("2026-02-09"))
    XCTAssertEqual(parseOffsetAwareTimestamp("2026-03-08T06:00:00Z")!.date < parseOffsetAwareTimestamp("2026-03-08T01:30:00-05:00")!.date, true)
    XCTAssertEqual(parseOffsetAwareTimestamp("2026-03-08T07:00:00Z")!.date > parseOffsetAwareTimestamp("2026-03-08T01:30:00-05:00")!.date, true)
  }

  func testTypedTrainingStateContainsCompletePartMEnvelope() throws {
    let history = TrainingHistory(subjectId: "state-subject")
    let state = try TrainingEngine(database: FEDatabase(exercises: [:])).deriveTrainingState(history, asOf: "2026-08-27T12:00:00-04:00")
    XCTAssertEqual(state.stateVersion, "0.1.0")
    XCTAssertEqual(state.subjectId, "state-subject")
    XCTAssertEqual(state.asOf, "2026-08-27T12:00:00-04:00")
    XCTAssertEqual(state.historyWindow["type"], JSONValue.string("last_28_days"))
    XCTAssertEqual(state.activePlan.count, 0)
    XCTAssertEqual(state.exerciseState.count, 0)
    XCTAssertEqual(state.familyState.count, 0)
    XCTAssertEqual(state.muscleState.count, 0)
    XCTAssertEqual(state.adherenceState["sessionAdherence"], JSONValue.array([]))
    XCTAssertEqual(state.adherenceState["exercisePrescriptionAdherence"], JSONValue.array([]))
    XCTAssertEqual(state.sessionState.count, 0)
    XCTAssertEqual(state.provenance["asOf"], JSONValue.string("2026-08-27T12:00:00-04:00"))
  }

  func testTrainingStateSupportsPythonWindowModes() throws {
    let history: JSONValue = .object(["subjectId": .string("s"), "workouts": .array([
      .object(["startTime": .string("2026-08-20T12:00:00Z"), "exercises": .array([.object(["exerciseId": .string("old"), "sets": .array([])])])]),
      .object(["startTime": .string("2026-08-25T12:00:00Z"), "exercises": .array([.object(["exerciseId": .string("recent"), "sets": .array([])])])])
    ])])
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    let recent = engine.deriveTrainingState(history, asOf: "2026-08-27T12:00:00Z", window: .last7Days)
    XCTAssertEqual(recent.objectValue?["historyWindow"]?.objectValue?["type"], JSONValue.string("last_7_days"))
    XCTAssertEqual(recent.objectValue?["historyWindow"]?.objectValue?["start"], JSONValue.string("2026-08-21"))
    let custom = engine.deriveTrainingState(history, asOf: "2026-08-27T12:00:00Z", window: .custom(start: "2026-08-20", end: "2026-08-25"))
    XCTAssertEqual(custom.objectValue?["historyWindow"]?.objectValue?["type"], JSONValue.string("custom_date_range"))
    XCTAssertEqual(custom.objectValue?["historyWindow"]?.objectValue?["end"], JSONValue.string("2026-08-25"))
  }

  func testTrainingStateComputesCurrentCycleAndPhaseWindows() throws {
    let history: JSONValue = .object([
      "subjectId": .string("s"),
      "plans": .array([.object(["planId": .string("p"), "revisionId": .string("r"), "cycle": .object(["lengthDays": .number(7)]), "phases": .array([
        .object(["phaseId": .string("base"), "durationCycles": .number(2)]),
        .object(["phaseId": .string("build"), "durationCycles": .number(2)])
      ]), "sessions": .array([])])]),
      "planActivations": .array([.object(["planId": .string("p"), "revisionId": .string("r"), "effectiveFrom": .string("2026-08-01T00:00:00Z")])])
    ])
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    let cycle = engine.deriveTrainingState(history, asOf: "2026-08-27T12:00:00Z", window: .currentPlanCycle)
    XCTAssertEqual(cycle.objectValue?["historyWindow"]?.objectValue?["start"], JSONValue.string("2026-08-22"))
    XCTAssertEqual(cycle.objectValue?["historyWindow"]?.objectValue?["end"], JSONValue.string("2026-08-27"))
    let phase = engine.deriveTrainingState(history, asOf: "2026-08-27T12:00:00Z", window: .currentPhase)
    XCTAssertEqual(phase.objectValue?["historyWindow"]?.objectValue?["type"], JSONValue.string("current_phase"))
    XCTAssertEqual(phase.objectValue?["historyWindow"]?.objectValue?["start"], JSONValue.string("2026-08-15"))
    XCTAssertEqual(phase.objectValue?["historyWindow"]?.objectValue?["end"], JSONValue.string("2026-08-27"))
  }

  func testActivePlanResolutionIsOrderIndependentAndHonorsReferences() throws {
    let plan1 = WorkoutPlan(schemaVersion: "0.2.0", planId: "p", revisionId: "r1", name: nil, cycle: PlanCycle(lengthDays: 7), phases: nil, sessions: [])
    let plan2 = WorkoutPlan(schemaVersion: "0.2.0", planId: "p", revisionId: "r2", name: nil, cycle: PlanCycle(lengthDays: 7), phases: nil, sessions: [])
    let history = TrainingHistory(subjectId: "s", plans: [plan2, plan1], planActivations: [
      PlanActivation(planId: "p", revisionId: "r2", effectiveFrom: "2026-08-20T00:00:00Z"),
      PlanActivation(planId: "p", revisionId: "r1", effectiveFrom: "2026-08-01T00:00:00Z", effectiveTo: "2026-08-20T00:00:00Z")
    ])
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    XCTAssertEqual(try engine.activePlan(in: history, asOf: "2026-08-25T12:00:00Z")?.revisionId, "r2")
    let actual = Workout(schemaVersion: "0.3.0", sessionId: "w", startTime: "2026-08-10T12:00:00Z", exercises: [], planReference: PlanReference(planId: "p", revisionId: "r1", planSessionId: nil))
    XCTAssertEqual(try engine.resolvePlan(for: actual, in: history, asOf: "2026-08-25T12:00:00Z")?.revisionId, "r1")
  }

  func testActivePlanResolutionRejectsOverlappingActivations() throws {
    let plans = [
      WorkoutPlan(schemaVersion: "0.2.0", planId: "p", revisionId: "r1", name: nil, cycle: PlanCycle(lengthDays: 7), phases: nil, sessions: []),
      WorkoutPlan(schemaVersion: "0.2.0", planId: "p", revisionId: "r2", name: nil, cycle: PlanCycle(lengthDays: 7), phases: nil, sessions: [])
    ]
    let history = TrainingHistory(subjectId: "s", plans: plans, planActivations: [
      PlanActivation(planId: "p", revisionId: "r1", effectiveFrom: "2026-08-01T00:00:00Z"),
      PlanActivation(planId: "p", revisionId: "r2", effectiveFrom: "2026-08-10T00:00:00Z")
    ])
    XCTAssertThrowsError(try TrainingEngine(database: FEDatabase(exercises: [:])).activePlan(in: history, asOf: "2026-08-15T00:00:00Z"))
  }

  func testExerciseStatePreservesPythonPerformanceFields() throws {
    let root = repositoryRoot()
    let history = try JSONDecoder().decode(JSONValue.self, from: Data(contentsOf: root.appendingPathComponent("fixtures/cross-language/history/input.json")))
    let state = deriveTrainingState(history, asOf: "2026-08-27T12:00:00-04:00")
    let exercise = state.objectValue?["exerciseState"]?.objectValue?["Barbell_Bench_Press_-_Medium_Grip"]?.objectValue
    XCTAssertEqual(exercise?["recentSessionCount"], JSONValue.number(1))
    XCTAssertEqual(exercise?["recentCompletedSetCount"], JSONValue.number(1))
    XCTAssertEqual(exercise?["recentReps"], JSONValue.array([.number(8)]))
    XCTAssertEqual(exercise?["recentSetTypes"], JSONValue.array([.string("working")]))
    XCTAssertEqual(exercise?["latestPerformance"]?.objectValue?["sessionId"], .string("history-workout"))
    XCTAssertEqual(exercise?["lastPrescription"]?.objectValue?["prescriptionId"], .string("history-rx"))
    XCTAssertEqual(exercise?["substitutionCount"], JSONValue.number(0))
    XCTAssertEqual(exercise?["unplannedCount"], JSONValue.number(0))
    let adherence = state.objectValue?["adherenceState"]?.objectValue
    if case .array(let sessions)? = adherence?["sessionAdherence"] { XCTAssertEqual(sessions.count, 5) } else { XCTFail("missing session adherence") }
    if case .array(let rows)? = adherence?["exercisePrescriptionAdherence"], let row = rows.first(where: { $0.objectValue?["match_status"] == .string("unplanned_addition") })?.objectValue {
      XCTAssertEqual(row["match_status"], .string("unplanned_addition"))
      XCTAssertEqual(row["actual_sets"], .number(1))
    } else { XCTFail("missing exercise adherence") }
    XCTAssertEqual(adherence?["substitutionAdjustedCompletion"], .number(0))
    XCTAssertEqual(adherence?["unplannedSets"], .number(1))
  }

  func testAdherencePreservesDistinctMissingnessStates() throws {
    let history: JSONValue = .object(["subjectId": .string("s"), "plans": .array([.object(["planId": .string("p"), "revisionId": .string("r"), "cycle": .object(["lengthDays": .number(7)]), "sessions": .array([.object(["planSessionId": .string("s1"), "dayOffset": .number(0), "exercises": .array([.object(["prescriptionId": .string("rx"), "exerciseId": .string("known"), "sets": .number(1)])])])])])]), "planActivations": .array([.object(["planId": .string("p"), "revisionId": .string("r"), "effectiveFrom": .string("2026-08-01T00:00:00Z")])]), "workouts": .array([.object(["sessionId": .string("w"), "startTime": .string("2026-08-22T12:00:00Z"), "planReference": .object(["planId": .string("p"), "revisionId": .string("r"), "planSessionId": .string("s1")]), "exercises": .array([.object(["exerciseId": .string("extra"), "sets": .array([])]), .object(["exerciseId": .string("other"), "exercisePrescriptionId": .string("wrong"), "sets": .array([])])])])])])
    let state = deriveTrainingState(history, asOf: "2026-08-27T12:00:00Z")
    guard case .array(let rows)? = state.objectValue?["adherenceState"]?.objectValue?["exercisePrescriptionAdherence"] else { return XCTFail("missing adherence rows") }
    XCTAssertTrue(rows.contains { $0.objectValue?["match_status"] == .string("missing_prescription") })
    XCTAssertTrue(rows.contains { $0.objectValue?["match_status"] == .string("unplanned_addition") })
    XCTAssertTrue(rows.contains { $0.objectValue?["match_status"] == .string("unable_to_match") })
  }

  func testFamilyStateUsesMembershipWithoutInferringSubstitution() throws {
    let relationships = ExerciseRelationships(schemaVersion: "1.0.0", families: ["press": ExerciseFamily(familyId: "press", name: "Press", aliases: [])], relationships: [ExerciseRelationship(sourceExerciseId: "planned", targetExerciseId: nil, familyId: "press", relationship: "member_of_family", dimensions: [:], confidence: "high"), ExerciseRelationship(sourceExerciseId: "actual", targetExerciseId: nil, familyId: "press", relationship: "member_of_family", dimensions: [:], confidence: "high")])
    let history: JSONValue = .object(["subjectId": .string("s"), "workouts": .array([.object(["sessionId": .string("w"), "startTime": .string("2026-08-20T12:00:00Z"), "exercises": .array([.object(["exerciseId": .string("actual"), "sets": .array([])])])])])])
    let state = deriveTrainingState(history, asOf: "2026-08-27T12:00:00Z", relationships: relationships)
    let family = state.objectValue?["familyState"]?.objectValue?["press"]?.objectValue
    XCTAssertEqual(family?["recentExerciseIds"], .array([.string("actual")]))
    XCTAssertEqual(family?["mostRecentExerciseId"], .string("actual"))
    XCTAssertEqual(family?["explicitSubstitutionCount"], .number(0))
  }

  func testMuscleStateUsesDatabaseCreditsAndExposureCounts() throws {
    let exercise = Exercise(exerciseId: "x", annotation: ExerciseAnnotation(direct: ["chest"], indirect: ["triceps"], stabilizers: ["shoulders"], volumeEligible: true), source: nil)
    let database = FEDatabase(metadata: ["setCredits": .object(["direct": .number(1), "indirect": .number(0.5), "stabilizer": .number(0)])], exercises: ["x": exercise])
    let history: JSONValue = .object(["subjectId": .string("s"), "workouts": .array([.object(["sessionId": .string("w"), "startTime": .string("2026-08-20T12:00:00Z"), "exercises": .array([.object(["exerciseId": .string("x"), "sets": .array([.object(["completed": .bool(true), "setType": .string("working")])])])])])])])
    let state = deriveTrainingState(history, asOf: "2026-08-27T12:00:00Z", database: database)
    let muscles = state.objectValue?["muscleState"]?.objectValue
    XCTAssertEqual(muscles?["chest"]?.objectValue?["directSets"], .number(1))
    XCTAssertEqual(muscles?["triceps"]?.objectValue?["effectiveSets"], .number(0.5))
    XCTAssertEqual(muscles?["shoulders"]?.objectValue?["effectiveSets"], .number(0))
    XCTAssertEqual(muscles?["chest"]?.objectValue?["exposures"], .number(1))
  }

  func testProgressionMatchesCanonicalTopRepsAndEffortBoundary() throws {
    let prescription: JSONValue = .object(["prescriptionId": .string("rx"), "exerciseId": .string("x"), "load": .object(["unit": .string("kg"), "value": .number(80)]), "reps": .object(["min": .number(6), "target": .number(8), "max": .number(10)]), "sets": .number(2), "effort": .object(["rir": .object(["target": .number(2)])])])
    let state: JSONValue = .object(["planContext": .object(["planId": .string("p"), "revisionId": .string("r")]), "lastActual": .object(["sets": .array([.object(["completed": .bool(true), "reps": .number(10), "rir": .number(2)]), .object(["completed": .bool(true), "reps": .number(10), "rir": .number(2)])])])])
    let result = applyProgressionPolicy("double-progression-v1", prescription: prescription, exerciseState: state, parameters: .object(["loadIncrement": .object(["unit": .string("kg"), "value": .number(2.5)])]))
    XCTAssertEqual(result.objectValue?["decisionType"], .string("increase_load"))
    XCTAssertEqual(result.objectValue?["after"]?.objectValue?["load"]?.objectValue?["value"], .number(82.5))
    XCTAssertEqual(result.objectValue?["reasonCodes"], .array([.string("EFFORT_WITHIN_TARGET"), .string("REP_TARGET_ACHIEVED")]))
    let tooHigh = state.objectValue.map { value -> JSONValue in var copy = value; copy["lastActual"] = .object(["sets": .array([.object(["completed": .bool(true), "reps": .number(10), "rir": .number(1)]), .object(["completed": .bool(true), "reps": .number(10), "rir": .number(2)])])]); return .object(copy) } ?? .null
    XCTAssertEqual(applyProgressionPolicy("double-progression-v1", prescription: prescription, exerciseState: tooHigh).objectValue?["reasonCodes"], .array([.string("EFFORT_TOO_HIGH")]))
  }

  func testProgressionCasesMatchPythonGoldenFixture() throws {
    let root = repositoryRoot()
    let input = try JSONDecoder().decode(JSONValue.self, from: Data(contentsOf: root.appendingPathComponent("fixtures/cross-language/progression/input.json")))
    let expected = try JSONDecoder().decode(JSONValue.self, from: Data(contentsOf: root.appendingPathComponent("fixtures/cross-language/progression/expected.json")))
    guard case .array(let cases)? = input.objectValue?["cases"], let parameters = input.objectValue?["parameters"] else { return XCTFail("invalid progression fixture") }
    for raw in cases {
      guard let item = raw.objectValue, case .string(let id)? = item["id"], let expectedItem = expected.objectValue?[id]?.objectValue, let prescription = item["prescription"], let state = item["state"] else { return XCTFail("invalid progression case") }
      let result = applyProgressionPolicy("double-progression-v1", prescription: prescription, exerciseState: state, parameters: parameters)
      XCTAssertEqual(result.objectValue?["decisionType"], expectedItem["decisionType"], id)
      XCTAssertEqual(result.objectValue?["reasonCodes"], expectedItem["reasonCodes"], id)
      XCTAssertEqual(result.objectValue?["after"], expectedItem["after"], id)
    }
  }

  func testTrainingEngineLoadsCanonicalBundledResources() throws {
    let engine = try TrainingEngine.bundled()
    XCTAssertGreaterThan(engine.database.count, 800)
    XCTAssertEqual(
      engine.relationships?.family(for: "Dumbbell_Bench_Press")?.familyId,
      "bench_press")
    XCTAssertNotNil(engine.database.metadata["schemaVersion"])
  }

  func testTypedCoreDomainDocumentsDecodeAndRoundTrip() throws {
    let root = repositoryRoot()
    let decoder = JSONDecoder()
    let target = try decoder.decode(VolumeTarget.self, from: Data(contentsOf: root.appendingPathComponent("examples/targets/example-hypertrophy.json")))
    XCTAssertEqual(target.muscles["chest"]?.min, 8)
    let profile = try decoder.decode(TrainingProfile.self, from: Data(contentsOf: root.appendingPathComponent("examples/plan-evaluation/profile-golden.json")))
    XCTAssertEqual(profile.availability?.minutesPerSession?.max, 60)
    let plan = try decoder.decode(WorkoutPlan.self, from: Data(contentsOf: root.appendingPathComponent("examples/plans/basic-upper-lower.json")))
    let history = TrainingHistory(subjectId: "opaque", plans: [plan], targets: [target])
    let roundTrip = try decoder.decode(TrainingHistory.self, from: JSONEncoder().encode(history))
    XCTAssertEqual(roundTrip, history)
  }

  func testTypedTrainingHistoryDecodesCanonicalActualLinkage() throws {
    let root = repositoryRoot()
    let decoder = JSONDecoder()
    let history = try decoder.decode(TrainingHistory.self, from: Data(contentsOf: root.appendingPathComponent("fixtures/cross-language/intent/history-aware/history.json")))
    XCTAssertEqual(history.subjectId, "fixture-subject")
    XCTAssertEqual(history.plans.first?.revisionId, "r1")
    XCTAssertEqual(history.planActivations.first?.effectiveFrom, "2026-08-01T00:00:00Z")
    XCTAssertEqual(history.workouts.first?.planReference?.planSessionId, "history-session")
    XCTAssertEqual(history.workouts.first?.exercises.first?.exercisePrescriptionId, "history-rx")
    XCTAssertEqual(history.workouts.first?.exercises.first?.sets.first?.setType, "working")
    XCTAssertEqual(history.plan(planId: "history-plan", revisionId: "r1")?.planId, "history-plan")
    XCTAssertEqual(history.activations(for: "history-plan").count, 1)
  }

  func testTypedActualSupportsSubstitutionAndUnplannedWork() throws {
    let root = repositoryRoot()
    let workout = try JSONDecoder().decode(Workout.self, from: Data(contentsOf: root.appendingPathComponent("examples/workouts/plan-linked.json")))
    XCTAssertEqual(workout.exercises[1].substitution?.plannedPrescriptionId, "upper-a-row")
    XCTAssertFalse(workout.exercises[1].isUnplanned)
    let unplanned = ExerciseObservation(exerciseId: "extra", order: 3, sets: [SetObservation(setNumber: 1, setType: "working", completed: true)])
    XCTAssertTrue(unplanned.isUnplanned)
  }
  func testSpecializedMuscleCatalogAliasesAndCredits() throws {
    let db = try FEDatabase.bundled()
    XCTAssertEqual(db.count, 938)
    XCTAssertTrue(db.findExercises(containing: "Side-Lying Dumbbell External Rotation").contains {
      $0.exerciseId == "External_Rotation"
    })
    XCTAssertTrue(db.findExercises(containing: "Banded March").contains {
      $0.exerciseId == "Hip_Flexion_with_Band"
    })
    let ids = ["Sit-Up", "Dumbbell_Scaption", "Standing_Toe_Raise"]
    let workout = Workout(
      schemaVersion: "0.2.0", sessionId: "specialized", startTime: "2026-11-16T00:00:00Z",
      exercises: ids.enumerated().map { index, id in
        ExerciseObservation(exerciseId: id, exerciseName: nil, order: index + 1, laterality: nil,
          sets: [SetObservation(setNumber: 1, setType: "working", completed: true)])
      })
    let credits = workout.effectiveSets(using: db)
    XCTAssertEqual(credits["hip_flexors"], 0.5)
    XCTAssertEqual(credits["rotator_cuff"], 0.5)
    XCTAssertEqual(credits["tibialis"], 1)
  }

  func testEffectiveSets() throws {
    let ex = Exercise(
      exerciseId: "x",
      annotation: ExerciseAnnotation(
        direct: ["chest"], indirect: ["triceps"], volumeEligible: true), source: nil)
    let db = FEDatabase(exercises: ["x": ex])
    let workout = Workout(
      schemaVersion: "0.2.0", sessionId: "s", startTime: "2026-01-01T00:00:00Z",
      exercises: [
        ExerciseObservation(
          exerciseId: "x", exerciseName: nil, order: 1, laterality: nil,
          sets: [
            SetObservation(setNumber: 1, setType: "working", completed: true),
            SetObservation(setNumber: 2, setType: "working", completed: false),
          ])
      ])
    XCTAssertEqual(workout.effectiveSets(using: db)["chest"], 1)
    XCTAssertEqual(workout.effectiveSets(using: db)["triceps"], 0.5)
  }
  func testRelationshipArtifactLookup() throws {
    let root = repositoryRoot()
    let relationships = try ExerciseRelationships.load(
      url: root.appendingPathComponent("exercise-relationships.json"))
    XCTAssertEqual(relationships.family(for: "Dumbbell_Bench_Press")?.familyId, "bench_press")
    XCTAssertTrue(
      relationships.members(of: "bench_press").contains("Barbell_Bench_Press_-_Medium_Grip"))
  }
  func testPlanConsumerDecodesPeriodizedPlan() throws {
    let root = repositoryRoot()
    let plan = try WorkoutPlan.load(
      url: root.appendingPathComponent("examples/plans/periodized-0.2.json"))
    XCTAssertEqual(plan.schemaVersion, "0.2.0")
    XCTAssertEqual(plan.phases?.count, 2)
    XCTAssertEqual(plan.sessions.first?.exercises.first?.plannedSets?.count, 3)
    let prescription = try XCTUnwrap(plan.sessions.first?.exercises.first)
    XCTAssertNil(prescription.load)
    XCTAssertNil(prescription.effort)
    XCTAssertEqual(prescription.setType, "working")
    XCTAssertEqual(prescription.laterality, "bilateral")
    XCTAssertEqual(prescription.notes, "Preserve bar path.")
    XCTAssertNotNil(prescription.progression)
    XCTAssertNotNil(prescription.plannedSets?.first?.effort)
    XCTAssertEqual(prescription.plannedSets?.first?.notes, "Controlled eccentric")
    let roundTrip = try JSONDecoder().decode(WorkoutPlan.self, from: JSONEncoder().encode(plan))
    XCTAssertEqual(roundTrip, plan)
    let database = try FEDatabase.load(
      url: root.appendingPathComponent("free-exercise-db-plusplus.json"))
    let coverage = plan.coverage(using: database)
    XCTAssertEqual(coverage.nativeCycle.effectiveSets["chest"], 5)
    XCTAssertEqual(coverage.normalized7Day.periodDays, 7)
    XCTAssertEqual(Set(coverage.phaseSpecific.keys), Set(["accumulation", "deload"]))
  }

  func testWorkoutIntentResolutionUsesCanonicalWeekdaysAndOverrides() throws {
    let root = repositoryRoot()
    let url = root.appendingPathComponent(
      "fixtures/cross-language/intent/flagship-5day-hypertrophy/input.json")
    let intent = try JSONDecoder().decode(WorkoutIntent.self, from: Data(contentsOf: url))
    let result = resolveIntent(intent)
    XCTAssertEqual(result.status, "resolved_with_defaults")
    XCTAssertEqual(result.goalPolicy?.policyId, "general-hypertrophy-v1")
    XCTAssertEqual(result.environmentPolicy, "commercial-gym-general-v1")
    XCTAssertEqual(result.defaultsApplied, ["goalPolicy", "planningPolicy", "environmentPolicy"])
    XCTAssertEqual(result.explicitOverrides, ExplicitOverrides())
    guard case .object(let profile)? = result.resolvedProfile,
      case .array(let offsets)? = (profile["availability"] ?? .null).objectValue?[
        "preferredDayOffsets"]
    else { return XCTFail("missing resolved day offsets") }
    XCTAssertEqual(offsets, [0, 1, 2, 3, 5].map { .number(Double($0)) })
  }

  func testWorkoutIntentTargetMergeAndValidationPreservePartialRanges() {
    let base: JSONValue = .object([
      "muscles": .object([
        "chest": .object(["min": .number(4), "target": .number(6), "max": .number(8)])
      ]), "frequency": .object(["muscles": .object(["chest": .object(["target": .number(2)])])]),
    ])
    let override: JSONValue = .object([
      "muscles": .object(["chest": .object(["target": .number(7)])]),
      "frequency": .object(["muscles": .object(["chest": .object(["min": .number(1)])])]),
    ])
    let merged = mergeTarget(base, override)
    XCTAssertEqual(
      merged.objectValue?["muscles"]?.objectValue?["chest"]?.objectValue?["min"], .number(4))
    XCTAssertEqual(
      merged.objectValue?["muscles"]?.objectValue?["chest"]?.objectValue?["target"], .number(7))
    XCTAssertEqual(
      merged.objectValue?["muscles"]?.objectValue?["chest"]?.objectValue?["max"], .number(8))
    XCTAssertEqual(
      validateTarget(
        .object([
          "movementPatterns": .object([
            "squat": .object(["minimumSets": .number(4), "targetSets": .number(2)])
          ])
        ])), ["movementPatterns.squat: target must not be below min"])
  }

  func testTrainingEngineTargetFacadePreservesPartialOverrideAndConflict() {
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    let base: JSONValue = .object(["muscles": .object(["chest": .object(["min": .number(4), "target": .number(6), "max": .number(8)])])])
    let override: JSONValue = .object(["muscles": .object(["chest": .object(["target": .number(7)])])])
    let merged = engine.mergeTarget(base, explicit: override)
    XCTAssertEqual(merged.objectValue?["muscles"]?.objectValue?["chest"]?.objectValue?["min"], .number(4))
    XCTAssertEqual(engine.validateTarget(.object(["muscles": .object(["chest": .object(["min": .number(8), "target": .number(4)])])])), ["muscles.chest: target must not be below min"])
  }

  func testWorkoutIntentGoalMismatchIsStructured() {
    let intent = WorkoutIntent(
      goal: "hypertrophy", requestedGoalPolicy: "general-strength-v1",
      environment: "commercial_gym",
      schedule: WorkoutSchedule(cycleLengthDays: 7, sessionsPerCycle: IntRange(target: 3)))
    let result = resolveIntent(intent)
    XCTAssertEqual(result.status, "invalid")
    XCTAssertEqual(result.conflicts.first?.code, "GOAL_POLICY_MISMATCH")
    XCTAssertEqual(result.explicitOverrides, ExplicitOverrides())
  }

  func testWorkoutIntentHistoryAndDraftHonorCanonicalWindowAndDays() throws {
    let root = repositoryRoot()
    let fixture = root.appendingPathComponent("fixtures/cross-language/intent/history-aware")
    let intent = try JSONDecoder().decode(WorkoutIntent.self, from: Data(contentsOf: fixture.appendingPathComponent("input.json")))
    let history = try JSONDecoder().decode(JSONValue.self, from: Data(contentsOf: fixture.appendingPathComponent("history.json")))
    let result = resolveIntent(intent, history: history, asOf: "2026-08-25T12:00:00Z")
    XCTAssertEqual(result.status, "resolved_with_defaults")
    XCTAssertEqual(result.generationOptions.objectValue?["trainingState"]?.objectValue?["activePlan"]?.objectValue?["revisionId"], .string("r1"))
    XCTAssertEqual(result.generationOptions.objectValue?["trainingState"]?.objectValue?["exerciseState"]?.objectValue?["Barbell_Bench_Press_-_Medium_Grip"]?.objectValue?["recentSessionCount"], .number(1))
    let database = try FEDatabase.load(url: root.appendingPathComponent("free-exercise-db-plusplus.json"))
    let flagship = try JSONDecoder().decode(WorkoutIntent.self, from: Data(contentsOf: root.appendingPathComponent("fixtures/cross-language/intent/flagship-5day-hypertrophy/input.json")))
    let generated = generatePlanFromIntent(flagship, database: database)
    let sessions: [JSONValue]
    if case .array(let values)? = generated.objectValue?["generation"]?.objectValue?["plan"]?.objectValue?["sessions"] { sessions = values } else { sessions = [] }
    XCTAssertEqual(sessions.compactMap { value in if case .number(let n)? = value.objectValue?["dayOffset"] { return Int(n) }; return nil }, [0, 1, 2, 3, 5])
  }

  func testTrainingEngineFacadeGeneratesIntentDraft() throws {
    let root = repositoryRoot()
    let database = try FEDatabase.load(url: root.appendingPathComponent("free-exercise-db-plusplus.json"))
    let intent = try JSONDecoder().decode(
      WorkoutIntent.self,
      from: Data(contentsOf: root.appendingPathComponent("fixtures/cross-language/intent/flagship-5day-hypertrophy/input.json")))
    let result = TrainingEngine(database: database).generatePlanFromIntent(intent)
    XCTAssertNotNil(result.objectValue?["resolution"])
    XCTAssertNotNil(result.objectValue?["generation"])
  }

  func testAllCanonicalResolutionFixtures() throws {
    let candidates = [
      URL(fileURLWithPath: #filePath),
      URL(fileURLWithPath: FileManager.default.currentDirectoryPath),
    ]
    let root = candidates.lazy
      .flatMap { url in sequence(first: url, next: { $0.deletingLastPathComponent() }) }
      .first { url in
        FileManager.default.fileExists(atPath: url.appendingPathComponent("free-exercise-db-plusplus.json").path)
          && FileManager.default.fileExists(atPath: url.appendingPathComponent("fixtures/cross-language/intent").path)
      }
    guard let root else { return }
    let database = try FEDatabase.load(url: root.appendingPathComponent("free-exercise-db-plusplus.json"))
    let decoder = JSONDecoder()
    let directories = try FileManager.default.contentsOfDirectory(at: root.appendingPathComponent("fixtures/cross-language/intent"), includingPropertiesForKeys: nil).filter { $0.hasDirectoryPath }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    for directory in directories {
      // History-aware intent has a dedicated end-to-end regression below;
      // this loop covers resolution-only fixture documents.
      if FileManager.default.fileExists(atPath: directory.appendingPathComponent("history.json").path) { continue }
      let intent = try decoder.decode(WorkoutIntent.self, from: Data(contentsOf: directory.appendingPathComponent("input.json")))
      let explicit = directory.appendingPathComponent("target.json")
      let target = FileManager.default.fileExists(atPath: explicit.path) ? try decoder.decode(JSONValue.self, from: Data(contentsOf: explicit)) : nil
      let result = resolveIntent(intent, database: database, target: target)
      let expected = try decoder.decode(JSONValue.self, from: Data(contentsOf: directory.appendingPathComponent("expected-resolution.json")))
      let actual = try decoder.decode(JSONValue.self, from: JSONEncoder().encode(result))
      XCTAssertEqual(actual, expected, directory.lastPathComponent)
    }
  }

  func testCoachDecisionPublicModelRoundTripsSchemaFields() throws {
    let decision = CoachDecision(
      decisionId: "decision-1", decisionType: "hold", policyId: "hold-v1", policyVersion: "1.0.0",
      planId: nil, revisionId: "revision-1", prescriptionId: "rx-1", exerciseId: "Bench_Dips",
      before: ["load": .object(["unit": .string("kg"), "value": .number(20)])],
      after: ["load": .object(["unit": .string("kg"), "value": .number(20)])],
      reasonCodes: ["POLICY_HOLD"], evidence: ["source": .string("test")],
      provenance: ["source": .string("swift-test")])
    XCTAssertTrue(decision.validationErrors().isEmpty)
    let encoded = try JSONEncoder().encode(decision)
    let object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    XCTAssertTrue(object.keys.contains("planId"))
    XCTAssertTrue(object["planId"] is NSNull)
    XCTAssertTrue(object.keys.contains("decisionId"))
    XCTAssertEqual(try JSONDecoder().decode(CoachDecision.self, from: encoded), decision)
  }

  func testProgressionEnvelopeDecodesAsCoachDecision() throws {
    let prescription: JSONValue = .object(["prescriptionId": .string("rx-1"), "exerciseId": .string("e-1")])
    let raw = applyProgressionPolicy("hold-v1", prescription: prescription, exerciseState: .object([:]))
    let decision = try JSONDecoder().decode(CoachDecision.self, from: JSONEncoder().encode(raw))
    XCTAssertEqual(decision.decisionType, "hold")
    XCTAssertEqual(decision.policyId, "hold-v1")
    XCTAssertEqual(decision.reasonCodes, ["POLICY_HOLD"])
  }

  func testProductionGeneratorReturnsEvaluatedResultEnvelope() throws {
    let root = repositoryRoot()
    let input = try JSONDecoder().decode(JSONValue.self, from: Data(contentsOf: root.appendingPathComponent("fixtures/cross-language/generation/input.json")))
    let database = try FEDatabase.load(url: root.appendingPathComponent("free-exercise-db-plusplus.json"))
    let relationships = try JSONDecoder().decode(ExerciseRelationships.self, from: JSONEncoder().encode(input.objectValue?["relationships"] ?? .null))
    let result = TrainingEngine(database: database, relationships: relationships).generatePlan(
      profile: input.objectValue?["profile"] ?? .null, target: input.objectValue?["target"] ?? .null,
      policy: "full-body-general-v1", requiredExerciseIds: ["Barbell_Bench_Press_-_Medium_Grip"])
    XCTAssertEqual(result.objectValue?["status"], .string("generated"))
    XCTAssertNotNil(result.objectValue?["plan"]?.objectValue?["sessions"])
    XCTAssertNotNil(result.objectValue?["evaluation"])
    XCTAssertEqual(result.objectValue?["policy"]?.objectValue?["policyId"], .string("full-body-general-v1"))
    let standalone = evaluatePlan(result.objectValue?["plan"] ?? .null, database: database, profile: input.objectValue?["profile"], target: input.objectValue?["target"], relationships: relationships)
    XCTAssertEqual(result.objectValue?["evaluation"], standalone)
    let repeatResult = TrainingEngine(database: database, relationships: relationships).generatePlan(
      profile: input.objectValue?["profile"] ?? .null, target: input.objectValue?["target"] ?? .null,
      policy: "full-body-general-v1", requiredExerciseIds: ["Barbell_Bench_Press_-_Medium_Grip"])
    XCTAssertEqual(result, repeatResult)
  }

  func testFlagshipIntentResolvesCanonicalFiveDayOffsets() throws {
    let root = repositoryRoot()
    let input = try JSONDecoder().decode(JSONValue.self, from: Data(contentsOf: root.appendingPathComponent("fixtures/cross-language/intent/flagship-5day-hypertrophy/input.json")))
    let intent = try JSONDecoder().decode(WorkoutIntent.self, from: JSONEncoder().encode(input))
    let engine = try TrainingEngine.bundled()
    let resolution = engine.resolveIntent(intent)
    XCTAssertTrue(["resolved", "resolved_with_defaults"].contains(resolution.status))
    let availability = resolution.resolvedProfile?.objectValue?["availability"]?.objectValue
    XCTAssertEqual(availability?["preferredDayOffsets"], .array([0, 1, 2, 3, 5].map { .number(Double($0)) }))
    XCTAssertEqual(availability?["cycleLengthDays"], .number(7))
  }

  func testReleasedPlanningPoliciesExposeCanonicalDocuments() {
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    let fullBody = engine.planningPolicy("full-body-general-v1")?.objectValue
    XCTAssertEqual(fullBody?["policyVersion"], .string("1"))
    XCTAssertEqual(fullBody?["splitStrategy"], .string("full_body_every_session"))
    XCTAssertEqual(fullBody?["frequencyStrategy"], .string("least_exposed_session_v1"))
    XCTAssertEqual(fullBody?["parameters"]?.objectValue?["reps"], .object(["min": .number(6), "target": .number(8), "max": .number(10)]))
    XCTAssertEqual(fullBody?["parameters"]?.objectValue?["effort"], .object(["rir": .number(2)]))

    let upperLower = engine.planningPolicy("upper-lower-general-v1")?.objectValue
    XCTAssertEqual(upperLower?["splitStrategy"], .string("upper_lower_alternating"))
    XCTAssertEqual(upperLower?["frequencyStrategy"], .string("least_exposed_compatible_session_v1"))
    XCTAssertEqual(upperLower?["parameters"]?.objectValue?["minimumSessionsPerCycle"], .number(2))
    XCTAssertEqual(upperLower?["parameters"]?.objectValue?["upperMuscles"]?.objectValue, nil)
    if case .array(let upperMuscles)? = upperLower?["parameters"]?.objectValue?["upperMuscles"] {
      XCTAssertEqual(upperMuscles.count, 9)
    } else {
      XCTFail("upper/lower policy must expose upper muscle compatibility")
    }
    XCTAssertNil(engine.planningPolicy("unknown-policy"))
  }

  func testReleasedCoachingPolicyExposesCanonicalDocument() {
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    let policy = engine.coachingPolicy()
    XCTAssertEqual(policy?.objectValue?["policyId"], .string("general-adaptive-v1"))
    XCTAssertEqual(policy?.objectValue?["policyVersion"], .string("1.0.0"))
    XCTAssertEqual(policy?.objectValue?["stateWindowPolicy"], .string("last_28_days"))
    XCTAssertNil(engine.coachingPolicy("unknown-policy"))
  }

  func testReleasedGoalPoliciesExposeCanonicalDocuments() {
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    let endurance = engine.goalPolicy("general-endurance-v1")?.objectValue
    XCTAssertEqual(endurance?["reps"], .object(["min": .number(15), "target": .number(18), "max": .number(20)]))
    XCTAssertEqual(endurance?["effort"], .object(["rir": .number(2)]))

    for id in ["general-strength-v1", "general-hypertrophy-v1", "general-endurance-v1"] {
      XCTAssertNotNil(engine.goalPolicy(id), "missing released goal policy \(id)")
    }
    XCTAssertNil(engine.goalPolicy("nonexistent"))
  }

  func testProductionGeneratorAppliesFamilyAndLockedPlacementFilters() {
    let press = Exercise(exerciseId: "press", annotation: ExerciseAnnotation(direct: ["chest"], volumeEligible: true), source: ["equipment": .string("barbell"), "name": .string("Press")])
    let row = Exercise(exerciseId: "row", annotation: ExerciseAnnotation(direct: ["lats"], volumeEligible: true), source: ["equipment": .string("barbell"), "name": .string("Row")])
    let database = FEDatabase(exercises: ["press": press, "row": row])
    let relationships = ExerciseRelationships(schemaVersion: "0.1.0", families: ["press-family": ExerciseFamily(familyId: "press-family", name: "Press", aliases: [])], relationships: [ExerciseRelationship(sourceExerciseId: "press", targetExerciseId: nil, familyId: "press-family", relationship: "member_of_family", dimensions: [:], confidence: "high")])
    let profile: JSONValue = .object(["schemaVersion": .string("0.1.0"), "equipment": .array([.string("barbell")]), "availability": .object(["cycleLengthDays": .number(7), "sessionsPerCycle": .object(["target": .number(2)])]), "constraints": .object(["excludedFamilyIds": .array([.string("row-family")])])])
    let target: JSONValue = .object(["schemaVersion": .string("0.1.0"), "periodDays": .number(7)])
    let current: JSONValue = .object(["sessions": .array([.object(["dayOffset": .number(3), "exercises": .array([.object(["exerciseId": .string("press")])])])])])
    let result = TrainingEngine(database: database, relationships: relationships).generatePlan(profile: profile, target: target, currentPlan: current, lockedExerciseIds: ["press"], requiredFamilyIds: ["press-family"])
    let sessions: [JSONValue]
    if case .array(let values)? = result.objectValue?["plan"]?.objectValue?["sessions"] { sessions = values } else { sessions = [] }
    let lockedSession = sessions.first { $0.objectValue?["dayOffset"] == .number(3) }
    XCTAssertNotNil(lockedSession)
    let firstExercises: [JSONValue]
    if case .array(let values)? = lockedSession?.objectValue?["exercises"] { firstExercises = values } else { firstExercises = [] }
    XCTAssertEqual(firstExercises.first?.objectValue?["exerciseId"], .string("press"))
    XCTAssertFalse(sessions.flatMap { value -> [JSONValue] in if case .array(let values)? = value.objectValue?["exercises"] { return values }; return [] }.contains { $0.objectValue?["exerciseId"] == .string("row") })
  }

  func testProductionGeneratorUsesExactPythonEquipmentSemantics() {
    let body = Exercise(exerciseId: "body", annotation: ExerciseAnnotation(direct: ["chest"], volumeEligible: true), source: ["equipment": .string("body only")])
    let unknown = Exercise(exerciseId: "unknown", annotation: ExerciseAnnotation(direct: ["chest"], volumeEligible: true), source: ["equipment": .string("other")])
    let database = FEDatabase(exercises: ["body": body, "unknown": unknown])
    let profile: JSONValue = .object(["schemaVersion": .string("0.1.0"), "equipment": .array([.string("bodyweight")]), "availability": .object(["cycleLengthDays": .number(7), "sessionsPerCycle": .object(["target": .number(1)])])])
    let target: JSONValue = .object(["schemaVersion": .string("0.1.0"), "periodDays": .number(7)])
    let engine = TrainingEngine(database: database)
    let accepted = engine.generatePlan(profile: profile, target: target, requiredExerciseIds: ["body"])
    XCTAssertNotNil(accepted.objectValue?["plan"])
    let rejected = engine.generatePlan(profile: profile, target: target, requiredExerciseIds: ["unknown"])
    XCTAssertEqual(rejected.objectValue?["status"], .string("unsatisfiable"))
    if case .array(let findings)? = rejected.objectValue?["unsatisfiedConstraints"] {
      XCTAssertEqual(findings.first?.objectValue?["code"], .string("NO_ELIGIBLE_EXERCISE"))
    } else {
      XCTFail("equipment rejection must be reported as a structured constraint")
    }
  }

  func testSemanticGenerationFailuresAreReturnedAsResults() {
    let engine = TrainingEngine(database: FEDatabase(exercises: [:]))
    let result = engine.generatePlan(profile: .object([:]), target: .object([:]))
    XCTAssertEqual(result.objectValue?["status"], .string("invalid_input"))
    XCTAssertEqual(result.objectValue?["plan"], .null)
    XCTAssertNotNil(result.objectValue?["unsatisfiedConstraints"])
  }

}
