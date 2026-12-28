# ggseg-atlas-template

Template repository for a brain-atlas package in the
[ggsegverse](https://github.com/ggsegverse). A package made from it ships
one or more `ggseg_atlas` objects, built by a `data-raw` script with
[ggseg.extra](https://github.com/ggsegverse/ggseg.extra), and renders with
[ggseg](https://github.com/ggsegverse/ggseg) and
[ggseg3d](https://github.com/ggsegverse/ggseg3d).

This file describes the template. It is not part of the package: the
package's README is rendered from `README.qmd`, which overwrites this file
(see below).

## Starting a package

Either of these gives the same scaffold:

- In R, `ggseg.extra::setup_atlas_repo("ggsegName")` creates the directory,
  fills in the placeholders, and installs the CI callers.
- On GitHub, **Use this template**, clone it, then replace the `PKGNAME` and
  `ATLASNAME` placeholders (`ggseg.extra::setup_atlas_repo()` on the clone
  does this too).

## What to do next

1. Put the source files (annotations, volume and lookup table, or GIFTI)
   under `data-raw/` and follow the recipes in `data-raw/create-atlas.R`.
   Every recipe ends in the two-budget `atlas_polish()` step; keep it.
2. Run the script until `plot()` of the atlas looks right, then let it write
   `R/sysdata.rda`.
3. Fill in `R/data.R` (the accessor's documentation) and the citation and
   usage sections of `README.qmd`.
4. Render the README: `quarto render README.qmd`. This produces `README.md`
   in place of this file. On GitHub the `render-readme` workflow does the
   same whenever `README.qmd` changes on the default branch.
5. Run `devtools::test()` and `devtools::check()`; the test file checks the
   atlas is valid and renders in 2D and 3D.

## Continuous integration

The package carries thin callers of the shared workflows in
[ggsegverse/.github](https://github.com/ggsegverse/.github):

| workflow | runs |
|---|---|
| `R-CMD-check` | R CMD check on Linux, macOS and Windows, plus a depends-only check |
| `code-quality` | formatting, lint and tarball size |
| `pkgdown` | the documentation site |
| `render-readme` | `README.qmd` to `README.md` |
| `update-codemeta` | `codemeta.json` |
| `export-python-atlas` | the atlases as parquet for [ggsegpy](https://github.com/ggsegverse/ggsegpy), attached to each release |

The callers are also what `ggseg.extra::use_atlas_github_actions()` writes,
so an existing package can adopt or refresh them with that function. They
skip this template repo itself, where the placeholders would make every job
fail.

## How the template is kept honest

`template-check.yaml` runs only here. It renders the scaffold into a package
and checks it, verifies the commented recipes in `create-atlas.R` against the
live ggseg.extra API, and compares every scaffold file and CI caller against
the copies bundled in ggseg.extra (`inst/templates/`). Change those files in
ggseg.extra first; the template follows once that merges.
