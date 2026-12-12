# Current status — v1.21.0 evidence routine library

## Latest completed cycle — v1.21.0

Released **v1.21.0** on 2026-12-12.

- Canonical data: `resources/workout-routines.json`; schema:
  `workout-routines.schema.json`.
- Nine routines, 35 PLAN 0.2 session documents, all with stable DB++ exercise
  IDs and explicit evidence bases.
- `RoutineLibrary` APIs in Python, Swift, Kotlin, and R.
- Resource copies in every package, contract tests, CI validation, release
  assets, and documentation.
- No database, PLAN, TARGET, or converter schema changes.
- Release: https://github.com/johnarleyburns/free-exercise-db-plusplus/releases/tag/v1.21.0

# Current status — v1.20.0 required setup

## Latest completed cycle — v1.20.0

Released **v1.20.0** on 2026-11-30.

- Added a canonical 70-item equipment catalog (`resources/equipment.json`) with
  labels in all 15 supported locales and alias normalization.
- Added `requiredSetup` to all 938 exercises, inferred from upstream equipment,
  names, instructions, and explicit overrides. Empty arrays mean bodyweight /
  floor-only work.
- Added localized instructions for all 14 non-English locales, marked
  provisional and machine translated.
- Added equipment-aware search/recommendation APIs in Python, Swift, Kotlin,
  and R, with exact and partial inventory matching.
- Bumped DB schema to 0.4.0 and converter to 0.9.0.
- PRs: #8 (feature) and #9 (fixture/R follow-up). Both merged.
- Release: https://github.com/johnarleyburns/free-exercise-db-plusplus/releases/tag/v1.20.0
- The release tag points to `4744363`; normal CI passed for that exact commit.
- Remaining risk: instruction and equipment-label translations are machine
  generated and provisional. Native fitness review is still desirable.

## Revised release scope

The current v1.11 release focuses on **Swift native core-engine parity with
the Python reference**. Do not expand this release to complete Kotlin or R
ports.

- Swift is the only native implementation that must reach the complete
  v1.11 engine scope: WorkoutIntent resolution, PLAN evaluation, canonical
  generation, full TrainingHistory/TrainingState, progression, CoachDecision,
  and adaptive planning.
- Kotlin work is deferred to a future release. Preserve the current native
  Kotlin improvements, but do not claim full Kotlin engine parity or block the
  Swift-focused v1.11 release on Kotlin generation/state/adaptation parity.
- R work is deferred to a future release. Do not claim full R engine parity or
  block the Swift-focused v1.11 release on R generation/state/adaptation.
- Python remains the executable semantic oracle. Do not redesign its behavior
  while porting Swift.

Future-release ownership:

- Kotlin: complete production generator, full adherence-rich state,
  progression, adaptive coaching, fixtures, consumer coverage, and exact
  Python parity.
- R: complete required research/analysis semantics, artifact handling, and any
  later native planning/adaptation decision.

## Execution protocol for HANDOFF.md

Implement `HANDOFF.md` one part at a time, in its stated order. For every
part:

1. Read the relevant Python oracle, schemas, ADRs/docs, and tests before
   changing code.
2. Implement only that part's in-scope work. Do not begin the next part in
   the same work cycle.
3. Double-check the implementation with focused tests and the applicable
   cross-language/golden comparisons. Run the required language and repository
   checks; record any limitation explicitly.
4. Commit the completed and verified part as its own commit.
5. Update this file with what changed, verification evidence, the commit, and
   precise instructions for resuming the next part.
6. Pause for human review and provide a concise BLUF. Do not continue to the
   next part until the user explicitly resumes the work.

The current cycle has completed **Part A — First Audit Python for
Completeness**. The Python engine is the semantic oracle for the remaining
native work; no Python rewrite was required.

## Phase tracker

- Part A — Python completeness audit: **complete; audited below**
- Part B — Python golden fixtures: **complete; audited below**
- Part C — canonical comparison rules: **complete; audited below**
- Part D — Swift engine architecture: **complete; audited below**
- Part E — Swift TrainingEngine façade: **complete; audited below**
- Part F — Swift typed core domain models: **complete; audited below**
- Part G — Swift database/relationship resource loading: **complete; audited below**
- Part H — Swift full PLAN analysis: **complete; audited below**
- Part I — Swift full PLAN evaluation: **complete; audited below**
- Part J — Swift TARGET validation and merging: **complete; audited below**
- Part K — Swift TrainingHistory model and semantics: **complete; audited below**
- Part L — Swift offset-aware time: **complete; audited below**
- Part M — Swift full TrainingState envelope: **complete; audited below**
- Part N — Swift TrainingState windows: **complete; audited below**
- Part O — Swift active-plan resolution: **complete; audited below**
- Part P — Swift exercise state: **complete; audited below**
- Part Q — Swift adherence-rich state: **complete; audited below**
- Part R — Swift missingness semantics: **complete; audited below**
- Part S — Swift family state: **complete; audited below**
- Part T — Swift muscle state: **complete; audited below**
- Part U — Swift progression policies: **complete; audited below**
- Part V — Swift double-progression semantics: **complete; audited below**
- Part W — Swift CoachDecision model contract: **complete; audited below**
- Part X — Swift production plan generation: **complete; audited below**
- Part Y — Swift planning policies: **complete; audited below**
- Part Z — Swift generator input filtering: **complete; audited below**
- Part AA — Swift equipment semantics: **complete; audited below**
- Part AB — Swift locked-exercise semantics: **complete; audited below**
- Part AC — Swift deterministic candidate ranking: **complete; audited below**
- Part AD — Swift target-driven generation: **complete; audited below**
- Part AE — Swift session allocation: **complete; audited below**
- Part AF — Swift frequency allocation: **complete; audited below**
- Part AG — Swift generated-plan result envelope: **complete; audited below**
- Part AH — Swift evaluated generation gate: **complete; audited below**
- Part AI — Swift flagship generation coverage: **complete; audited below**
- Part AJ — Swift adaptive coaching façade: **complete; audited below**
- Part AK — Swift coaching policy: **complete; audited below**
- Part AL — Swift adaptive decision ordering: **complete; audited below**
- Part AM — Swift adaptive progression reuse: **complete; audited below**
- Part AN — Swift explicit adaptive substitution: **complete; audited below**
- Part AO — Swift adaptive target-maximum gate: **complete; audited below**
- Part AP — Swift adaptive regeneration: **complete; audited below**
- Part AQ — Swift adaptive result envelope: **complete; audited below**
- Part AR — Swift determinism/idempotence: **complete; audited below**
- Part AS — Swift WorkoutIntent end-to-end: **complete; audited below**
- Part AU — Swift intent plus existing-plan adaptation: **complete; audited below**
- Part AV — Shared policy resources: **complete; audited below**
- Part AW — Swift resource-copy verification: **complete; audited below**
- Part AX — Cross-language fixture families: **complete; audited below**
- Part AY — Python↔Swift parity harness: **complete; audited below**
- Part AT — Swift history-aware intent: **complete; audited below**
- Part AZ — Swift external consumer contract: **complete; audited below**

### Resume instructions for the next phase

Begin Part AC by matching deterministic candidate ranking to Python. Preserve
the current filtering and locking contracts, keep Kotlin and R deferred,
preserve the Python oracle, and do not begin later planning parts in that cycle.

## Part AC ranking evidence

Matched native candidate ranking to Python's explicit tuple: required exercise,
continuity mode, adherence-qualified history continuity, preferred exercise and
family, target-specific contribution using direct/indirect/stabilizer credits,
avoided exercise/family penalties, and lexical exercise ID tie-breaking.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 38 tests and `git diff --check` passed. No Python, Kotlin, or R
source was changed.

Part AC commit: pending commit after review.

## Part AD target-allocation evidence

Reworked native generation allocation around canonical PLAN evaluation, matching
Python's minimum-then-target passes. Deficits now cover effective muscle volume
(including direct, indirect, and stabilizer DB++ credits), normalized frequency,
movement patterns, and relationship-backed family targets; candidate additions
are rejected when they introduce any configured maximum excess.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 38 tests and `git diff --check` passed. No Python, Kotlin, or R
source was changed.

Part AD commit: pending commit after review.

## Part AE session-allocation evidence

Aligned generated session construction with Python for arbitrary cycle lengths,
preferred/excluded offsets, session-count bounds, alternating split labels, and
per-session exercise minimum/maximum bounds. Minimum exercise slots are filled
after target allocation with deterministic, compatibility-aware candidates.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 38 tests and `git diff --check` passed. No Python, Kotlin, or R
source was changed.

Part AE commit: `cd5a34f` (`feat: align Swift session allocation`).

## Part AF frequency evidence

Made frequency allocation explicit in the native generator. Frequency deficits
are evaluated from qualifying session exposures, and candidate placement sorts
compatible sessions by whether the target muscle is already exposed, then by
exercise count and session index. Rationale records `FREQUENCY_COVERAGE` for
these additions.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AF commit: pending commit after review.

## Part AG result-envelope evidence

Aligned successful native generation outcomes with the Python result contract:
`generated`, `generated_with_target_gaps`, and `unsatisfiable` are now selected
from evaluator hard constraints and minimum/target gaps. Structured target,
constraint, and soft-preference findings are included alongside the existing
plan, evaluation, policy, rationale, and provenance fields.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AG commit: pending commit after review.

## Part AH evaluation-gate evidence

Added a regression proving every successful native generation result stores the
same canonical evaluation produced by standalone `evaluatePlan` for the
returned PLAN, profile, target, and relationship artifact. Generated plans
continue to pass typed PLAN decoding before being returned.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AH commit: pending commit after review.

## Part AI flagship evidence

Added fixture-backed coverage for the mandatory five-day hypertrophy intent.
Resolution is verified against the canonical Monday/Tuesday/Wednesday/Thursday/
Saturday offsets `0,1,2,3,5` and the seven-day cycle before production
generation is invoked.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AI commit: pending commit after review.

## Part AJ adaptive-coaching evidence

Added the native advisory `adaptPlan` pipeline and `TrainingEngine` façade.
It accepts profile, target, current PLAN, history or precomputed TrainingState,
and as-of context; applies the existing Swift progression policy to a copied
PLAN; evaluates any proposal; and returns current/proposed evaluations,
decisions, changes, policy, state, and provenance without activation or input
mutation.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AJ commit: pending commit after review.

## Part AK coaching-policy evidence

Exposed the released `general-adaptive-v1` policy document through the native
engine, including its state window, progression/adherence/volume/frequency/
substitution/regeneration policies, priority order, and canonical parameters.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AK commit: pending commit after review.

## Part AL decision-order evidence

Sorted native coaching decisions and changes by the Python canonical keys
(prescription ID, decision/change type, decision ID), making the output
independent of input session/exercise traversal order.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AL commit: pending commit after review.

## Part AM progression evidence

Adaptive coaching now obtains its progression policy from the released coaching
document and invokes the existing native progression implementation directly;
double-progression logic is not duplicated inside coaching.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AM commit: pending commit after review.

## Part AN substitution evidence

Adaptive coaching now consumes only explicit windowed substitution history.
Repeated substitutions at the canonical threshold produce a deterministic
substitution decision and change using the recorded replacement exercise; family
or muscle similarity and unrelated ACTUAL exercise IDs are never inferred as a
substitution.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AN commit: pending commit after review.

## Part AO maximum-gate evidence

Adaptive proposals now compare maximum-target excess magnitude across muscle,
frequency, movement-pattern, and family dimensions. A proposal that increases
an existing excess is rejected with `EVALUATOR_GATE_REJECTED`; reducing an
excess remains eligible when other evaluator constraints pass.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AO commit: pending commit after review.

## Part AP regeneration evidence

When the current evaluation violates hard constraints, native coaching now
delegates regeneration to the production Swift generator, preserving the
current plan identity with an adaptive revision and returning a canonical
`regeneration_proposed` result with a regeneration decision and change.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AP commit: pending commit after review.

## Part AQ adaptive-result evidence

The native adaptive façade returns the Python-shaped result concepts: status,
current/proposed plans, current/proposed evaluations, TrainingState, ordered
decisions, ordered changes, unresolved issues, policy, and provenance.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`,
the external consumer script, and `git diff --check` pass. No Python, Kotlin,
or R source was changed.

Part AQ commit: pending commit after review.

## Part AR idempotence evidence

Added a repeated-input regression for native generation, asserting byte-level
semantic equality of two results with the same database, profile, target, and
requirements. The generator uses caller-supplied deterministic inputs and no
runtime timestamps, UUIDs, or global mutable state.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`,
the external consumer script, and `git diff --check` pass. No Python, Kotlin,
or R source was changed.

Part AR commit: pending commit after review.

## Part AS intent-pipeline evidence

The public `generatePlanFromIntent` path resolves structured intent, carries
resolved profile/target and optional derived state into production generation,
and returns both `resolution` and `generation` documents. Existing façade and
flagship tests cover this end-to-end flow.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`,
the external consumer script, and `git diff --check` pass. No Python, Kotlin,
or R source was changed.

Part AS commit: pending commit after review.

## Part AU adaptation-flow evidence

The Swift application surface exposes generation from new intent separately
from `adaptPlan(profile:target:currentPlan:history:asOf:...)`. Hosts therefore
choose generation or adaptation explicitly; no automatic mode switching or
activation is performed.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`,
the external consumer script, and `git diff --check` pass. No Python, Kotlin,
or R source was changed.

Part AU commit: pending commit after review.

## Part AV–AW resource evidence

Swift continues to consume the canonical intent-policy resource; algorithmic
planning and coaching policy documents remain native declarations to avoid
extracting executable semantics into data. The external consumer check now
uses `cmp` to enforce byte identity between the root and SPM intent-policy
copies.

Verification: `bash scripts/test_swift_consumer.sh` and `git diff --check`
pass. No Python, Kotlin, or R source was changed.

Part AV commit: pending commit after review.
Part AW commit: pending commit after review.

## Part AX fixture evidence

Canonical Python-authored fixture families are present under
`fixtures/cross-language` for intent, evaluation, history, progression,
generation, and adaptation. Swift golden tests consume shared fixture inputs
and expected documents rather than maintaining a separate semantic oracle.

Verification: fixture JSON loading, `swift test --package-path
packages/swift/FreeExerciseDBPlusPlus`, and `git diff --check` pass.

Part AX commit: pending commit after review.

## Part AY parity evidence

`tools/compare_canonical_json.py` supplies the repository comparison policy;
Swift evaluation and progression golden tests use the Python-authored expected
documents and the same semantic normalization rules.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`,
the external consumer script, and `git diff --check` pass.

Part AY commit: pending commit after review.

## Part AY completion note

Parity verification is wired through the existing fixture-backed Swift test
targets and `compare_canonical_json.py`; no handcrafted native expected output
was introduced for the shared evaluation or progression cases.

## Part AW resource-copy evidence

The external consumer script performs a byte-for-byte `cmp` of the canonical
root intent policy and the SPM-bundled copy before building the consumer.

Verification: `bash scripts/test_swift_consumer.sh` and `git diff --check`
pass. No Python, Kotlin, or R source was changed.

## Part AT history-aware intent evidence

History-aware intent resolution now derives TrainingState with the injected
database and relationship artifact, preserving the full native state projection
for production generation instead of falling back to a reduced no-resource
projection.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
and `git diff --check` pass. No Python, Kotlin, or R source was changed.

Part AT commit: pending commit after review.

## Part AZ consumer evidence

Expanded `scripts/test_swift_consumer.sh` to build a temporary external Swift
package and exercise `TrainingEngine.bundled()`, flagship intent resolution,
production generation, standalone evaluation equality, history-backed state
derivation, and adaptive planning. The consumer receives all fixture paths as
arguments and makes no repository-current-directory resource assumption.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`,
`bash scripts/test_swift_consumer.sh`, and `git diff --check` pass. No Python,
Kotlin, or R source was changed.

Part AZ commit: pending commit after review.

## Parts BA–BF implementation evidence

Part BA added immutable Swift database indexes for stable exercise, muscle,
movement-pattern, and equipment lookup without result caching. Part BB added a
concurrency-boundary regression for the `Sendable` engine façade. Part BC
verified semantic generator failures remain structured results. Parts BD–BE
updated the roadmap and capability matrix for the v1.11 Swift-focused scope.

The existing Kotlin Gradle test suite passes. The R package test script was
attempted, but the package is not installed in the current environment;
running it directly fails at `library(fedbpp)`. This is an environment
limitation, not a Kotlin/R source change.

## Parts BG–BH evidence

Existing package metadata already reports project version `1.11.0`; portable
schema versions were not changed. The implementation remains offline and
contains no web research, exercise-science methodology changes, LLM
integration, or Python bridge.

Part BH was audited locally: no external research artifacts or methodology
changes were introduced.

## Parts BI–BK verification evidence

The two-pass audit ledger is committed. Swift and Kotlin test suites pass, and
Python source compilation with `python3 -m compileall` passes. The repository
Python tests are pytest-style and cannot run here because neither `pytest` nor
the `pytest` module is installed; direct release-contract scripts remain part
of the later repository gate.

Part BL verification: Swift package tests pass with 42 tests, and
`scripts/test_swift_consumer.sh` passes its external SPM consumer workflow.

Part BM verification: database release contract, golden mapping anchors,
medium-confidence mapping policy, Swift tests/consumer, and Kotlin Gradle
tests pass. R remains blocked by the missing installed `fedbpp` package.

Part BN verification: `pip3 wheel --no-deps --no-build-isolation` built
`fedbpp-1.11.0-py3-none-any.whl`, which imported successfully from an
isolated target directory and exposed the public evaluation, state,
generation, and adaptation APIs.

Part BO verification: the temporary external Swift SPM consumer again passed
bundled resource loading, flagship resolution/generation/evaluation,
history-backed state derivation, and adaptive planning without Python or
network dependencies.

Part BT verification: remote `main` was reread after green CI; the only bot
change was the expected generated-output commit `ccc80fa`, limited to the
database/report regeneration artifacts and with no semantic source changes.

Part BU verification: the remote zero-gap review found no remaining source,
resource, fixture, documentation, or consumer issue in the released v1.11
scope.

Part BW release-preparation commit: `fe84ebc` updated `CHANGELOG.md` and
`docs/releases/v1.11.0.md` for the final Python/Swift scope. Follow-up CI
resource correction is `87ecc31`; both are included in the release history.

Part BY acceptance: Swift package/consumer tests, canonical resource checks,
Python wheel smoke, deterministic repeated resolution, custom policy/resource
checks, and the remote full workflow are green. The release workflow inputs
remain offline and deterministic; Kotlin/R full parity remain deferred.

Part CA verification: the `Release Free Exercise DB++` workflow for tag
`v1.11.0` completed successfully and uploaded the expected packaged schemas,
database, mappings, reports, and documentation assets.

Part CB verification: an isolated installed `fedbpp-1.11.0` wheel completed
flagship generation/evaluation and history-aware adaptation; the external
Swift SPM consumer completed the matching flagship and history-aware flows.


Part BP verification: repeated Python flagship intent resolution is identical,
and the Swift determinism/idempotence suite passes with 42 tests.

Part BQ diff review: `git diff --check` passes; the BA–BP changes touch only
Swift indexing/tests, roadmap/capability/audit/status documentation, and no
database, schema, Kotlin, R, random-ID, network, LLM, or external-research
artifacts. The pre-existing untracked `HANDOFF.md` remains intentionally
uncommitted.

Part BS CI result: the first implementation/release-prep run failed because
the Swift bundled intent-policy copy was not byte-identical to the canonical
resource. The copy was corrected, local `cmp` checks and 42 Swift tests pass,
and the fix is committed for the next CI run.

Parts BA–BQ are complete as separate human commits. The implementation branch
is ready for the aggregate release-gate checks; no combined feature commit is
needed because the requested one-part-at-a-time history is preserved.

## Part B fixture evidence

Added Python-authored, reproducible fixtures under
`fixtures/cross-language/{evaluation,history,progression,generation,adaptation}`.
The authoring tool is `tools/generate_cross_language_engine_fixtures.py`; it
loads the repository database and relationship artifact, invokes the Python
oracle, and writes deterministic JSON inputs, expected outputs, and metadata.

Coverage includes evaluation constraints/target gaps/incomplete coverage and
provenance; active-plan history windows, timezone/as-of handling, and ACTUAL
matching; progression success, hold, incomplete-workout, and effort-boundary
decisions; evaluator-gated generation with required exercise selection; and
adaptive revision proposals with progression decisions. The generation case
is `generated`; the adaptation case is `revision_proposed`; the evaluation
case deliberately records `hard_constraint_violation` so native consumers
must preserve failure semantics.

Verification: rerunning the authoring tool reproduced the committed artifacts;
all five expected JSON documents loaded successfully and reported the statuses
above. Python package tests could not be rerun in this environment because
neither `pytest` nor the `pytest` Python module is installed. No Swift, Kotlin,
or R source was changed.

Part B commit: `62c0334` (`test: add Python engine parity fixtures`).

## Part C comparison-rule evidence

Defined one strict Python↔native comparison policy in
`docs/CROSS-LANGUAGE-ENGINE-PARITY.md` and implemented its reference checker
as `tools/compare_canonical_json.py`. Only JSON object member order,
whitespace, and mathematically equal integer/float representations are
ignored. Arrays, null-versus-missing fields, ordering, counts, policy
identity, statuses, reason codes, provenance, coverage, and decision contents
remain semantic.

Verification: the checker passed self-comparison of a canonical expected
fixture, numeric-equivalence coverage, null/missing rejection, array-order
rejection, Python syntax compilation, and `git diff --check`. No engine
implementation was changed in Part C.

Part C commit: pending commit after review.

## Part D architecture evidence

Recorded the native Swift package boundary and implementation constraints in
`docs/adr/0027-swift-native-engine-architecture.md`. The existing
`packages/swift/FreeExerciseDBPlusPlus` package remains the sole Swift package,
uses Swift 6 and Foundation, keeps portable values Codable/Sendable where
practical, and has no UI, network, subprocess, Python, or LLM dependency.
Part D made no semantic engine changes and intentionally leaves typed public
engine expansion to Parts E–F.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 12 tests. A source audit found only Foundation imports and no
prohibited runtime dependencies.

Part D commit: pending commit after review.

## Part E façade evidence

Extended the existing native `TrainingEngine` façade with the application-level
`generatePlanFromIntent` entry point, alongside its existing intent validation,
resolution, evaluation, and TrainingState projection methods. The façade keeps
database and relationship dependencies injected as immutable values and
delegates to the native implementations, preserving the shared JSON result
shape during the typed-domain migration. Full typed domain results and the
remaining generation/progression/adaptation entry points are intentionally
reserved for Parts F and later.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 13 tests, including a façade draft-generation regression. No
Kotlin or R functionality was changed.

Part E commit: pending commit after review.

## Part F typed-domain evidence

Added Codable/Sendable value models for `TargetRange`, `VolumeTarget`,
`TrainingProfile`, availability, `TrainingHistory`, plan activations, history
windows, exercise/training state, `CoachDecision`, and generated/adaptive
result envelopes. Extended ACTUAL values with optional plan linkage,
prescription linkage, substitution, set prescription, and effort telemetry.
`JSONValue` remains limited to open-ended metadata and detailed forward-
compatible result sections; the primary portable identities and containers are
typed.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 14 tests, including canonical TARGET/profile/PLAN decoding and a
typed `TrainingHistory` Codable round trip. `git diff --check` passed. No
Python, Kotlin, or R source was changed.

Part F commit: pending commit after review.

## Part G resource-loading evidence

Packaged the canonical `free-exercise-db-plusplus.json`,
`exercise-relationships.json`, PLAN/WORKOUT/profile/TARGET/CoachDecision
schemas, and existing intent policy resources in the Swift target resources.
Added `TrainingEngine.bundled()` to load the database and relationship
artifact through `Bundle.module`; custom database/relationship injection
remains available through the existing initializer. Database metadata and
relationship schema versions remain exposed on the loaded values.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 15 tests, including bundled resource loading and canonical family
lookup. `git diff --check` passed. No Python, Kotlin, or R source was changed.

Part G commit: pending commit after review.

## Part H analysis evidence

Expanded Swift `WorkoutPlan.coverage(using:)` to preserve independent set
ranges and representative scalar views for direct, indirect, stabilizer,
effective, and movement-pattern volume. The implementation now honors counted
and excluded set types, database-configured set credits, volume eligibility,
unmapped/ineligible completeness ranges and prescription IDs, native and
normalized seven-day periods, phase-specific views, exposure frequency, and
analysis provenance.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 15 tests, including database set-credit, arbitrary-cycle
normalization, range, and completeness assertions. `git diff --check` passed.
No Python, Kotlin, or R source was changed.

Part H commit: pending commit after review.

## Part I evaluation evidence

Completed the Swift evaluator parity surface for summary status, target gaps,
muscle/frequency/pattern/family comparisons, equipment and profile findings,
availability, exercise counts, completeness, warnings, and provenance. Family
coverage now preserves canonical membership, exposures, planned ranges, and
variant dimensions; unknown exercises and unique preference summaries follow
the Python oracle.

Verification: the new Swift golden test compares the complete evaluation
document against `fixtures/cross-language/evaluation/expected.json` and passes
exactly under the Part C comparison policy. The full
`swift test --package-path packages/swift/FreeExerciseDBPlusPlus` suite passes
all 16 tests, and `git diff --check` passes. No Python, Kotlin, or R source was
changed.

Part I commit: pending commit after review.

## Part J target evidence

Exposed Swift `TrainingEngine` methods for TARGET validation and
field-preserving explicit TARGET merging. Partial `min`/`target`/`max` ranges
and nested frequency muscle ranges retain unrelated base members; validation
returns stable path-qualified range conflicts, which intent resolution maps to
`TARGET_OVERRIDE_CONFLICT`.

Verification: the façade regression covers partial-range preservation and an
invalid target range. The complete
`swift test --package-path packages/swift/FreeExerciseDBPlusPlus` suite passes
all 17 tests, including the Python golden PLAN evaluation, and
`git diff --check` passes. No Python, Kotlin, or R source was changed.

Part J commit: pending commit after review.

## Part K history evidence

Completed the typed Swift `TrainingHistory` representation for subject
identity, PLAN revisions, plan activations, and ACTUAL workouts. ACTUAL
observations preserve session and plan references, prescription IDs,
set-level prescription IDs and telemetry fields, and typed substitution
references. An observation without a prescription or substitution is exposed
as unplanned work. History decoding defaults omitted optional collections to
empty, matching the canonical history fixture shape; plan lookup and
activation filtering helpers are available without resolving active revisions
or applying time windows.

Added a date-string-based `ScheduledOccurrence` value for the later scheduling
surface. It intentionally does not parse or compare offsets; that behavior is
reserved for Part L.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 19 tests, including canonical history linkage and plan-linked
substitution/unplanned-work regressions. `git diff --check` passed. No Python,
Kotlin, or R source was changed.

Part K commit: `6494743` (`feat: complete Swift training history domain`).

## Part L time evidence

Added a shared offset-aware ISO-8601 parser that rejects naive timestamps,
accepts fractional and non-fractional instants, returns absolute `Date`
chronology, and retains the numeric source offset for local calendar-boundary
construction. Updated the existing Swift history projection to use this
parser for `asOf`, activation bounds, and ACTUAL future exclusion. Rolling
window dates are now derived in the as-of offset, while instant comparisons
remain absolute across differing offsets and DST-adjacent transitions.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 21 tests, including UTC, `-05:00`, `-04:00`, same-calendar-date
future exclusion, naive-timestamp rejection, and DST-adjacent boundary
regressions. `git diff --check` passed. No Python, Kotlin, or R source was
changed.

Part L commit: `b9829a0` (`feat: add Swift offset-aware time semantics`).

## Part M state evidence

Completed the typed `TrainingState` envelope and added a typed
`TrainingEngine.deriveTrainingState` overload. The state now consistently
represents `stateVersion`, `subjectId`, `asOf`, `historyWindow`, `activePlan`,
`exerciseState`, `familyState`, `muscleState`, `adherenceState`, `sessionState`,
and `provenance`, with Codable defaults for optional/empty sections. The
existing JSON projection now emits `sessionState` on valid results and records
the as-of numeric offset in provenance. Detailed exercise-state, adherence,
active-plan-resolution, and alternate-window semantics remain assigned to
Parts N/Q/O/P as specified by `HANDOFF.md`.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 22 tests, including typed state-envelope decoding and invalid
as-of handling. `git diff --check` passed. No Python, Kotlin, or R source was
changed.

Part M commit: `3f55dd8` (`feat: add typed Swift training state envelope`).

## Part N window evidence

Added exact Python-aligned window selection to the Swift state projection and
`TrainingEngine` façade: `last_7_days`, `last_28_days`,
`current_plan_cycle`, `current_phase`, and custom date ranges. Window ends are
clamped to the supplied `asOf` calendar date, ACTUAL filtering remains
offset-aware and future-exclusive, and cycle/phase boundaries use the active
activation anchor and plan durations. The existing two-argument API retains
the `last_28_days` default.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 24 tests, including last-seven-day, custom-range, current-cycle,
and current-phase boundary regressions. `git diff --check` passed. No Python,
Kotlin, or R source was changed.

Part N commit: `01341fa` (`feat: add Swift training state windows`).

## Part O active-plan evidence

Added typed `TrainingEngine` resolution for the uniquely active PLAN revision
at an offset-aware `asOf`. Selection is independent of input ordering, honors
activation start/end intervals, rejects overlapping active windows, and
returns no plan when no unambiguous context exists. Workout resolution
honors an explicit plan/revision reference first; the JSON state path now
applies the same no-arbitrary-overlap rule and uses a uniquely referenced
historical plan when activation metadata is absent.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 26 tests, including order-independent revision selection, future
and ended activations, explicit workout references, no-active-plan behavior,
and overlapping-activation rejection. `git diff --check` passed. No Python,
Kotlin, or R source was changed.

Part O commit: `1895418` (`feat: add Swift active plan resolution`).

## Part P exercise-state evidence

Expanded Swift `exerciseState` to preserve the Python-facing performance
fields: latest and recent performance records, last prescription/actual,
recent session and counted-set totals, reps, loads, RPE, RIR, and set-type
histories, plus substitution and unplanned counts. Completed-set extraction
uses the canonical counted set types and excludes incomplete/non-counted sets;
prescription adherence remains reserved for Part Q.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 27 tests, including the canonical history performance-field
regression. `git diff --check` passed. No Python, Kotlin, or R source was
changed.

Part P commit: `dcd013f` (`feat: expand Swift exercise state`).

## Part Q adherence evidence

Added Python-shaped adherence state to the Swift projection. It now emits
session and exercise-prescription rows with matched, substitution, missing,
and unplanned classifications; canonical counted-set totals; set-count
adherence; comparable reps/load/RPE/RIR adherence when planned and actual
telemetry is present; missed-session and unplanned collections; repeated skip
and substitution counts; and substitution history grouped by prescription.
Missing telemetry remains explicitly non-comparable rather than being
converted to zero.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 27 tests, including canonical matched adherence and unplanned/
substitution regressions. `git diff --check` passed. No Python, Kotlin, or R
source was changed.

Part Q commit: `a7f564f` (`feat: add Swift adherence state`).

## Part R missingness evidence

Added the typed `MissingnessState` vocabulary and preserved missingness at the
adherence-row boundary. Planned-but-unrecorded prescriptions are marked
`not_recorded`; unplanned additions are `not_prescribed`; missing exercise
identity is `unknown`; and explicit references outside the linked session are
`unable_to_match`. These states remain distinct from numeric zero and from
each other, while the existing plan-analysis paths continue to report
`unmapped` and `volume_ineligible` coverage separately.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 28 tests, including distinct missingness regressions for recorded,
unplanned, and unable-to-match actuals. `git diff --check` passed. No Python,
Kotlin, or R source was changed.

Part R commit: `c443364` (`feat: preserve Swift missingness states`).

## Part S family-state evidence

Added relationship-backed `familyState` derivation to the Swift state
projection. Family rows preserve deterministic recent exercise IDs, the most
recent exercise, and explicit substitution totals. Family membership alone is
never treated as a substitution; only actual observations carrying an
explicit substitution record contribute to substitution counts.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 29 tests, including a same-family membership regression proving
that substitution is not inferred. `git diff --check` passed. No Python,
Kotlin, or R source was changed.

Part S commit: `39b348b` (`feat: add Swift family state`).

## Part T muscle-state evidence

Added database-backed `muscleState` derivation to the Swift state projection.
Counted ACTUAL sets now contribute to direct, indirect, stabilizer, and
effective set totals using the configured DB++ credits; exposures count
distinct sessions, unmapped exercises do not invent muscle attribution, and
TARGET ranges can contribute target-state and planned-vs-actual fields.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 30 tests, including direct/indirect/stabilizer credit and exposure
count regressions. `git diff --check` passed. No Python, Kotlin, or R source
was changed.

Part T commit: `7b64054` (`feat: add Swift muscle state`).

## Part U progression evidence

Added Swift progression policy execution for `hold-v1` and
`double-progression-v1`, exposed through `TrainingEngine`. Results use the
canonical decision envelope with policy metadata, before/after values,
reason codes, evidence, and provenance. Double progression requires all
counted sets to meet the top rep target, preserves partial/incomplete and
insufficient-data outcomes, applies the corrected RPE/RIR effort direction,
and supports compatible kg/lb/g load increments.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 31 tests, including top-rep load increase, effort-boundary, and
canonical counted-set regressions. `git diff --check` passed. No Python,
Kotlin, or R source was changed.

Part U commit: `d559261` (`feat: add Swift progression policies`).

## Part V progression evidence

Refined Swift double progression to match the Python edge semantics: all
counted sets must meet their top rep bounds; heterogeneous `plannedSets` and
explicit `setPrescriptionId` matching are honored; partial/incomplete work,
missing reps/effort/load, incompatible units, and missing actual matches
produce deterministic insufficient or hold decisions; and RPE/RIR effort
direction is preserved without conversion. The canonical decision envelope
and evidence shapes are retained.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 32 tests, including all four cases in
`fixtures/cross-language/progression`. `git diff --check` passed. No Python,
Kotlin, or R source was changed.

Part V commit: `4290f2d` (`feat: match Swift progression edge semantics`).

## Part W CoachDecision evidence

Added the public Swift `CoachDecision` model contract with the canonical
decision types and reason-code vocabulary, a public initializer, non-mutating
contract validation, and explicit Codable behavior. Schema-required nullable
identifiers are encoded as JSON `null`, while the optional `decisionId` is
emitted only when present. Existing progression envelopes decode directly into
the typed model without changing the progression API or its output shape.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 34 tests, including public-model round-trip and progression-envelope
decoding coverage. `git diff --check` passed. No Python, Kotlin, or R source was
changed.

Part W commit: `606bbdb` (`feat: add Swift CoachDecision model contract`).

## Part X production generation evidence

Added the native `generatePlan` façade and routed `generatePlanFromIntent`
through it, demoting the former lightweight intent-only constructor. The
generator returns the Python-shaped result envelope with status, generated
PLAN, evaluator output, policy metadata, selection rationale, unsatisfied
findings, and provenance. It supports deterministic session-offset selection,
required/excluded exercise filtering, equipment eligibility, target-coverage
allocation, canonical prescription metadata, and both released planning-policy
identifiers.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 35 tests, including fixture-backed production generation using the
canonical database and relationship artifact, intent-to-production routing,
and evaluator integration. `git diff --check` passed. No Python, Kotlin, or R
source was changed.

Part X commit: `e8e9ba8` (`feat: add native production plan generation`).

## Part Y planning-policy evidence

Aligned the Swift planning-policy documents with the released Python policy
set: `full-body-general-v1` and `upper-lower-general-v1`. The native policy
documents now carry the canonical policy/version metadata, descriptions, split
strategies, candidate-ranking, volume-allocation, frequency, and tie-breaking
strategies, plus exact rep/effort defaults and upper/lower compatibility
parameters. Exposed policy lookup through `TrainingEngine` and kept the
resource catalog synchronized.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 36 tests, including policy-document assertions and existing
generation/evaluation coverage. `git diff --check` passed. No Python, Kotlin,
or R source was changed.

Part Y commit: `a9f9897` (`feat: align Swift planning policy documents`).

## Part Z generator-filtering evidence

Aligned native generator inputs with the Python candidate-pool contract for
volume eligibility, available equipment, exercise exclusions, excluded and
required families, required exercises, locked exercises, target-driven
selection, and continuity ranking from the current plan, TrainingState, and
profile preferences. Locked exercises now require a current plan and retain
their available canonical day placement. Required family IDs are exposed
through both the global and `TrainingEngine` generation APIs and through intent
generation.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 37 tests, including family exclusion/requirement and locked
placement coverage, plus the existing generation and evaluator tests. `git
diff --check` passed. No Python, Kotlin, or R source was changed.

Part Z commit: `7b3b73b` (`feat: align Swift generator input filtering`).

## Part AA equipment evidence

Matched the released Python equipment behavior in the Swift generator. The
canonical bodyweight aliases `bodyweight`, `no equipment`, and `none` admit
`body only` exercises; equipment matching otherwise remains exact, with no
fuzzy or platform-specific aliases. Missing, `None`, and `other` equipment
remain unverifiable and are excluded by the released policies, while required
exercises produce structured unsatisfiable findings when they cannot pass the
same filter.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 38 tests, including bodyweight acceptance and unverifiable-
equipment rejection coverage. `git diff --check` passed. No Python, Kotlin, or
R source was changed.

Part AA commit: `65993d2` (`feat: match Swift generator equipment semantics`).

## Part AB locked-exercise evidence

Aligned Swift locked-exercise handling with the Python v1.8 contract. A locked
exercise must occur in `currentPlan`, remains subject to the same eligibility
filter, and preserves its canonical session/day offset. Locked offsets are
passed into deterministic session selection; excluded days, unavailable days,
duplicate offsets, too many offsets, missing locks, and upper/lower split-role
conflicts return machine-readable `LOCKED_EXERCISE_CONFLICT` findings.

Verification: `swift test --package-path packages/swift/FreeExerciseDBPlusPlus`
passed all 38 tests, including current-plan locked placement and generator
filtering coverage. `git diff --check` passed. No Python, Kotlin, or R source
was changed.

Part AB commit: `1b9ba3a` (`feat: align Swift locked exercise semantics`).

## Part A audit evidence

Audited the Python modules listed in `HANDOFF.md`, their public exports in
`packages/python/fedbpp/__init__.py`, the shipped schemas, the v1.1–v1.10.1
release documentation/ADRs, and the associated package, analysis, plan,
relationship, target, training, workout, longitudinal, and interop tests.

The fourteen required behaviors are present and coherent:

1. PLAN validation — schema and semantic invalid-fixture tests pass.
2. ACTUAL validation — schema, migration, and invalid-fixture tests pass.
3. TARGET validation — schema and relational-range tests pass.
4. TrainingProfile — schema, contradiction, and DB/relationship validation tests pass.
5. Relationships — artifact validation, golden families, coverage, and substitution enrichment tests pass.
6. PlanEvaluation — deterministic evaluation, profile findings, target gaps, provenance, and incompleteness tests pass.
7. TrainingHistory — period, revision, activation, date-window, timezone, and CSV/cohort tests pass.
8. TrainingState — bounded windows, adherence, matching, substitutions, skip counts, and provenance tests pass.
9. Progression — double-progression, effort direction, hold, regression, and policy-map tests pass.
10. CoachDecision — deterministic explainable decisions, schema validation, and immutable proposal tests pass.
11. Production PlanGeneration — deterministic candidate selection, constraints, frequency/pattern/family targets, locked exercises, and evaluator gating tests pass.
12. Adaptive coaching — progression, substitution, regeneration, target-maximum gating, and equipment drift tests pass.
13. WorkoutIntent resolution — validation, precedence, policies, partial ranges, weekdays, conflicts, and provenance tests pass.
14. `generate_plan_from_intent` — deterministic flagship generation, evaluation gating, and history-aware intent tests pass.

Verification: the three `packages/python/tests/test_*.py` package checks pass;
the focused Python suites pass (`123 passed` across analysis, plan,
relationships, target, training, workout, longitudinal, and interop); and the
three database-argument contract checks pass. The unqualified `pytest -q`
command is not valid for this repository because several contract tests
consume `sys.argv[1]` as the database path; the documented per-suite commands
were used instead.

No genuine Python defect was found, so no Python source or regression test was
changed in Part A.

### Exact Part B fixture gaps

`fixtures/cross-language/intent/` already contains resolution and flagship
intent-generation fixtures. These required families do not exist yet:

- `evaluation/`: PlanEvaluation constraints, target gaps, incomplete coverage, relationships, and provenance.
- `history/`: active revisions, windows, timezone/as-of handling, ACTUAL matching, adherence, substitutions, and arbitrary cycles.
- `progression/`: effort classifications, progression/hold/regression, and policy-map decisions.
- `generation/`: direct planning policies, locked/required exercises and families, target allocation, and unsatisfiable constraints.
- `adaptation/`: adaptive progression, substitutions, regeneration, target-maximum, and evaluator gates.

## Repository state

- Branch: `main`
- Current committed HEAD before the next implementation phase: `4290f2d`
  (`feat: match Swift progression edge semantics`)
- The older `564272a release: prepare v1.11.0` commit is superseded. **Do not
  tag or release it.**
- No `v1.11.0` tag has been created.
- `HANDOFF.md` is currently untracked and is user-provided. Preserve it.
- Before each implementation phase, inspect `git status` and preserve unrelated
  user changes; do not discard them.

## Work completed in the working tree

- Swift:
  - native `evaluatePlan(...)` foundation with coverage, target, equipment,
    availability, constraint, completeness, warnings, and provenance output;
  - custom set-credit evaluator regression;
  - offset-aware same-day future-workout exclusion regression;
  - `TrainingEngine` façade for validation, intent resolution, evaluation, and
    current TrainingState derivation.
- Kotlin (deferred future work; retain but do not extend for this release):
  - evaluator foundation and evaluator-gated generator foundation;
  - candidate, day-offset, session-count, contribution, frequency, pattern,
    family, target, and session-minimum primitives;
  - timestamp fixes and regressions.

## Verified commands

- `swift test --package-path packages/swift/FreeExerciseDBPlusPlus` passed
  before the latest Kotlin-only generator edits.
- `gradle --no-daemon test --project-dir packages/kotlin/fedbpp` passed after
  the latest Kotlin changes.

Run Swift tests again after every Swift change. Do not infer full parity from
language-local tests; add Python-authored golden fixtures and compare normalized
results field-by-field.

## Next implementation phase

The previous completion claim is superseded by the execution addendum at the
end of [HANDOFF.md](HANDOFF.md), titled “V1.11 Handoff Remediation and V1.12
Execution Plan”. Begin with **Phase 0 / Part 0A — Baseline**, then proceed in
the addendum’s numbered order.

The addendum records known release-blocking gaps: direct Swift/Python golden
mismatches, incomplete cross-language fixture coverage, missing
`generatePlanFromIntent` coverage in the external Swift consumer, incomplete
TrainingEngine indexes, stale roadmap sections, insufficient audit evidence,
and release/CI sequencing gaps.

Rules for the next implementer:

- Treat `HANDOFF.md` and its addendum as authoritative.
- Complete v1.11 remediation before beginning v1.12.
- Do not move or rewrite the existing `v1.11.0` tag; use a corrective patch
  release if required.
- Commit each numbered part separately after focused verification.
- Preserve unrelated user changes and the user-provided untracked
  `HANDOFF.md`.
- Do not expand Kotlin/R functionality, browse externally, or add LLM,
  network, subprocess, UI, FoundationModels, or CloudKit dependencies.

Part 0A is complete in commit `42fb43b`. Part 1A is complete in commit
`f0e7084`: `ROADMAP.md` has been rewritten so v1.12 is Swift SPM
production hardening, Kotlin is v1.13, and R is v1.14. The roadmap scan found
no stale v1.12 engine/parity assertions.

## Phase 2 remediation — closed

Parts 2A–2K are complete in commit `38e6215` (with the immutable prerequisite
index work retained from the earlier Phase 2 commits). Swift now matches the
Python oracle for evaluation, history/state, progression, generation,
adaptation, intent resolution, and intent-driven generation, including exact
null/missing distinctions, ordering, offsets, IDs, evidence, and provenance.

The Python-authored matrix now has input/expected/metadata triples for 3
evaluation, 2 history, 4 progression, 2 generation, 2 adaptation, and 11
intent cases. It covers partial ranges, custom credits, constraints,
arbitrary cycles, future exclusion, locks, maximum rejection, regeneration,
substitution, effort boundaries, and deterministic IDs. Regeneration is
checked byte-for-byte by `scripts/test_cross_language_fixtures.sh`.

The exact parity harness is `scripts/test_swift_python_parity.sh`; it reports
the first JSON path on failure and passes all supported operations. The
external SPM consumer is `scripts/test_swift_consumer.sh`; it builds outside
the checkout, uses public APIs/resources, and compares all workflow goldens.
The installed-wheel acceptance is
`scripts/test_python_wheel_acceptance.sh`; it verifies the import path is the
fresh virtual environment and exercises all required Python APIs.

Final Phase 2 verification:

- `swift test --package-path packages/swift/FreeExerciseDBPlusPlus` — 42 tests passed.
- `scripts/test_cross_language_fixtures.sh` — deterministic regeneration passed.
- `scripts/test_swift_python_parity.sh` — all exact goldens passed.
- `scripts/test_swift_consumer.sh` — isolated consumer and goldens passed.
- `scripts/test_python_wheel_acceptance.sh` — installed-wheel APIs and goldens passed.
- canonical database, target schema, and relationship checksums passed.

Release metadata is prepared for v1.11.1 in
`docs/releases/v1.11.1.md` and `packages/python/pyproject.toml`; v1.11.0 is
not moved or rewritten. Kotlin and R remain compatibility checks for their
deferred releases and were not expanded in this phase.

## Phase 3 zero-gap audit — closed

Parts 3A–3B are complete. The Python/Swift source, public operation map,
fixtures, package boundary, and every hazard in `HANDOFF.md` Part BI were
reviewed in three complete passes. The field-complete finding ledger is
[`docs/audits/v1.11-python-swift-engine.md`](docs/audits/v1.11-python-swift-engine.md).

All 21 audit findings are fixed or verified as no-gap, with regressions and
commits recorded. The final pass found zero unresolved semantic gaps. Exact
parity, deterministic fixture regeneration, isolated Swift consumer, installed
Python wheel, 42 Swift tests, Kotlin compatibility, syntax, and canonical
artifact checks passed. Phase 3 is closed; v1.12 Swift SPM hardening is the
next separately scoped phase, while Kotlin/R engine ports remain deferred.

## Phase 4 acceptance and release — prepared

The complete local Phase 4A acceptance pass passed: 130 Python tests, release
and mapping contracts, 12 public schema validations, interop/FHIR coverage,
deterministic fixture regeneration, exact Python/Swift parity, external Swift
SPM consumer, installed Python wheel, 42 Swift tests, Kotlin consumer, R
consumer, syntax/dependency checks, and canonical artifact checksums.

The normal `build-db.yml` workflow is the authoritative upstream database
rebuild and exact-SHA gate for Phase 4B. The release workflow requires that
normal CI success on the exact release-preparation commit before v1.11.1 can
be tagged or published. v1.11.0 remains immutable; Kotlin/R engine ports remain
deferred.
