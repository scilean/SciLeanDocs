# SciLean documentation

Source of <https://scilean.github.io/>: the title page, the reference documentation, the manual and
the blog of the SciLean projects. Updated once per Lean toolchain bump.

## Build

Dependencies are pinned in `lake-manifest.json` and `reference/lake-manifest.json`.

```sh
lake exe cache get
lake build
scripts/build_reference.sh
scripts/build_site.sh
python3 -m http.server 8000 --directory _site
```

The reference documentation covers only the SciLean projects, and links to the
[Mathlib documentation](https://leanprover-community.github.io/mathlib4_docs/) for everything else. To
work on the manual only, run `lake build SciLeanManual` and `lake exe generate-manual`.

## Write

- **Manual:** chapters are in `SciLeanManual/`; every code example and its output is checked by the build.
- **Blog:** add one file to `SciLeanBlog/Posts/` with a `#doc (Post)` document and `authors`
  and `date` metadata, then run `scripts/build_site.sh`. A post's URL comes from its date and title
  and its comments are keyed by that URL, so do not change either after publishing.
