"""Canonical equipment resolution for restricted-gym search and planning.

The database embeds a multilingual equipment catalog under ``metadata.equipment``.
``requiredSetup`` arrays use the catalog's canonical IDs; this module turns
caller-supplied gym inventory (canonical IDs, English aliases such as
``"pullup bar"``, or localized labels) into a canonical capability set.
"""
from __future__ import annotations

import re
import unicodedata
from typing import Any, Iterable


def _fold(value: str) -> str:
    value = unicodedata.normalize("NFKC", value).casefold()
    value = value.replace("&", " and ")
    value = re.sub(r"[\W_]+", " ", value, flags=re.UNICODE)
    return re.sub(r"\s+", " ", value).strip()


def _variants(value: str) -> set[str]:
    folded = _fold(value)
    if not folded:
        return set()
    variants = {folded, folded.replace(" ", ""), folded.replace(" ", "-")}
    if folded.endswith("s") and len(folded) > 3:
        variants.add(folded[:-1])
    else:
        variants.add(folded + "s")
    return variants


class EquipmentRegistry:
    """Resolve equipment labels and availability against one DB++ document."""

    def __init__(self, document: dict[str, Any] | None):
        document = document or {}
        items = document.get("items")
        if not isinstance(items, dict) or not items:
            raise ValueError("database metadata.equipment must contain items")
        self.document = document
        self.items = items
        self._order = {identifier: index for index, identifier in enumerate(items)}
        self._aliases: dict[str, str] = {}
        self._variants: dict[str, str | None] = {}
        self._build_aliases()

    @classmethod
    def from_database(cls, metadata: dict[str, Any]) -> "EquipmentRegistry":
        return cls(metadata.get("equipment"))

    def _build_aliases(self) -> None:
        for identifier, item in self.items.items():
            labels = item.get("labels", {})
            phrases = [identifier.replace("_", " "), labels.get("en", "")]
            phrases.extend(item.get("aliases", []))
            for phrase in phrases:
                if not isinstance(phrase, str) or not _fold(phrase):
                    continue
                folded = _fold(phrase)
                previous = self._aliases.get(folded)
                if previous is not None and previous != identifier:
                    raise ValueError(
                        f"ambiguous equipment alias {folded!r}: {previous} and {identifier}"
                    )
                self._aliases[folded] = identifier
                for variant in _variants(phrase):
                    if variant in self._aliases and self._aliases[variant] != identifier:
                        continue
                    existing = self._variants.get(variant)
                    if existing is None and variant in self._variants:
                        continue
                    if existing is not None and existing != identifier:
                        self._variants[variant] = None
                    else:
                        self._variants[variant] = identifier
        # Localized labels are display-first convenience aliases. Bind only
        # unambiguous strings so Dutch "band" (tire) does not shadow English
        # "band" (resistance band).
        for identifier, item in self.items.items():
            for locale, label in item.get("labels", {}).items():
                if locale == "en" or not isinstance(label, str) or not _fold(label):
                    continue
                folded = _fold(label)
                if folded in self._aliases and self._aliases[folded] != identifier:
                    continue
                self._aliases.setdefault(folded, identifier)
                for variant in _variants(label):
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
        compact = folded.replace(" ", "")
        matches = {
            identifier
            for alias, identifier in self._aliases.items()
            if alias.replace(" ", "") == compact and identifier is not None
        }
        return matches.pop() if len(matches) == 1 else None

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

    def resolve_available(self, values: Iterable[str]) -> set[str]:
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
        return required_set <= self.resolve_available(available)

    def sorted_ids(self, values: Iterable[str]) -> list[str]:
        return sorted(set(values), key=lambda value: (self._order.get(value, 10**6), value))
