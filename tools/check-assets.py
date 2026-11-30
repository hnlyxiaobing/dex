#!/usr/bin/env python3
"""Fail-closed asset gate.

Every file under tests/fixtures/ must be registered in tests/ASSETS.md with
(i) a table row, (ii) a matching SHA-256, and (iii) a provenance cell that is
not marked as unresolved ("待核" / "TBD" / "unknown"). Exit 1 on any violation.

Pure Python standard library: runs on the ubuntu-latest CI image as-is.
"""
import hashlib
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "tests", "ASSETS.md")
FIXDIR = os.path.join(ROOT, "tests", "fixtures")
UNRESOLVED = ("待核", "TBD", "unknown", "未确认")


def main() -> int:
    if not os.path.isfile(ASSETS):
        print("check-assets: FAILED (tests/ASSETS.md not found)")
        return 1
    text = open(ASSETS, encoding="utf-8").read()
    fails = []
    if not os.path.isdir(FIXDIR):
        print("check-assets: FAILED (tests/fixtures/ not found)")
        return 1
    names = sorted(n for n in os.listdir(FIXDIR)
                   if os.path.isfile(os.path.join(FIXDIR, n)))
    if not names:
        fails.append("tests/fixtures/ is empty")
    for name in names:
        path = os.path.join(FIXDIR, name)
        digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
        row = re.search(r"^\| `tests/fixtures/%s` \|.*$" % re.escape(name),
                        text, re.M)
        if not row:
            fails.append("%s: no row in tests/ASSETS.md" % name)
            continue
        cells = [c.strip() for c in row.group(0).strip().strip("|").split("|")]
        if digest not in row.group(0).lower():
            fails.append("%s: sha256 mismatch (actual %s)" % (name, digest))
            continue
        provenance = cells[3] if len(cells) > 3 else ""
        hit = [w for w in UNRESOLVED if w in provenance]
        if hit:
            fails.append("%s: provenance still unresolved (%s)" % (name, hit[0]))
    for f in fails:
        print("  -", f)
    print("check-assets:", "PASSED" if not fails else "FAILED",
          "(%d fixture(s))" % len(names))
    return 0 if not fails else 1


if __name__ == "__main__":
    sys.exit(main())
