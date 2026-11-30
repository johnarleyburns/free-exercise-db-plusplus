#!/usr/bin/env python3
import json
import sys
from pathlib import Path

db = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
m = db["metadata"]

assert m["completeness"] == "full"
assert m["sourceExerciseCount"] == m["outputExerciseCount"]
assert m["outputExerciseCount"] == len(db["exercises"])
assert m["setCredits"] == {
    "direct": 1.0,
    "indirect": 0.5,
    "stabilizer": 0.0,
}

ontology = set(m["muscleOntology"])
evidence = m["evidence"]
refs = evidence["references"]
patterns = evidence["patterns"]

equipment = m["equipment"]
equipment_ids = set(equipment["items"])
supported_locales = m["localization"]["supportedLocales"]
assert equipment["defaultLocale"] == "en"
assert equipment["supportedLocales"] == supported_locales
for equipment_id, item in equipment["items"].items():
    assert set(item["labels"]) == set(supported_locales), (equipment_id, sorted(item["labels"]))
    assert all(label.strip() for label in item["labels"].values()), equipment_id
    assert set(item["implies"]) <= equipment_ids, equipment_id

instruction_catalogs = m["localization"]["instructionCatalogs"]
assert set(instruction_catalogs) == set(supported_locales) - {"en"}

used_patterns = set()

for key, rec in db["exercises"].items():
    assert key == rec["exerciseId"], (key, rec["exerciseId"])

    required = rec["requiredSetup"]
    assert isinstance(required, list) and len(required) == len(set(required)), key
    assert set(required) <= equipment_ids, (key, required)
    assert "body only" not in required and "bodyweight" not in required, key

    localized_instructions = rec["localizedInstructions"]
    assert set(localized_instructions) == set(supported_locales) - {"en"}, key
    source_count = len(rec["source"]["instructions"])
    for locale, entry in localized_instructions.items():
        assert len(entry["instructions"]) == source_count, (key, locale)
        assert all(
            not source.strip() or line.strip()
            for source, line in zip(rec["source"]["instructions"], entry["instructions"])
        ), (key, locale)
        assert entry["reviewStatus"] in {"reviewed", "provisional", "untranslated"}, (key, locale)
        assert entry["machineTranslated"] is True, (key, locale)
        assert entry["sourceRefs"], (key, locale)

    ann = rec["annotation"]
    direct = set(ann["direct"])
    indirect = set(ann["indirect"])
    stabilizers = set(ann["stabilizers"])

    assert direct <= ontology
    assert indirect <= ontology
    assert stabilizers <= ontology

    assert not (direct & indirect), (key, "direct/indirect overlap")
    assert not (direct & stabilizers), (key, "direct/stabilizer overlap")
    assert not (indirect & stabilizers), (key, "indirect/stabilizer overlap")

    for pattern in ann["patterns"]:
        assert pattern in patterns, (key, pattern)
        used_patterns.add(pattern)

    for ref in ann["evidenceRefs"]:
        assert ref.startswith("pattern:"), (key, ref)
        pattern = ref.split(":", 1)[1]
        assert pattern in patterns, (key, ref)

for pattern in used_patterns:
    assert patterns[pattern]["status"] != "provisional", pattern

for pattern, pdata in patterns.items():
    for ref_id in pdata["references"]:
        assert ref_id in refs, (pattern, ref_id)

print(
    f"release contract passed: {len(db['exercises'])} exercises, "
    f"{len(used_patterns)} used patterns"
)
