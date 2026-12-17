# SciLeanDocs: map for agents

The reference documentation of <https://scilean.github.io/reference/>. Public repository, so commit
no local paths, tokens, logs or internal notes. The manual, the blog and the website live in their own
repositories.

- `lakefile.toml` requires the documented projects and doc-gen4, all at one toolchain tag.
- `ListModules.lean` lists the modules and constants of the import closure.
- `scripts/build_reference.sh` runs doc-gen4 on our modules only and writes `.lake/build/doc`. Never
  run `lake build <Project>:docs`, which documents all of Mathlib (hours, and over the 1 GB site limit).
- `scripts/reference_links.py` points the links to other modules at the official docs.
- `scripts/ai_warning.py` puts the warning "Written largely by AI, with little human review." on every page.

## Add a project

1. `lakefile.toml` gets a `[[require]]` at the toolchain tag.
2. Run `lake update <Project>`, then add the project to `projects` in `scripts/build_reference.sh`.

## Toolchain bump

Set `lean-toolchain`, move the `doc-gen4` and project tags in `lakefile.toml`, and run `lake update`.

## Lake

Running `lake update` with a `url.insteadOf` rewrite of a package's URL makes Lake see a changed
remote. It then re-clones that package and deletes its build. Update only the package you need, and
expect to rebuild it.
