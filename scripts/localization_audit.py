#!/usr/bin/env python3
"""Audit ARB parity and find common hardcoded UI strings.

Run from the repository root:
    python3 scripts/localization_audit.py
    python3 scripts/localization_audit.py --list-hardcoded
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ARB_DIR = ROOT / "lib" / "l10n"
LOCALES = ("en", "ru", "es", "fr", "zh")
UI_LITERAL = re.compile(
    r"\b(?:Text|SelectableText|Tooltip|SnackBar|InputDecoration)\s*\("
    r"[^;\n]{0,160}?(['\"])([^'\"\n]{2,})\1"
    r"|\b(?:tooltip|hintText|labelText|helperText|errorText)\s*:\s*"
    r"(['\"])([^'\"\n]{2,})\3"
)


def audit_arb() -> int:
    catalogs = {}
    failures = 0
    for locale in LOCALES:
        path = ARB_DIR / f"app_{locale}.arb"
        try:
            catalogs[locale] = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as error:
            print(f"ERROR: cannot read {path.relative_to(ROOT)}: {error}")
            failures += 1

    if "en" not in catalogs:
        return failures + 1

    template = {key for key in catalogs["en"] if not key.startswith("@")}
    for locale, catalog in catalogs.items():
        keys = {key for key in catalog if not key.startswith("@")}
        missing = sorted(template - keys)
        extra = sorted(keys - template)
        print(
            f"{locale}: {len(keys)} messages; "
            f"{len(missing)} missing; {len(extra)} extra"
        )
        if missing:
            print(f"  Missing: {', '.join(missing[:20])}")
            failures += len(missing)
        if extra:
            print(f"  Extra: {', '.join(extra[:20])}")
            failures += len(extra)

    for locale in LOCALES:
        if locale == "en" or locale not in catalogs:
            continue
        catalog = catalogs[locale]
        same = [
            key
            for key in template
            if isinstance(catalog.get(key), str)
            and catalog.get(key) == catalogs["en"].get(key)
            and len(str(catalog[key])) > 2
        ]
        print(f"{locale}: {len(same)} messages exactly match English")

    return failures


def find_hardcoded(list_all: bool) -> int:
    candidate_count = 0
    for path in sorted((ROOT / "lib").rglob("*.dart")):
        if "/l10n/" in path.as_posix() or path.name.endswith(".g.dart"):
            continue
        for line_number, line in enumerate(
            path.read_text(encoding="utf-8", errors="ignore").splitlines(), 1
        ):
            if "AppLocalizations" in line or "l10n." in line:
                continue
            if "isRu ?" in line or "languageCode == 'ru'" in line:
                print(
                    f"LOCALE BRANCH {path.relative_to(ROOT)}:{line_number}: "
                    f"{line.strip()[:180]}"
                )
                candidate_count += 1
            match = UI_LITERAL.search(line)
            if match:
                literal = match.group(2) or match.group(4) or ""
                if not literal or "package:" in literal or "http" in literal:
                    continue
                # Ignore a single identifier/command token; this report is a
                # review queue, not a parser, so keep its heuristic explicit.
                if not re.search(r"[A-Za-zА-Яа-яЁё]{3,}\s+[A-Za-zА-Яа-яЁё]{2,}", literal):
                    continue
                candidate_count += 1
                if list_all:
                    print(
                        f"STRING {path.relative_to(ROOT)}:{line_number}: "
                        f"{literal[:180]}"
                    )
    print(f"Potential hardcoded UI strings / locale branches: {candidate_count}")
    return candidate_count


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--list-hardcoded",
        action="store_true",
        help="print candidate literal strings with file and line",
    )
    args = parser.parse_args()
    failures = audit_arb()
    find_hardcoded(args.list_hardcoded)
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
