"""Evidence-annotated reference routines packaged with Free Exercise DB++.

Routine metadata and PLAN documents live in ``resources/workout-routines.json``
and are mirrored into every language package. The Python API validates the
container schema and every embedded PLAN before exposing them, so a consumer
cannot accidentally launch an unvalidated prescription.
"""
from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from .plan import Plan

ROOT = Path(__file__).with_name("schemas")
SCHEMA_PATH = ROOT / "workout-routines.schema.json"


@dataclass(frozen=True)
class RoutineCitation:
    citation_id: str
    authors: str
    year: int
    title: str
    source: str
    url: str
    doi: str | None
    evidence_type: str


@dataclass(frozen=True)
class RoutineEvidence:
    basis: str
    claim: str
    principles: tuple[str, ...]
    citations: tuple[RoutineCitation, ...]

    @property
    def is_directly_studied(self) -> bool:
        return self.basis in {"direct_protocol_trial", "direct_comparison_trial"}


@dataclass(frozen=True)
class RoutinePlanReference:
    plan_id: str
    scheme_selection: str


@dataclass(frozen=True)
class ReferenceRoutine:
    routine_id: str
    revision_id: str
    name: str
    summary: str
    category: str
    tags: tuple[str, ...]
    notes: str | None
    evidence: RoutineEvidence
    plans: tuple[RoutinePlanReference, ...]


class RoutineLibrary:
    """Read-only routine library with validated PLAN documents."""

    def __init__(self, document: dict[str, Any], *, validate: bool = True):
        self._document = document
        self.schema_version = str(document.get("schemaVersion", ""))
        self.library_version = str(document.get("libraryVersion", ""))
        self.description = document.get("description")
        self.routines = tuple(self._routine(value) for value in document["routines"])
        self._plans = {
            plan["planId"]: Plan.from_dict(plan, validate=validate)
            for plan in document["plans"]
        }
        self._routines_by_id = {routine.routine_id: routine for routine in self.routines}
        if validate:
            self._validate_container()

    @classmethod
    def load(cls, path: str | Path | None = None, *, validate: bool = True) -> "RoutineLibrary":
        if path is None:
            path = Path(__file__).with_name("data") / "workout-routines.json"
            if not path.exists():
                path = Path(__file__).resolve().parents[3] / "resources" / "workout-routines.json"
        document = json.loads(Path(path).read_text(encoding="utf-8"))
        return cls(document, validate=validate)

    @property
    def plans(self) -> tuple[Plan, ...]:
        return tuple(self._plans.values())

    @property
    def plan_ids(self) -> tuple[str, ...]:
        return tuple(self._plans)

    def plan(self, plan_id: str) -> Plan:
        try:
            return self._plans[plan_id]
        except KeyError as exc:
            raise KeyError(f"unknown planId: {plan_id}") from exc

    def routine(self, routine_id: str) -> ReferenceRoutine:
        try:
            return self._routines_by_id[routine_id]
        except KeyError as exc:
            raise KeyError(f"unknown routineId: {routine_id}") from exc

    def routine_for_plan(self, plan_id: str) -> ReferenceRoutine | None:
        for routine in self.routines:
            if any(reference.plan_id == plan_id for reference in routine.plans):
                return routine
        return None

    def plans_for(self, routine_id: str) -> tuple[Plan, ...]:
        return tuple(self.plan(reference.plan_id)
                     for reference in self.routine(routine_id).plans)

    def _validate_container(self) -> None:
        try:
            from jsonschema import Draft202012Validator, FormatChecker
        except ImportError as exc:  # pragma: no cover - jsonschema is a dependency
            raise RuntimeError("routine validation requires the jsonschema package") from exc
        schema = json.loads(SCHEMA_PATH.read_text(encoding="utf-8"))
        errors = list(Draft202012Validator(
            schema, format_checker=FormatChecker()).iter_errors(self._document))
        if errors:
            raise ValueError("; ".join(
                f"{'.'.join(str(part) for part in error.absolute_path) or '<root>'}: "
                f"{error.message}" for error in errors))
        routine_ids = [routine.routine_id for routine in self.routines]
        if len(routine_ids) != len(set(routine_ids)):
            raise ValueError("routineId values must be unique")
        for routine in self.routines:
            if not routine.plans:
                raise ValueError(f"{routine.routine_id}: at least one plan is required")
            if not routine.evidence.citations:
                raise ValueError(f"{routine.routine_id}: at least one citation is required")
            for reference in routine.plans:
                if reference.plan_id not in self._plans:
                    raise ValueError(
                        f"{routine.routine_id}: unknown planId {reference.plan_id}")

    @staticmethod
    def _routine(value: dict[str, Any]) -> ReferenceRoutine:
        evidence = value["evidence"]
        return ReferenceRoutine(
            routine_id=value["routineId"],
            revision_id=value["revisionId"],
            name=value["name"],
            summary=value["summary"],
            category=value["category"],
            tags=tuple(value.get("tags", [])),
            notes=value.get("notes"),
            evidence=RoutineEvidence(
                basis=evidence["basis"],
                claim=evidence["claim"],
                principles=tuple(evidence.get("principles", [])),
                citations=tuple(RoutineCitation(
                    citation_id=item["citationId"],
                    authors=item["authors"],
                    year=item["year"],
                    title=item["title"],
                    source=item["source"],
                    url=item["url"],
                    doi=item.get("doi"),
                    evidence_type=item["evidenceType"],
                ) for item in evidence["citations"]),
            ),
            plans=tuple(RoutinePlanReference(
                plan_id=item["planId"],
                scheme_selection=item["schemeSelection"],
            ) for item in value["plans"]),
        )
