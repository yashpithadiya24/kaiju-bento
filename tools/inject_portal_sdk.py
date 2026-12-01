#!/usr/bin/env python3
"""Injects a portal SDK <script> snippet right before </head> in an exported index.html."""

import sys
from pathlib import Path


def main() -> int:
    if len(sys.argv) != 3:
        print("Usage: inject_portal_sdk.py <index_html> <head_snippet_html>", file=sys.stderr)
        return 2
    index_path = Path(sys.argv[1])
    snippet_path = Path(sys.argv[2])
    html = index_path.read_text(encoding="utf-8")
    snippet = snippet_path.read_text(encoding="utf-8").strip()
    if "window.__kbPlatform" in html:
        return 0
    if "</head>" not in html:
        raise RuntimeError(f"Missing </head> tag in {index_path}")
    updated = html.replace("</head>", f"{snippet}\n</head>", 1)
    index_path.write_text(updated, encoding="utf-8")
    print(f"Injected {snippet_path.name} into {index_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
