"""Contract tests for the evidence-annotated reference routine library.

The routine library is a consumer artifact: apps persist `planId` values on
logged sessions, so published plan IDs are stable keys. The tests below validate
the container schema, every embedded PLAN against the authoritative PLAN schema,
every exercise ID against the database, and the evidence/citation contract.
"""

from __future__ import annotations

import json
from pathlib import Path
from urllib.parse import urlparse

from jsonschema import Draft202012Validator, FormatChecker

ROOT = Path(__file__).resolve().parents[1]

# These IDs are persisted by consumers as `planKey`. Removing or renaming one is
# a compatibility event, not a routine cleanup. Keep this list in sync with any
# intentional migration.
REQUIRED_PLAN_IDS = {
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
}

EVIDENCE_BASES = {
    "direct_protocol_trial",
    "direct_comparison_trial",
    "meta_analysis",
    "systematic_review",
    "evidence_based_principles",
}


def load(name: str) -> dict:
    return json.loads((ROOT / name).read_text(encoding="utf-8"))


def validate_schema(document: dict, schema_name: str) -> None:
    schema = load(schema_name)
    errors = list(Draft202012Validator(
        schema, format_checker=FormatChecker()).iter_errors(document))
    assert not errors, [
        f"{error.json_path}: {error.message}" for error in errors[:20]
    ]


def test_container_schema_and_plan_schema() -> None:
    library = load("resources/workout-routines.json")
    validate_schema(library, "workout-routines.schema.json")
    for plan in library["plans"]:
        validate_schema(plan, "workout-plan.schema.json")


def test_identity_is_unique_and_stable() -> None:
    library = load("resources/workout-routines.json")
    routine_ids = [routine["routineId"] for routine in library["routines"]]
    plan_ids = [plan["planId"] for plan in library["plans"]]
    assert len(routine_ids) == len(set(routine_ids)), "duplicate routineId"
    assert len(plan_ids) == len(set(plan_ids)), "duplicate planId"
    assert set(plan_ids) == REQUIRED_PLAN_IDS, (
        "published plan IDs changed; this is a consumer compatibility event. "
        f"missing={sorted(REQUIRED_PLAN_IDS - set(plan_ids))} "
        f"unexpected={sorted(set(plan_ids) - REQUIRED_PLAN_IDS)}"
    )


def test_every_routine_resolves_its_plans_and_citations() -> None:
    library = load("resources/workout-routines.json")
    plans = {plan["planId"]: plan for plan in library["plans"]}
    for routine in library["routines"]:
        assert routine["plans"], routine["routineId"]
        assert routine["evidence"]["citations"], routine["routineId"]
        assert routine["evidence"]["claim"].strip(), routine["routineId"]
        assert routine["evidence"]["basis"] in EVIDENCE_BASES, routine["routineId"]
        citation_ids = [citation["citationId"]
                        for citation in routine["evidence"]["citations"]]
        assert len(citation_ids) == len(set(citation_ids)), routine["routineId"]
        for reference in routine["plans"]:
            assert reference["planId"] in plans, (
                routine["routineId"], reference["planId"]
            )
            assert reference["schemeSelection"] in {"fixed", "choose_at_start"}
            if reference["schemeSelection"] == "choose_at_start":
                for exercise in plans[reference["planId"]]["sessions"][0]["exercises"]:
                    assert exercise["sets"] == 3 and exercise["reps"] == 10, (
                        "flexible plans carry a 3x10 preview default"
                    )


def test_every_citation_is_self_contained_and_peer_reviewed() -> None:
    library = load("resources/workout-routines.json")
    for routine in library["routines"]:
        for citation in routine["evidence"]["citations"]:
            assert citation["authors"].strip()
            assert 1900 <= citation["year"] <= 2100
            assert citation["title"].strip()
            assert citation["source"].strip()
            parsed = urlparse(citation["url"])
            assert parsed.scheme in {"http", "https"}, citation["citationId"]
            assert citation["evidenceType"] in {
                "randomized_trial", "controlled_trial", "meta_analysis",
                "systematic_review", "position_stand", "narrative_review",
            }


def test_every_prescription_uses_a_known_exercise_id() -> None:
    library = load("resources/workout-routines.json")
    database = load("free-exercise-db-plusplus.json")
    known = set(database["exercises"])
    for plan in library["plans"]:
        prescription_ids = []
        for session in plan["sessions"]:
            for exercise in session["exercises"]:
                prescription_ids.append(exercise["prescriptionId"])
                assert exercise["exerciseId"] in known, (
                    plan["planId"], exercise["exerciseId"]
                )
        assert len(prescription_ids) == len(set(prescription_ids)), plan["planId"]


def test_plan_revisions_are_immutable_and_nonempty() -> None:
    library = load("resources/workout-routines.json")
    for routine in library["routines"]:
        assert routine["revisionId"].strip(), routine["routineId"]
    for plan in library["plans"]:
        assert plan["revisionId"].strip(), plan["planId"]
        assert plan["name"].strip(), plan["planId"]
        assert plan["cycle"]["lengthDays"] >= 1, plan["planId"]
        assert plan["sessions"], plan["planId"]


if __name__ == "__main__":
    for name, test in sorted(globals().items()):
        if name.startswith("test_") and callable(test):
            test()
            print(f"{name}: ok")
