"""Canonical equipment vocabulary and required-setup inference.

The upstream Free Exercise DB stores a single coarse ``source.equipment``
value. DB++ keeps that value for source preservation but adds an explicit,
multi-valued ``requiredSetup`` array so restricted-gym applications can decide
whether an exercise is actually performable with the equipment on hand.

The inference in this module is deliberately conservative: support equipment
(bench, rack, pull-up bar, box, etc.) is added when the exercise name or the
upstream instructions require it, and unclassifiable ``other`` records are
marked ``other_equipment`` rather than assumed to be bodyweight work.
"""
from __future__ import annotations

import json
import re
import unicodedata
from pathlib import Path
from typing import Any, Iterable

ROOT = Path(__file__).resolve().parents[1]
CATALOG_PATH = ROOT / "resources" / "equipment.json"


def _fold(value: str) -> str:
    """Case/punctuation-insensitive text suitable for alias lookup."""
    value = unicodedata.normalize("NFKC", value).casefold()
    value = value.replace("&", " and ")
    value = re.sub(r"[\W_]+", " ", value, flags=re.UNICODE)
    return re.sub(r"\s+", " ", value).strip()


def _spaced(value: str) -> str:
    """Normalized phrase with spaces, used by the inference rules."""
    return _fold(value).replace("-", " ")


def _phrase_variants(value: str) -> set[str]:
    folded = _fold(value)
    if not folded:
        return set()
    variants = {folded}
    no_space = folded.replace(" ", "")
    variants.add(no_space)
    variants.add(folded.replace(" ", "-"))
    # Singular/plural is common in caller-supplied equipment lists.
    if folded.endswith("s") and len(folded) > 3:
        variants.add(folded[:-1])
    else:
        variants.add(folded + "s")
    return {variant for variant in variants if variant}


class EquipmentCatalog:
    def __init__(self, document: dict[str, Any]):
        if document.get("schemaVersion") != "1.0.0":
            raise ValueError("Unsupported equipment catalog schemaVersion")
        items = document.get("items")
        if not isinstance(items, dict) or not items:
            raise ValueError("Equipment catalog must contain items")
        self.document = document
        self.items = items
        self.order = {identifier: index for index, identifier in enumerate(items)}
        self._aliases: dict[str, str] = {}
        self._variants: dict[str, str | None] = {}
        self._build_aliases()

    @classmethod
    def load(cls, path: Path = CATALOG_PATH) -> "EquipmentCatalog":
        return cls(json.loads(path.read_text(encoding="utf-8")))

    def _build_aliases(self) -> None:
        for identifier, item in self.items.items():
            labels = item.get("labels", {})
            english = [identifier.replace("_", " "), labels.get("en", "")]
            english.extend(item.get("aliases", []))
            for phrase in english:
                if not isinstance(phrase, str) or not _fold(phrase):
                    continue
                folded = _fold(phrase)
                previous = self._aliases.get(folded)
                if previous is not None and previous != identifier:
                    raise ValueError(
                        f"Ambiguous equipment alias {folded!r}: {previous} and {identifier}"
                    )
                self._aliases[folded] = identifier
                for variant in _phrase_variants(phrase):
                    if variant in self._aliases and self._aliases[variant] != identifier:
                        continue
                    existing = self._variants.get(variant)
                    if existing is None and variant in self._variants:
                        continue  # already ambiguous
                    if existing is not None and existing != identifier:
                        self._variants[variant] = None
                    else:
                        self._variants[variant] = identifier
        # Localized labels are display strings first and convenience aliases
        # second. Add them only when they are unambiguous across the catalog
        # (for example Dutch "band" means tire while English "band" means a
        # resistance band, so that term is intentionally not globally bound).
        for identifier, item in self.items.items():
            for locale, label in item.get("labels", {}).items():
                if locale == "en" or not isinstance(label, str) or not _fold(label):
                    continue
                folded = _fold(label)
                if folded in self._aliases and self._aliases[folded] != identifier:
                    continue
                self._aliases.setdefault(folded, identifier)
                for variant in _phrase_variants(label):
                    if variant in self._aliases and self._aliases[variant] != identifier:
                        continue
                    existing = self._variants.get(variant)
                    if existing is None and variant in self._variants:
                        continue
                    if existing is not None and existing != identifier:
                        self._variants[variant] = None
                    else:
                        self._variants[variant] = identifier

    def canonical(self, value: str | None) -> str | None:
        if value is None:
            return None
        folded = _fold(str(value))
        if folded in self._aliases:
            return self._aliases[folded]
        if folded in self._variants:
            return self._variants[folded]
        # Try the same phrase with punctuation removed in a slightly more
        # forgiving pass (e.g. "pullup-bar" or "pull_up bar").
        compact = folded.replace(" ", "")
        candidates = {
            identifier
            for alias, identifier in {**self._aliases, **{
                key: value for key, value in self._variants.items() if value is not None
            }}.items()
            if alias.replace(" ", "") == compact
        }
        return candidates.pop() if len(candidates) == 1 else None

    def label(self, identifier: str, locale: str = "en") -> str:
        item = self.items.get(identifier)
        if item is None:
            raise KeyError(f"unknown equipment id: {identifier}")
        labels = item.get("labels", {})
        if locale in labels:
            return labels[locale]
        base = locale.split("-", 1)[0]
        for candidate, label in labels.items():
            if candidate.split("-", 1)[0] == base:
                return label
        return labels.get("en", identifier)

    def labels(self, locale: str = "en") -> dict[str, str]:
        return {identifier: self.label(identifier, locale) for identifier in self.items}

    def expand_available(self, values: Iterable[str]) -> set[str]:
        available: set[str] = set()
        for value in values:
            identifier = self.canonical(value)
            if identifier is None:
                continue
            pending = [identifier]
            while pending:
                current = pending.pop()
                if current in available:
                    continue
                available.add(current)
                pending.extend(self.items.get(current, {}).get("implies", []))
        return available

    def unknown(self, values: Iterable[str]) -> list[str]:
        return [value for value in values if self.canonical(value) is None]

    def satisfies(self, required: Iterable[str], available: Iterable[str]) -> bool:
        required_set = set(required)
        unknown = required_set - set(self.items)
        if unknown:
            raise KeyError(f"unknown required equipment id(s): {sorted(unknown)}")
        return required_set <= self.expand_available(available)

    def sorted_ids(self, values: Iterable[str]) -> list[str]:
        return sorted(set(values), key=lambda value: (self.order.get(value, 10**6), value))


BASE_EQUIPMENT = {
    "barbell": "barbell",
    "dumbbell": "dumbbell",
    "kettlebells": "kettlebell",
    "e-z curl bar": "ez_curl_bar",
    "cable": "cable_machine",
    "machine": "machine",
    "bands": "resistance_band",
    "medicine ball": "medicine_ball",
    "exercise ball": "exercise_ball",
    "foam roll": "foam_roller",
}

# Exercises whose setup cannot be inferred reliably from a generic rule. Each
# value is a complete replacement for the inferred array.
EXPLICIT_REQUIRED_SETUP: dict[str, list[str]] = {
    # Upstream equipment is misleading or the exercise is a named special case.
    "Chair_Squat": ["machine"],
    "Inverted_Row": ["squat_rack"],
    "Bodyweight_Mid_Row": ["pull_up_bar"],
    "Inverted_Row_with_Straps": ["squat_rack", "suspension_trainer"],
    "Body_Tricep_Press": ["squat_rack"],
    "Leg_Lift": ["chair"],
    "Wind_Sprints": ["pull_up_bar"],
    "Bench_Sprint": ["bench"],
    "Platform_Hamstring_Slides": ["sliding_surface", "towel"],
    "Floor_Glute-Ham_Raise": [],
    "Natural_Glute_Ham_Raise": ["machine"],
    "Lying_Hamstring": [],
    "Prone_Manual_Hamstring": [],
    "London_Bridges": ["climbing_rope", "smith_machine"],
    "Crucifix": ["dumbbell"],
    "Air_Bike": [],
    "Crunches": [],
    "Flutter_Kicks": ["bench"],
    "Push-Ups_With_Feet_Elevated": ["bench"],
    "Seated_Leg_Tucks": ["bench"],
    "Seated_Flat_Bench_Leg_Pull-In": ["bench"],
    "Crunch_-_Legs_On_Exercise_Ball": ["exercise_ball"],
    "Drop_Push": ["plyo_box"],
    "Quick_Leap": ["plyo_box"],
    "Single_Leg_Push-off": ["plyo_box"],
    "Single-Leg_Stride_Jump": ["plyo_box"],
    "Stride_Jump_Crossover": ["plyo_box"],
    "Single-Leg_Hop_Progression": ["cone"],
    "Single-Cone_Sprint_Drill": ["cone"],
    "Front_Cone_Hops_or_hurdle_hops": ["cone"],
    "Lateral_Cone_Hops": ["cone"],
    "Side_Hop-Sprint": ["cone"],
    "Single-Leg_Lateral_Hop": ["agility_hurdle"],
    "Hurdle_Hops": ["agility_hurdle"],
    "Donkey_Calf_Raises": ["machine"],
    "Otis-Up": ["dumbbell"],
    "Behind_Head_Chest_Stretch": [],
    "Lying_Bent_Leg_Groin": [],
    "Overhead_Lat": [],
    "Standing_Biceps_Stretch": [],
    "Skating": [],
    "Intermediate_Groin_Stretch": [],
    "Intermediate_Hip_Flexor_and_Quad_Stretch": [],
    "Seated_Hamstring_and_Calf_Stretch": [],
    "Standing_Hamstring_and_Calf_Stretch": [],
    "Peroneals_Stretch": [],
    "Posterior_Tibialis_Stretch": [],
    "Quad_Stretch": [],
    "Barbell_Lunge": ["barbell", "squat_rack"],
    "Barbell_Step_Ups": ["barbell", "squat_rack", "step_platform"],
    "Depth_Jump_Leap": ["plyo_box"],
    "Linear_Depth_Jump": ["plyo_box"],
    "Weighted_Sit-Ups_-_With_Bands": ["decline_bench", "resistance_band"],
    "Floor_Press_with_Chains": ["barbell", "chain", "power_rack"],
    "Svend_Press": ["weight_plate"],
    "Standing_Olympic_Plate_Hand_Squeeze": ["weight_plate"],
    "Wrist_Roller": ["wrist_roller", "weight_plate"],
    "Car_Drivers": ["weight_plate"],
    "Front_Plate_Raise": ["weight_plate"],
    "Plate_Pinch": ["weight_plate"],
    "Plate_Twist": ["weight_plate"],
    "Reverse_Plate_Curls": ["weight_plate"],
    "Lying_Face_Down_Plate_Neck_Resistance": ["weight_plate"],
    "Lying_Face_Up_Plate_Neck_Resistance": ["weight_plate"],
    "Seated_Head_Harness_Neck_Resistance": ["head_harness", "weight_plate"],
    "Sledgehammer_Swings": ["sledgehammer", "tire"],
    "Power_Stairs": ["power_stairs"],
    "Car_Deadlift": ["vehicle"],
    "Conans_Wheel": ["conans_wheel"],
    "Rickshaw_Carry": ["rickshaw"],
    "Rickshaw_Deadlift": ["rickshaw"],
    "Atlas_Stone_Trainer": ["atlas_stone"],
    "Atlas_Stones": ["atlas_stone"],
    "Keg_Load": ["keg"],
    "Sandbag_Load": ["sandbag"],
    "Yoke_Walk": ["yoke"],
    "Farmers_Walk": ["farmers_handles"],
    "Circus_Bell": ["circus_bell"],
    "Log_Lift": ["log"],
    "Trap_Bar_Deadlift": ["trap_bar"],
    "Axle_Deadlift": ["axle_bar"],
    "Chain_Press": ["barbell", "chain"],
    "Chain_Handle_Extension": ["cable_machine", "chain"],
    "Bench_Press_with_Chains": ["barbell", "bench", "squat_rack", "chain"],
    "Box_Squat_with_Chains": ["barbell", "squat_rack", "plyo_box", "chain"],
    "Squat_with_Chains": ["barbell", "squat_rack", "chain"],
    "Bench_Press_-_With_Bands": ["barbell", "bench", "squat_rack", "resistance_band"],
    "Box_Squat_with_Bands": ["barbell", "squat_rack", "plyo_box", "resistance_band"],
    "Squat_with_Bands": ["barbell", "squat_rack", "resistance_band"],
    "Squats_-_With_Bands": ["resistance_band"],
    "Reverse_Band_Bench_Press": ["barbell", "bench", "squat_rack", "resistance_band"],
    "Reverse_Band_Box_Squat": ["barbell", "squat_rack", "plyo_box", "resistance_band"],
    "Reverse_Band_Power_Squat": ["barbell", "squat_rack", "resistance_band"],
    "Reverse_Band_Deadlift": ["barbell", "resistance_band"],
    "Reverse_Band_Sumo_Deadlift": ["barbell", "resistance_band"],
    "Band_Assisted_Pull-Up": ["pull_up_bar", "resistance_band"],
    "Weighted_Pull_Ups": ["pull_up_bar", "weight_plate"],
    "Weighted_Bench_Dip": ["bench", "weight_plate"],
    "One_Arm_Chin-Up": ["pull_up_bar", "towel"],
    "Hanging_Bar_Good_Morning": ["barbell", "squat_rack", "chain"],
    "Seated_Good_Mornings": ["barbell", "squat_rack", "plyo_box"],
    "Good_Morning_off_Pins": ["barbell", "power_rack"],
    "Pin_Presses": ["barbell", "bench", "power_rack"],
    "Rack_Pulls": ["barbell", "power_rack"],
    "Rack_Delivery": ["barbell"],
    "Floor_Press": ["barbell", "power_rack"],
    "Board_Press": ["barbell", "bench", "squat_rack"],
    "Bench_Press_-_Powerlifting": ["barbell", "bench", "squat_rack"],
    "Barbell_Guillotine_Bench_Press": ["barbell", "bench", "squat_rack"],
    "Close-Grip_Barbell_Bench_Press": ["barbell", "bench", "squat_rack"],
    "Decline_Barbell_Bench_Press": ["barbell", "decline_bench", "squat_rack"],
    "Barbell_Incline_Bench_Press_-_Medium_Grip": ["barbell", "adjustable_bench", "squat_rack"],
    "Smith_Machine_Bench_Press": ["smith_machine", "bench"],
    "Smith_Machine_Incline_Bench_Press": ["smith_machine", "adjustable_bench"],
    "Smith_Machine_Decline_Press": ["smith_machine", "decline_bench"],
    "Smith_Machine_Squat": ["smith_machine"],
    "Smith_Machine_Pistol_Squat": ["smith_machine"],
    "Smith_Single-Leg_Split_Squat": ["smith_machine"],
    "Smith_Machine_Leg_Press": ["smith_machine"],
    "Smith_Machine_Close-Grip_Bench_Press": ["smith_machine", "bench"],
    "Machine_Bench_Press": ["machine"],
    "Dip_Machine": ["machine"],
    "Assisted_Dip": ["machine"],
    "Assisted_Chin-Up": ["machine"],
    "Knee_Hip_Raise_On_Parallel_Bars": ["dip_station"],
    "Dips_-_Chest_Version": ["dip_station"],
    "Dips_-_Triceps_Version": ["dip_station"],
    "Parallel_Bar_Dip": ["dip_station"],
    "Ring_Dips": ["rings"],
    "Bench_Dips": ["bench"],
    "Incline_Push-Up": ["bench"],
    "Incline_Push-Up_Close-Grip": ["bench"],
    "Incline_Push-Up_Medium": ["bench"],
    "Incline_Push-Up_Reverse_Grip": ["bench"],
    "Incline_Push-Up_Wide": ["bench"],
    "Decline_Push-Up": ["bench"],
    "Incline_Push-Up_Depth_Jump": ["bench"],
    "Seated_Hip_Flexion": ["chair"],
    "Push-Ups_With_Feet_On_An_Exercise_Ball": ["exercise_ball"],
    "Barbell_Hip_Thrust": ["barbell", "bench"],
    "Glute_Ham_Raise": ["glute_ham_developer"],
    "Hyperextensions_Back_Extensions": ["back_extension_bench"],
    "Hyperextensions_With_No_Hyperextension_Bench": ["bench"],
    "Single-Leg_High_Box_Squat": ["plyo_box", "resistance_band"],
    "Step-up_with_Knee_Raise": ["plyo_box"],
    "Front_Leg_Raises": ["chair"],
    "Side_Leg_Raises": ["chair"],
    "Chest_And_Front_Of_Shoulder_Stretch": ["body_bar"],
    "Round_The_World_Shoulder_Stretch": ["body_bar"],
}


def _base_ids(source: dict[str, Any]) -> set[str]:
    equipment = source.get("equipment")
    if not isinstance(equipment, str):
        return set()
    return {BASE_EQUIPMENT[equipment]} if equipment in BASE_EQUIPMENT else set()


_BENCH_USE_PATTERNS = (
    r"\b(?:flat|decline|incline|adjustable|weight|preacher|abdominal)\s+bench(?:es)?\b",
    r"\bbench(?:es)?\s+(?:or|and)\s+(?:box|boxes|step|platform)\b",
    r"\b(?:on|onto|against|behind|under|beside|next to|edge of|top of|front of|end of)\s+"
    r"(?:a\s+|the\s+)?(?:flat\s+|decline\s+|incline\s+|high\s+|abdominal\s+)?bench(?:es)?\b",
    r"\bbench(?:es)?\b(?:\s+\w+){0,3}\s+(?:behind|under|in front of|next to|beside|directly|edge|support|seat|pad)\b",
    r"\b(?:lie|lies|lying|lay|sit|sits|seated|stand)\b[^.]{0,80}\bbench(?:es)?\b",
)


def _bench_used(instructions: str) -> bool:
    return any(re.search(pattern, instructions) for pattern in _BENCH_USE_PATTERNS)


def infer_required_setup(
    source: dict[str, Any],
    catalog: EquipmentCatalog | None = None,
) -> list[str]:
    """Infer a conservative required-setup array for one exercise record."""
    catalog = catalog or EquipmentCatalog.load()
    exercise_id = source.get("id")
    if exercise_id in EXPLICIT_REQUIRED_SETUP:
        return catalog.sorted_ids(EXPLICIT_REQUIRED_SETUP[exercise_id])

    name = _spaced(str(source.get("name", "")))
    instructions = _spaced(" ".join(str(line) for line in source.get("instructions", []) or []))
    raw_equipment = str(source.get("equipment", "") or "").lower()
    required = _base_ids(source)

    # --- Machines and cable variants -------------------------------------
    if "smith" in name:
        required.discard("machine")
        required.add("smith_machine")
    elif raw_equipment == "machine" and "hack squat" in name:
        required.discard("machine")
        required.add("hack_squat_machine")
    elif raw_equipment == "machine" and "leg press" in name:
        required.discard("machine")
        required.add("leg_press_machine")
    elif "butterfly" in name or "pec deck" in name:
        required.discard("machine")
        required.add("machine")
    if "dip machine" in name or "assisted dip" in name:
        required.discard("dip_station")
        required.add("machine")

    # --- Benches and their adjustability --------------------------------
    if "preacher" in name:
        required.add("preacher_bench")
    if "bench press" in name or "bench dip" in name or "bench jump" in name or "bench sprint" in name:
        if "decline" in name:
            required.add("decline_bench")
        elif "incline" in name:
            required.add("adjustable_bench")
        else:
            required.add("bench")
    elif "bench" in name:
        required.add("bench")
    if "incline" in name and any(
        token in name for token in ("press", "fly", "flye", "curl", "row", "raise", "extension", "bench")
    ):
        required.add("adjustable_bench")
    if "decline" in name and any(
        token in name for token in ("press", "fly", "flye", "crunch", "raise", "extension", "bench")
    ):
        required.add("decline_bench")
    if (
        _bench_used(instructions)
        and raw_equipment not in {"machine"}
        and "bench" not in required
        and "adjustable_bench" not in required
        and "decline_bench" not in required
    ):
        required.add("bench")

    # --- Racks, benches and barbell setup -------------------------------
    if "barbell" in required:
        if "squat" in name and "hack" not in name and "smith" not in name:
            required.add("squat_rack")
        if "floor press" in name:
            required.add("squat_rack")
        elif "bench press" in name or "board press" in name:
            required.add("bench")
            required.add("squat_rack")
        if any(token in name for token in ("rack pull", "rack delivery", "pin press", "good morning off pins")):
            required.add("power_rack")
        if any(token in name for token in ("military press", "shoulder press", "bradford press", "behind the neck press")):
            required.add("squat_rack")
    if any(token in name for token in ("power rack", "squat rack", "pin press", "rack pull")):
        required.add("power_rack")

    # --- Pull-up, hang and dip stations ---------------------------------
    pull_tokens = (
        "pull up", "pullup", "chin up", "chinup", "muscle up", "hanging leg raise",
        "hanging pike", "wind sprints", "scapular pull up", "one handed hang",
        "gorilla chin", "side to side chins", "gironda sternum chins",
    )
    if any(token in name for token in pull_tokens):
        required.add("pull_up_bar")
    if "pull up bar" in instructions or "chin up bar" in instructions or "pullup bar" in instructions:
        required.add("pull_up_bar")
    if "dips" in name and "bench" not in name and "machine" not in name and "ring" not in name:
        required.add("dip_station")
    if "parallel bar" in name and "knee" not in name:
        required.add("dip_station")
    if "dip station" in instructions or "parallel bars" in instructions:
        if "bench dip" not in name and "machine" not in name:
            required.add("dip_station")

    # --- Boxes, steps and platforms -------------------------------------
    if any(token in name for token in (
        "box jump", "box squat", "box skip", "box shuffle", "depth jump",
        "front box jump", "lateral box jump", "high box squat", "seated box jump",
    )):
        required.add("plyo_box")
    if raw_equipment == "barbell" and "box squat" in name:
        required.add("plyo_box")
    if "step up" in name or "step-up" in name or "step ups" in name:
        required.add("step_platform")
        required.discard("bench")
    if "on a bench" in name or "to a bench" in name:
        required.add("bench")
    if "plyo_box" in required:
        required.discard("bench")

    # --- Small implements and support surfaces --------------------------
    if "band" in name or raw_equipment == "bands":
        required.add("resistance_band")
    if "dumbbell" in name or "dumbell" in name:
        required.add("dumbbell")
    if "kettlebell" in name:
        required.add("kettlebell")
    if "barbell" in name:
        required.add("barbell")
    if "smr" in name:
        required.add("foam_roller")
    if "bodybar" in instructions or "body bar" in instructions or "broomstick" in instructions:
        required.add("body_bar")
    if "cone" in name:
        required.add("cone")
    if "hurdle" in name:
        required.add("agility_hurdle")
    if "chain" in name:
        required.add("chain")
    if "medicine ball" in name or raw_equipment == "medicine ball":
        required.add("medicine_ball")
    if "exercise ball" in name or raw_equipment == "exercise ball":
        required.add("exercise_ball")
    if "ab roller" in name:
        required.add("ab_wheel")
    if "balance board" in name:
        required.add("balance_board")
    if "tib bar" in name:
        required.add("tib_bar")
    if "head harness" in name:
        required.add("head_harness")
    if "wrist roller" in name:
        required.add("wrist_roller")
    if "landmine" in name or "t bar row" in name or "long bar row" in name:
        required.add("landmine")
    if "trap bar" in name:
        required.add("trap_bar")
    if "axle" in name:
        required.add("axle_bar")
    if "suspension" in name or "suspended" in name or "with straps" in name:
        required.add("suspension_trainer")
    if "ring dip" in name or "rings" in name:
        required.add("rings")

    # --- Walls, chairs, towels -----------------------------------------
    if "wall" in name or "wall" in instructions:
        required.add("wall")
    if "chair" in name or "chair" in instructions:
        required.add("chair")
    if "towel" in name:
        required.add("towel")

    # --- Cardio machines ------------------------------------------------
    if any(token in name for token in ("treadmill", "jogging treadmill", "running treadmill", "walking treadmill")):
        required.add("treadmill")
    if "stationary bike" in name or "recumbent bike" in name or "air bike" in name:
        required.add("stationary_bike")
    if "elliptical" in name:
        required.add("elliptical_trainer")
    if "rowing stationary" in name or "rowing machine" in name:
        required.add("rowing_machine")
    if "stairmaster" in name or "stair climber" in name:
        required.add("stair_climber")
    if name in {"bicycling"}:
        required.add("bicycle")
    if "jump rope" in name or "rope jumping" in name:
        required.add("jump_rope")

    # --- Strongman and conditioning implements --------------------------
    if "sled" in name or "prowler" in name or "backward drag" in name or "forward drag" in name:
        required.add("sled")
    if "battling ropes" in name or "battle ropes" in name:
        required.add("battle_ropes")
    if "rope climb" in name:
        required.add("climbing_rope")
    if "heavy bag" in name:
        required.add("heavy_bag")
    if "sledgehammer" in name:
        required.add("sledgehammer")
    if "tire flip" in name or "tire" in name:
        required.add("tire")
    if "atlas stone" in name:
        required.add("atlas_stone")
    if "log lift" in name:
        required.add("log")
    if "keg load" in name:
        required.add("keg")
    if "sandbag" in name:
        required.add("sandbag")
    if "yoke walk" in name:
        required.add("yoke")
    if "farmer" in name:
        required.add("farmers_handles")
    if "circus bell" in name:
        required.add("circus_bell")
    if "conan" in name:
        required.add("conans_wheel")
    if "rickshaw" in name:
        required.add("rickshaw")
    if "car deadlift" in name:
        required.add("vehicle")

    # --- Remaining ``other`` records are not assumed to be bodyweight. --
    if raw_equipment == "other" and not required:
        required.add("other_equipment")

    return catalog.sorted_ids(required)
