#!/usr/bin/env python3
"""Link the reference documentation of our modules to the official docs of everything else.

doc-gen4 only links a name that is in its database, and generating the database for Mathlib takes
hours. So `prepare` records the names of the other modules without any content, and `rewrite` turns
the resulting links to pages that do not exist here into links to the official docs.

doc-gen4 also links file paths in docstrings, such as `Tests/Foo.lean`, as if they were modules.
`rewrite` keeps the text of such a link and drops the link.

    reference_links.py prepare <api-docs.db> <list from ListModules.lean> <project>...
    reference_links.py rewrite <doc dir> <list from ListModules.lean> <project>...
"""
import html
import re
import sqlite3
import sys
from pathlib import Path
from urllib.parse import quote

OFFICIAL = "https://leanprover-community.github.io/mathlib4_docs/"


def is_ours(module, projects):
    return module.split(".")[0] in projects


def read_list(path, projects):
    modules, names = [], []
    with open(path, encoding="utf-8") as lines:
        for line in lines:
            fields = line.rstrip("\n").split("\t")
            if fields[0] == "M" and not is_ours(fields[1], projects):
                modules.append(fields[1])
            elif fields[0] == "C" and not is_ours(fields[2], projects):
                names.append((fields[1], fields[2]))
    return modules, names


def prepare(db_path, list_path, projects):
    modules, names = read_list(list_path, projects)
    db = sqlite3.connect(db_path)
    with db:
        db.executemany("INSERT OR IGNORE INTO modules (name) VALUES (?)", [(m,) for m in modules])
        db.executemany(
            "INSERT OR IGNORE INTO internal_names (name, target_module, target_position) VALUES (?, ?, 0)",
            names,
        )
        # `fromDb` generates pages for the import closure of its roots: keep it inside our projects.
        for module in modules:
            db.execute("DELETE FROM module_imports WHERE imported = ?", (module,))
    db.close()
    print(f"recorded {len(names)} external names of {len(modules)} modules")


def rewrite(doc_dir, list_path, projects):
    modules, _ = read_list(list_path, projects)
    pages = {module.replace(".", "/") + ".html" for module in modules}
    href = re.compile(r'href="(?:\.{1,2}/)*([^"#:]+\.html)(?:#([^"]*))?"')

    def to_official(match):
        page, name = match.group(1), match.group(2)
        if page not in pages:
            return match.group(0)
        if name is None:
            return f'href="{OFFICIAL}{page}"'
        return f'href="{OFFICIAL}find/?pattern={quote(html.unescape(name), safe="")}#doc"'

    root = Path(doc_dir)
    anchor = re.compile(r'<a href="(?:\.{1,2}/)*([^"#:]+\.html)(?:#[^"]*)?">(.*?)</a>')

    def drop_dead_link(match):
        return match.group(0) if (root / match.group(1)).exists() else match.group(2)

    changed = 0
    for path in root.rglob("*.html"):
        text = path.read_text(encoding="utf-8")
        new = anchor.sub(drop_dead_link, href.sub(to_official, text))
        if new != text:
            path.write_text(new, encoding="utf-8")
            changed += 1
    print(f"rewrote links in {changed} pages")


if __name__ == "__main__":
    command, target, list_file, *project_names = sys.argv[1:]
    {"prepare": prepare, "rewrite": rewrite}[command](target, list_file, set(project_names))
