#!/usr/bin/env python3
"""Contract checks for DB++-owned catalog additions."""
import json
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
manifest = json.loads((root / "src/catalog_additions.json").read_text(encoding="utf-8"))
db = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
relationships = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))

entries = manifest["entries"]
assert len(entries) == 65
assert len({entry["id"] for entry in entries}) == len(entries)
assert manifest["reviewedOn"] == "2026-11-16"
assert {"keiser", "hammer_strength", "precor", "life_fitness", "matrix"} <= set(manifest["vendorSources"])

for entry in entries:
    assert entry["id"] in db["exercises"], entry["id"]
    assert entry["vendors"] or entry.get("sourceRefs")
    assert set(entry["patterns"]) <= set(db["metadata"]["evidence"]["patterns"])
    record = db["exercises"][entry["id"]]
    expected_images = [f"{entry['id']}/0.jpg", f"{entry['id']}/1.jpg"]
    assert entry["images"] == expected_images
    assert record["source"]["images"] == expected_images
    provenance = entry["imageProvenance"]
    assert provenance["matchLevel"] in {"exact", "close", "approximate"}
    assert provenance["license"] in {"CC0 1.0 Universal", "CC BY-SA 4.0"}
    assert provenance["licenseUrl"].startswith("https://creativecommons.org/")
    assert provenance["credit"].strip() and provenance["sourceUrl"].startswith("https://")
    assert len(provenance["originalAssetUrls"]) == 2
    for relative in expected_images:
        image = root / "exercises" / relative
        assert image.is_file(), image
        assert image.stat().st_size > 1000, image
        assert image.read_bytes()[:3] == b"\xff\xd8\xff", image
    assert record["source"].get("aliases", []) == entry.get("aliases", [])
    assert record["annotation"]["patterns"] == entry["patterns"]
    assert record["annotation"]["direct"] == entry["direct"]

for exercise_id, record in db["exercises"].items():
    assert record["source"].get("images") == [f"{exercise_id}/0.jpg", f"{exercise_id}/1.jpg"], exercise_id

assert db["metadata"]["curatedExerciseCount"] == 65
assert db["metadata"]["upstreamExerciseCount"] == 873
assert db["metadata"]["outputExerciseCount"] == 938
assert db["exercises"]["Cable_Push_Pull"]["source"]["name"] == "Cable Push-Pull"
assert db["exercises"]["Machine_Rotary_Torso"]["source"]["name"] == "Machine Rotary Torso"

mapped = {row["sourceExerciseId"]: row for row in relationships["relationships"]}
for entry in entries:
    assert mapped[entry["id"]]["familyId"] == entry["family"]
    assert mapped[entry["id"]]["confidence"] == "high"

print("catalog expansion contract passed: 65 curated exercises, 938 total")
