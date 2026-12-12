import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1]))
from fedbpp import RoutineLibrary

ROOT = Path(__file__).parents[3]
DB_PATH = ROOT / "free-exercise-db-plusplus.json"


def test_packaged_routine_library_loads_and_validates():
    library = RoutineLibrary.load()
    assert library.schema_version == "0.1.0"
    assert library.library_version == "1.0.0"
    assert len(library.routines) == 9
    assert len(library.plans) == 35
    assert library.routine_for_plan("preset-push").routine_id == "split-templates"
    assert library.plan("preset-5x5-1a").document["name"] == "5×5 Week 1A"


def test_every_routine_has_evidence_and_resolves_its_plans():
    library = RoutineLibrary.load()
    for routine in library.routines:
        assert routine.plans, routine.routine_id
        assert routine.evidence.citations, routine.routine_id
        assert routine.evidence.claim.strip(), routine.routine_id
        assert routine.evidence.basis in {
            "direct_protocol_trial", "direct_comparison_trial", "meta_analysis",
            "systematic_review", "evidence_based_principles",
        }
        for reference in routine.plans:
            assert library.plan(reference.plan_id)
            assert reference.scheme_selection in {"fixed", "choose_at_start"}


def test_every_plan_uses_known_exercises_and_stable_ids():
    from fedbpp import Database
    library = RoutineLibrary.load()
    database = Database.load(DB_PATH)
    expected = {
        "preset-5x5-1a", "preset-5x5-1b", "preset-5x5-2a", "preset-5x5-2b",
        "preset-push", "preset-pull", "preset-legs", "preset-upper", "preset-lower",
        "preset-chest", "preset-back-bi", "preset-cali-push", "preset-cali-pull",
        "preset-cali-legs", "preset-oly-snatch", "preset-oly-cj", "preset-oly-mixed",
        "preset-531-squat", "preset-531-bench", "preset-531-deadlift", "preset-531-press",
        "preset-dup-heavy", "preset-dup-hypertrophy", "preset-dup-power",
        "preset-lp-w1", "preset-lp-w2", "preset-lp-w3", "preset-lp-w4",
        "preset-cluster", "preset-ppl-push-a", "preset-ppl-pull-a", "preset-ppl-legs-a",
        "preset-ppl-push-b", "preset-ppl-pull-b", "preset-ppl-legs-b",
    }
    assert set(library.plan_ids) == expected
    for plan in library.plans:
        for session in plan.document["sessions"]:
            for exercise in session["exercises"]:
                database.get_exercise(exercise["exerciseId"])


def test_directly_studied_routines_are_marked_conservatively():
    library = RoutineLibrary.load()
    assert library.routine("daily-undulating-periodization").evidence.is_directly_studied
    assert library.routine("olympic-weightlifting").evidence.is_directly_studied
    assert not library.routine("five-by-five").evidence.is_directly_studied
    assert not library.routine("five-three-one").evidence.is_directly_studied
