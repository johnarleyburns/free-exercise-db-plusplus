from dataclasses import dataclass
import json
from pathlib import Path
from typing import Any, Iterable, Iterator

from .equipment import EquipmentRegistry
from .localization import locale_candidates, searchable

@dataclass(frozen=True)
class Exercise:
    exercise_id: str
    data: dict[str, Any]

    @property
    def annotation(self) -> dict[str, Any]:
        return self.data.get("annotation", {})

    @property
    def volume_eligible(self) -> bool:
        return bool(self.annotation.get("volumeEligible", False))

    @property
    def required_setup(self) -> list[str]:
        """Canonical equipment IDs needed to perform this exercise."""
        values = self.data.get("requiredSetup", [])
        return [value for value in values if isinstance(value, str)]

    @property
    def localized_names(self) -> dict[str, dict[str, Any]]:
        return self.data.get("localizedNames", {})

    @property
    def localized_instructions(self) -> dict[str, dict[str, Any]]:
        return self.data.get("localizedInstructions", {})

    def localized_instruction_entry(self, locale: str | None = "en") -> dict[str, Any] | None:
        for candidate in locale_candidates(locale):
            value = self.localized_instructions.get(candidate)
            if isinstance(value, dict):
                return value
        return None

    def instructions(self, locale: str | None = "en") -> list[str]:
        """Localized instructions with locale -> base language -> English fallback."""
        entry = self.localized_instruction_entry(locale)
        if entry and isinstance(entry.get("instructions"), list):
            return [str(line) for line in entry["instructions"]]
        return [str(line) for line in self.data.get("source", {}).get("instructions", []) or []]

    def setup_labels(
        self,
        registry: EquipmentRegistry,
        locale: str | None = "en",
    ) -> list[str]:
        return [registry.label(identifier, locale or "en") for identifier in self.required_setup]

    def requires_available(
        self,
        registry: EquipmentRegistry,
        available_equipment: Iterable[str],
    ) -> bool:
        return registry.satisfies(self.required_setup, available_equipment)

    def localized_name(self, locale: str | None = "en") -> dict[str, Any] | None:
        for candidate in locale_candidates(locale):
            value = self.localized_names.get(candidate)
            if isinstance(value, dict):
                return value
        return None

    def preferred_name(self, locale: str | None = "en") -> str:
        entry = self.localized_name(locale)
        if entry and isinstance(entry.get("preferred"), str):
            return entry["preferred"]
        return str(self.data.get("source", {}).get("name", self.exercise_id))

    def aliases(self, locale: str | None = "en") -> list[str]:
        entry = self.localized_name(locale)
        if not entry:
            return []
        values = list(entry.get("aliases", [])) + list(entry.get("searchOnly", []))
        return [value for value in values if isinstance(value, str)]

class Database:
    """Read-only access to a Free Exercise DB++ JSON document."""
    def __init__(self, document: dict[str, Any]):
        if not isinstance(document.get("exercises"), dict):
            raise ValueError("database document must contain an exercises object")
        self._document = document
        self._exercises = {key: Exercise(key, value) for key, value in document["exercises"].items()}
        self._equipment: EquipmentRegistry | None = None

    @classmethod
    def load(cls, path: str | Path) -> "Database":
        return cls(json.loads(Path(path).read_text(encoding="utf-8")))

    @property
    def metadata(self) -> dict[str, Any]:
        return self._document.get("metadata", {})

    @property
    def equipment(self) -> EquipmentRegistry:
        if self._equipment is None:
            self._equipment = EquipmentRegistry.from_database(self.metadata)
        return self._equipment

    def equipment_label(self, equipment_id: str, locale: str | None = "en") -> str:
        return self.equipment.label(equipment_id, locale or "en")

    def normalize_equipment(self, value: str | None) -> str | None:
        return self.equipment.canonical(value)

    def get_exercise(self, exercise_id: str) -> Exercise:
        try:
            return self._exercises[exercise_id]
        except KeyError as exc:
            raise KeyError(f"unknown exerciseId: {exercise_id}") from exc

    def find_exercises(
        self,
        query: str,
        locale: str | None = "en",
        *,
        available_equipment: Iterable[str] | None = None,
        include_partial: bool = False,
    ) -> list[Exercise]:
        needle = searchable(query)
        result = []
        for exercise in self._exercises.values():
            values = [exercise.exercise_id, exercise.data.get("source", {}).get("name", ""), exercise.preferred_name(locale)]
            values.extend(exercise.aliases(locale))
            if any(needle in searchable(str(value)) for value in values):
                result.append(exercise)
        if available_equipment is not None:
            result = self._filter_by_available_equipment(result, available_equipment, include_partial)
        return result

    def search_exercises(
        self,
        query: str = "",
        locale: str | None = "en",
        *,
        available_equipment: Iterable[str] | None = None,
        include_partial: bool = False,
    ) -> list[Exercise]:
        """Search names/aliases and optionally require the caller's gym inventory."""
        return self.find_exercises(
            query,
            locale,
            available_equipment=available_equipment,
            include_partial=include_partial,
        )

    def _filter_by_available_equipment(
        self,
        exercises: Iterable[Exercise],
        available_equipment: Iterable[str],
        include_partial: bool = False,
    ) -> list[Exercise]:
        registry = self.equipment
        available = registry.resolve_available(available_equipment)
        result = []
        for exercise in exercises:
            required = set(exercise.required_setup)
            if required <= available:
                result.append(exercise)
            elif include_partial and required & available:
                result.append(exercise)
        return result

    def exercises_for_available_equipment(
        self,
        available_equipment: Iterable[str],
        *,
        include_partial: bool = False,
    ) -> list[Exercise]:
        """Return exercises performable with exactly the supplied inventory."""
        return self._filter_by_available_equipment(
            self._exercises.values(), available_equipment, include_partial
        )

    def recommend_exercises(
        self,
        available_equipment: Iterable[str],
        locale: str | None = "en",
        *,
        muscle: str | None = None,
        pattern: str | None = None,
        category: str | None = None,
        limit: int | None = None,
        volume_eligible: bool = False,
    ) -> list[Exercise]:
        """Rank performable exercises from simplest setup to most equipment.

        ``available_equipment`` may contain canonical IDs, English aliases
        (including ``pullup``/``pull-up``/``pull up``), or localized labels.
        Bodyweight exercises (empty ``requiredSetup``) are always performable.
        """
        if limit is not None and limit < 1:
            raise ValueError("limit must be positive or None")
        available = self.equipment.resolve_available(available_equipment)
        candidates = []
        for exercise in self._exercises.values():
            if not set(exercise.required_setup) <= available:
                continue
            if volume_eligible and not exercise.volume_eligible:
                continue
            annotation = exercise.annotation
            if muscle is not None and not any(
                muscle in annotation.get(role, [])
                for role in ("direct", "indirect", "stabilizers")
            ):
                continue
            if pattern is not None and pattern not in annotation.get("patterns", []):
                continue
            source = exercise.data.get("source", {})
            if category is not None and source.get("category") != category:
                continue
            candidates.append(exercise)
        candidates.sort(key=lambda exercise: (len(exercise.required_setup), exercise.exercise_id))
        return candidates[:limit] if limit is not None else candidates

    def exercises_for_muscle(self, muscle: str, role: str | None = None) -> list[Exercise]:
        if role is not None and role not in {"direct", "indirect", "stabilizers"}:
            raise ValueError("role must be direct, indirect, or stabilizers")
        result=[]
        for exercise in self._exercises.values():
            ann=exercise.annotation
            roles=[role] if role else ["direct", "indirect", "stabilizers"]
            if any(muscle in ann.get(r, []) for r in roles): result.append(exercise)
        return result

    def __len__(self) -> int: return len(self._exercises)
    def __iter__(self) -> Iterator[Exercise]: return iter(self._exercises.values())
