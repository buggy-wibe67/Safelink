#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: 2026 SafeLink contributors
"""Remplace le nom FluffyChat par SafeLink dans les VALEURS des traductions.

Les clés ne changent pas (pas de conflit de code). Les textes de soutien au
projet amont sont conservés (crédit à FluffyChat). À relancer après chaque
fusion d'une version amont : en cas de conflit sur lib/l10n/*.arb, prendre la
version amont puis relancer ce script.

Usage : python3 tools/branding/rebrand_l10n.py client/lib/l10n
"""
import glob
import json
import os
import sys
from collections import OrderedDict

KEEP = {"supportFluffyChat", "possibleByYou"}
REPLACEMENTS = [
    ("fluffychat.im", "github.com/buggy-wibe67/Safelink"),
    ("FluffyChat", "SafeLink"),
]


def main(folder):
    changed = 0
    for path in sorted(glob.glob(os.path.join(folder, "intl_*.arb"))):
        with open(path, encoding="utf-8") as f:
            data = json.load(f, object_pairs_hook=OrderedDict)
        modified = False
        for key, value in data.items():
            if key.startswith("@") or key in KEEP or not isinstance(value, str):
                continue
            new = value
            for a, b in REPLACEMENTS:
                new = new.replace(a, b)
            if new != value:
                data[key] = new
                modified = True
                changed += 1
        if modified:
            with open(path, "w", encoding="utf-8") as f:
                json.dump(data, f, ensure_ascii=False, indent=4)
                f.write("\n")
    print(f"{changed} valeurs modifiées")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "client/lib/l10n")
