import Lake
open Lake DSL

package SciLeanDocs where
  version := v!"0.1.0"
  -- Required by every NumLean downstream (`NumLean/Interfaces/README.md` in NumLean).
  moreLeancArgs := #["-mfma", "-ffp-contract=off"]

-- `reference-manual` has no `v4.34.1` tag; `v4.34.0` is its release for the 4.34 series.
require «verso-manual» from git
  "https://github.com/leanprover/reference-manual.git" @ "v4.34.0"

require NumLean from git
  "git@github.com:scilean/NumLean.git" @ "v4.34.1"

@[default_target]
lean_lib SciLeanManual where

@[default_target]
lean_exe «generate-manual» where
  root := `GenerateManual

@[default_target]
lean_lib SciLeanBlog where
  roots := #[`SciLeanBlog.Front, `SciLeanBlog.Posts]

@[default_target]
lean_exe «generate-blog» where
  root := `GenerateBlog
