import Foundation

/// A published reference cited by a routine's evidence annotation.
public struct RoutineCitation: Codable, Sendable, Equatable, Identifiable {
  public let citationId: String
  public let authors: String
  public let year: Int
  public let title: String
  public let source: String
  public let url: String
  public let doi: String?
  public let evidenceType: String

  public var id: String { citationId }

  public init(citationId: String, authors: String, year: Int, title: String,
              source: String, url: String, doi: String? = nil,
              evidenceType: String) {
    self.citationId = citationId
    self.authors = authors
    self.year = year
    self.title = title
    self.source = source
    self.url = url
    self.doi = doi
    self.evidenceType = evidenceType
  }
}

/// How a routine is grounded in the cited literature. `evidence_based_principles`
/// means the exact routine was not tested as one protocol; the cited research
/// supports the programming principles it applies.
public struct RoutineEvidence: Codable, Sendable, Equatable {
  public let basis: String
  public let claim: String
  public let principles: [String]?
  public let citations: [RoutineCitation]

  public init(basis: String, claim: String, principles: [String]? = nil,
              citations: [RoutineCitation]) {
    self.basis = basis
    self.claim = claim
    self.principles = principles
    self.citations = citations
  }

  /// True when the routine (or its defining comparison) was directly studied.
  public var isDirectlyStudied: Bool {
    basis == "direct_protocol_trial" || basis == "direct_comparison_trial"
  }
}

/// A plan that belongs to a routine. `schemeSelection` tells an application
/// whether the plan carries its own sets/reps (`fixed`) or is a movement
/// template whose scheme is chosen at launch (`choose_at_start`).
public struct RoutinePlanReference: Codable, Sendable, Equatable, Identifiable {
  public let planId: String
  public let schemeSelection: String

  public var id: String { planId }

  public init(planId: String, schemeSelection: String) {
    self.planId = planId
    self.schemeSelection = schemeSelection
  }
}

/// One evidence-annotated reference routine.
public struct ReferenceRoutine: Codable, Sendable, Equatable, Identifiable {
  public let routineId: String
  public let revisionId: String
  public let name: String
  public let summary: String
  public let category: String
  public let tags: [String]?
  public let notes: String?
  public let evidence: RoutineEvidence
  public let plans: [RoutinePlanReference]

  public var id: String { routineId }

  public init(routineId: String, revisionId: String, name: String,
              summary: String, category: String, tags: [String]? = nil,
              notes: String? = nil, evidence: RoutineEvidence,
              plans: [RoutinePlanReference]) {
    self.routineId = routineId
    self.revisionId = revisionId
    self.name = name
    self.summary = summary
    self.category = category
    self.tags = tags
    self.notes = notes
    self.evidence = evidence
    self.plans = plans
  }
}

/// The bundled evidence-annotated routine library. Every routine keeps its
/// citations next to its plan references, and every plan is a normal DB++ PLAN
/// document that uses stable exercise IDs.
public struct RoutineLibrary: Codable, Sendable, Equatable {
  public let schemaVersion: String
  public let libraryVersion: String
  public let description: String?
  public let routines: [ReferenceRoutine]
  public let plans: [WorkoutPlan]

  public init(schemaVersion: String, libraryVersion: String,
              description: String? = nil, routines: [ReferenceRoutine],
              plans: [WorkoutPlan]) {
    self.schemaVersion = schemaVersion
    self.libraryVersion = libraryVersion
    self.description = description
    self.routines = routines
    self.plans = plans
  }

  /// Load a routine library from an explicit file.
  public static func load(url: URL,
                          decoder: JSONDecoder = JSONDecoder()) throws -> RoutineLibrary {
    do {
      return try decoder.decode(RoutineLibrary.self, from: Data(contentsOf: url))
    } catch {
      throw FEDBError.invalidDocument("Unable to decode routine library: \(error)")
    }
  }

  /// Load the offline library shipped with this package.
  public static func bundled() throws -> RoutineLibrary {
    guard let url = Bundle.module.url(
      forResource: "workout-routines", withExtension: "json") else {
      throw FEDBError.invalidDocument("bundled routine library is unavailable")
    }
    return try load(url: url)
  }

  public func plan(for planId: String) -> WorkoutPlan? {
    plans.first { $0.planId == planId }
  }

  public func routine(for planId: String) -> ReferenceRoutine? {
    routines.first { routine in
      routine.plans.contains { $0.planId == planId }
    }
  }

  public func plans(for routineId: String) -> [WorkoutPlan] {
    guard let routine = routines.first(where: { $0.routineId == routineId }) else {
      return []
    }
    return routine.plans.compactMap { plan(for: $0.planId) }
  }
}
