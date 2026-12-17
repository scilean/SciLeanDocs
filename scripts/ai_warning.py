#!/usr/bin/env python3
"""Put the warning that the documentation is largely AI-written at the top of every page of the reference, as the
manual has it.

    ai_warning.py <doc dir>
"""
import re
import sys
from pathlib import Path

TEXT = "Written largely by AI, with little human review."
BANNER = ('<div class="ai-warning" role="note" style="background:#fff3cd;border:2px solid #d39e00;'
          'border-radius:4px;color:#533f03;padding:.6em 1em;margin:.5em 0 1em;font-size:.95em">'
          f'<strong>{TEXT}</strong></div>')
MAIN = re.compile(r"<main\b[^>]*>")


def main(doc_dir):
    done = 0
    for page in Path(doc_dir).rglob("*.html"):
        text = page.read_text(encoding="utf-8")
        if 'class="ai-warning"' in text:
            continue
        m = MAIN.search(text)
        if not m:
            continue
        page.write_text(text[:m.end()] + BANNER + text[m.end():], encoding="utf-8")
        done += 1
    if not done:
        sys.exit(f"{doc_dir}: no page with a <main> got the warning")
    print(f"AI warning on {done} pages")


if __name__ == "__main__":
    main(*sys.argv[1:])
