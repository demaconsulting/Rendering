# OTS Verification Evidence

This document describes the overall verification strategy for the Off-The-Shelf (OTS) software
items that the Rendering repository depends on (see "OTS Integration Design" in
`docs/design/ots.md` for the corresponding design). The runtime OTS item's verification evidence is
documented under `docs/verification/ots/{ots-name}.md`, and each OTS tool's under
`docs/verification/ots/tools/{tool-name}.md`.

## Verification Strategy

Because these OTS items are third-party software rather than code this repository authors, they are
verified through evidence produced in CI rather than through bespoke test suites:

- **Self-validation** — most OTS tools (BuildMark, the CanvasNet tool, FileAssert, LintMark,
  ReqStream, ReviewMark, SarifMark, SbomMark, SonarMark, SysML2Tools, TextLint, VersionMark, and YamlLint)
  expose a `--validate` mode that runs a built-in self-validation suite and writes a TRX result (for
  example, `dotnet reqstream --validate --results artifacts/reqstream-self-validation.trx`).
  ReqStream then traces those TRX results against the OTS requirements in `requirements.yaml`.
- **Generated-output assertion** — tools without a self-validation suite are verified through
  FileAssert checks of their output: the generated HTML and PDF documents (Pandoc, WeasyPrint), the
  `api/` documentation in every NuGet package (ApiMark), the embedded CycloneDX and SPDX SBOMs of every package
  (SbomMark, which `sbommark verify` and `sbommark check` also cover on every package CI builds), and the
  `report-task.txt` file that records
  the analysis submitted to SonarCloud (SonarScanner).
- **Repository test evidence** — xUnit and the runtime CanvasNet library are verified by the
  repository's own passing tests: xUnit as the framework that discovers, executes, and records them,
  and CanvasNet as the raster library those renderer tests exercise directly (surface drawing, text
  rendering, and image encoding).

Each OTS item's per-item verification document names the concrete evidence (self-validation TRX,
generated artifacts, or repository test methods) and the requirements it satisfies.
