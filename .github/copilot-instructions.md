# Quick instructions for AI coding agents working on {REPO}

This is a ggseg 2.0 atlas package providing brain atlas data for the ggseg
ecosystem. It is a data-only package with no custom functions.

## Architecture

- `R/sysdata.rda` -- Unified `ggseg_atlas` objects (2D + 3D in one object)
- `R/data.R` -- Roxygen2 documentation for each atlas
- `R/{REPO}-package.R` -- Package-level docs, imports ggseg.formats
- `data-raw/` -- Scripts that generated/converted the atlas data

## Key dependency

This package **depends** on `ggseg.formats` which provides the `ggseg_atlas`
class. The atlas objects work with both `ggseg::geom_brain()` (2D) and
`ggseg3d::ggseg3d()` (3D).

## Developer workflows

- Update docs: `devtools::document()`
- Run tests: `devtools::test()` (testthat edition 3, describe/it style)
- Full check: `devtools::check()`
- Build pkgdown site: `pkgdown::build_site()`

## Continuous integration

CI is not stored in this template. Add it with:

```r
ggseg.extra::use_atlas_github_actions()
```

That writes caller stubs into `.github/workflows/` for the reusable workflows
in [ggsegverse/.github](https://github.com/ggsegverse/.github), so the package
tracks the shared CI instead of carrying its own copy.
`ggseg.extra::setup_atlas_repo()` runs it for you; call it directly if you
created the package through GitHub's "Use this template", or want to add a
workflow you skipped earlier.

## Conventions

- No code comments except for necessary workarounds
- Roxygen2 with markdown enabled
- Tests use describe/it BDD style with vdiffr for visual regression
- NEWS.md only tracks user-facing changes (not CI/pkgdown changes)
- URLs point to `ggsegverse` GitHub org
- `core$hemi` is a **closed vocabulary**: `"left"`, `"right"`, `"midline"`, or
  `NA` where a side does not apply. `ggseg_atlas()` aborts on anything else.
  Store canonical values in the atlas — do not rely on ggseg.formats'
  legacy alias table (`"mid"`, `"middle"`, `"vermis"`, `"lh"`, `"rh"`) to
  rescue a non-canonical spelling. That table exists for atlases published
  before the vocabulary closed, not for new ones. A finer distinction than
  side belongs in a column of its own.
