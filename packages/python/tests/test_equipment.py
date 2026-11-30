import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1]))
from fedbpp import Database, EquipmentRegistry

ROOT = Path(__file__).parents[3]
DB_PATH = ROOT / "free-exercise-db-plusplus.json"


def test_required_setup_contract():
    db = Database.load(DB_PATH)
    ids = set(db.equipment.items)
    for exercise in db:
        required = exercise.required_setup
        assert isinstance(required, list), exercise.exercise_id
        assert len(required) == len(set(required)), exercise.exercise_id
        assert set(required) <= ids, (exercise.exercise_id, required)
        assert "body only" not in required
        assert "bodyweight" not in required


def test_required_setup_golden_examples():
    db = Database.load(DB_PATH)
    assert set(db.get_exercise("Barbell_Bench_Press_-_Medium_Grip").required_setup) == {
        "barbell", "bench", "squat_rack"
    }
    assert set(db.get_exercise("Dumbbell_Bench_Press").required_setup) == {"dumbbell", "bench"}
    assert db.get_exercise("Pullups").required_setup == ["pull_up_bar"]
    assert db.get_exercise("Bodyweight_Squat").required_setup == []
    assert set(db.get_exercise("Barbell_Squat").required_setup) == {"barbell", "squat_rack"}
    assert set(db.get_exercise("Box_Squat").required_setup) == {
        "barbell", "squat_rack", "plyo_box"
    }
    assert set(db.get_exercise("Band_Assisted_Pull-Up").required_setup) == {
        "pull_up_bar", "resistance_band"
    }
    assert db.get_exercise("Machine_Bench_Press").required_setup == ["machine"]
    assert db.get_exercise("Dip_Machine").required_setup == ["machine"]
    assert db.get_exercise("Bench_Dips").required_setup == ["bench"]
    assert "dip_station" not in db.get_exercise("Bench_Dips").required_setup


def test_equipment_alias_normalization_and_translations():
    db = Database.load(DB_PATH)
    for value in ("pullup bar", "pull-up bar", "PULL UP BAR", "chin-up bar"):
        assert db.normalize_equipment(value) == "pull_up_bar", value
    assert db.normalize_equipment("dumbbells") == "dumbbell"
    assert db.normalize_equipment("bands") == "resistance_band"
    assert db.normalize_equipment("barra de dominadas") == "pull_up_bar"
    assert db.normalize_equipment("mancuernas") == "dumbbell"
    assert db.normalize_equipment("not a gym item") is None
    assert db.equipment_label("pull_up_bar", "es") == "Barra de dominadas"
    assert db.equipment_label("pull_up_bar", "ja")


def test_equipment_catalog_translated_in_every_locale():
    db = Database.load(DB_PATH)
    manifest = __import__("json").loads((ROOT / "translations/locale-manifest.json").read_text(encoding="utf-8"))
    for locale in manifest["supportedLocales"]:
        for equipment_id, item in db.equipment.items.items():
            label = item["labels"].get(locale)
            assert isinstance(label, str) and label.strip(), (locale, equipment_id)


def test_capability_implications():
    db = Database.load(DB_PATH)
    registry = db.equipment
    assert registry.satisfies(["bench"], {"adjustable_bench"})
    assert not registry.satisfies(["adjustable_bench"], {"bench"})
    assert registry.satisfies(["squat_rack"], {"power_rack"})
    assert not registry.satisfies(["power_rack"], {"squat_rack"})
    assert registry.satisfies(["pull_up_bar", "dip_station"], {"pull_up_dip_station"})
    assert registry.satisfies([], {"anything"})


def test_hotel_gym_search_and_recommendations():
    db = Database.load(DB_PATH)
    inventory = {"dumbbell", "bench"}

    recommended = {exercise.exercise_id for exercise in db.recommend_exercises(inventory)}
    assert "Dumbbell_Bench_Press" in recommended
    assert "Dumbbell_Bicep_Curl" in recommended
    assert "Pushups" in recommended
    assert "Barbell_Bench_Press_-_Medium_Grip" not in recommended
    assert "Barbell_Squat" not in recommended
    assert "Pullups" not in recommended
    assert "Incline_Dumbbell_Press" not in recommended

    search = db.search_exercises("press", available_equipment=inventory)
    ids = {exercise.exercise_id for exercise in search}
    assert "Dumbbell_Bench_Press" in ids
    assert "Barbell_Bench_Press_-_Medium_Grip" not in ids

    chest = db.recommend_exercises(inventory, muscle="chest", volume_eligible=True)
    chest_ids = {exercise.exercise_id for exercise in chest}
    assert "Dumbbell_Bench_Press" in chest_ids
    assert "Barbell_Bench_Press_-_Medium_Grip" not in chest_ids
    assert chest == sorted(chest, key=lambda exercise: (len(exercise.required_setup), exercise.exercise_id))


def test_partial_matches_can_be_requested():
    db = Database.load(DB_PATH)
    partial = {
        exercise.exercise_id
        for exercise in db.exercises_for_available_equipment({"barbell"}, include_partial=True)
    }
    assert "Barbell_Bench_Press_-_Medium_Grip" in partial
    full = {
        exercise.exercise_id
        for exercise in db.exercises_for_available_equipment({"barbell"})
    }
    assert "Barbell_Bench_Press_-_Medium_Grip" not in full


def test_localized_instructions_available_everywhere():
    db = Database.load(DB_PATH)
    manifest = __import__("json").loads((ROOT / "translations/locale-manifest.json").read_text(encoding="utf-8"))
    exercise = db.get_exercise("Pullups")
    english = exercise.instructions("en")
    assert english
    for locale in manifest["supportedLocales"]:
        lines = exercise.instructions(locale)
        assert len(lines) == len(english), locale
        assert all(line.strip() for line in lines), locale
        entry = exercise.localized_instruction_entry(locale)
        if locale != "en":
            assert entry is not None, locale
            assert entry["reviewStatus"] in {"provisional", "reviewed"}, locale
            assert entry["machineTranslated"] is True, locale
            assert entry["sourceRefs"], locale
    assert "barra" in " ".join(exercise.instructions("es")).lower()
    assert "stange" in " ".join(exercise.instructions("de")).lower()


def test_equipment_registry_can_be_built_from_metadata():
    db = Database.load(DB_PATH)
    registry = EquipmentRegistry.from_database(db.metadata)
    assert registry.label("dumbbell", "pt-BR")
    assert registry.canonical("halteres") == "dumbbell"
