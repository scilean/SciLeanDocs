#!/usr/bin/env bash
# Build `.lake/build/doc`, the doc-gen4 pages of our projects only.
#
# Not `lake build NumLean:docs`: that facet also generates documentation for every imported module,
# which is thousands of Mathlib modules, and the published site is limited to 1 GB. This runs the same
# doc-gen4 commands on our modules; other names link to the official docs (`scripts/reference_links.py`).
set -euo pipefail
cd "$(dirname "$0")/.."

projects=(NumLean NumLeanAD NumLeanOpenCL SciLean)
jobs=${JOBS:-8}
build=.lake/build
docgen=.lake/packages/doc-gen4/.lake/build/bin/doc-gen4
list=$build/modules.tsv

lake build "${projects[@]}" doc-gen4/doc-gen4
rm -rf "$build/doc" "$build/doc-data" "$build"/api-docs.db*
mkdir -p "$build"

lake env lean --run ListModules.lean "${projects[@]}" > "$list"
lake env "$docgen" bibPrepass --build "$build" --none

args=$(mktemp)
trap 'rm -f "$args"' EXIT
for project in "${projects[@]}"; do
  commit=$(git -C ".lake/packages/$project" rev-parse HEAD)
  awk -F'\t' -v p="$project" '$1 == "M" && ($2 == p || index($2, p ".") == 1) { print $2 }' "$list" |
    while read -r module; do
      printf '%s\n%s\n' "$module" "https://github.com/scilean/$project/blob/$commit/${module//.//}.lean"
    done >> "$args"
done

echo "documenting $(( $(wc -l < "$args") / 2 )) modules"
# `single` adds one module to the database. Warnings go to stdout, keep only the failures.
lake env xargs -a "$args" -L 2 -P "$jobs" sh -c \
  '"$0" single --build "$1" "$2" api-docs.db "$3" > /dev/null' "$docgen" "$build"

python3 scripts/reference_links.py prepare "$build/api-docs.db" "$list" "${projects[@]}"
lake env "$docgen" fromDb --build "$build" --manifest "$build/doc-manifest.json" "$build/api-docs.db" "${projects[@]}"
python3 scripts/reference_links.py rewrite "$build/doc" "$list" "${projects[@]}"
python3 scripts/ai_warning.py "$build/doc"
du -sh "$build/doc"
