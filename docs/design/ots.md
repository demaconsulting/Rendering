# OTS Integration Design

This document describes the overall strategy for integrating the Off-The-Shelf (OTS) software items
that the Rendering repository depends on.

## OTS Categories

OTS items fall into two categories:

- **Runtime OTS items** are linked into a delivered package and ship with it. CanvasNet is the only
  one: a pure managed raster graphics library linked into the `DemaConsulting.Rendering.CanvasNet`
  package. It is a part of the CanvasNet renderer system in the SysML2 model (package
  `OtsDependencies`), and its integration design is in `docs/design/ots/canvasnet.md`. The other
  package references (analyzers, SourceLink, SbomMark, Polyfill, and ApiMark) are private
  build-time assets that do not flow to consumers.
- **OTS tools** build, test, document, and check the libraries but never ship. They are the parts of
  the `Toolchain` in `docs/sysml2/model/tools.sysml` (package `OtsTools`), and their integration
  designs are in `docs/design/ots/tools/`:

![OTS Tools](ToolchainView.svg)

```text
OTS Software Items
├── Runtime
│   └── CanvasNet      — pure managed raster graphics library (surface drawing and PNG/JPEG encoding)
└── Tools
    ├── ApiMark        — API documentation packed into each NuGet package
    ├── BuildMark      — build-notes documentation from GitHub Actions metadata
    ├── CanvasNet Tool — diagram rendering for the documents (Pandoc filter) and the hero image
    ├── FileAssert     — generated-file assertion tool
    ├── LintMark       — Markdown linting and auto-fix
    ├── Pandoc         — Markdown-to-HTML conversion
    ├── ReqStream      — requirements traceability and enforcement
    ├── ReviewMark     — file-review plan, report, and enforcement
    ├── SarifMark      — CodeQL SARIF-to-Markdown conversion
    ├── SbomMark       — package SBOM generation, verification, and conformance checking
    ├── SonarMark      — SonarCloud quality-report generation
    ├── SonarScanner   — static analysis and coverage submission to SonarCloud
    ├── SysML2Tools    — SysML2 architecture-model linting and view rendering
    ├── TextLint       — spell checking
    ├── VersionMark    — tool-version capture and publishing
    ├── WeasyPrint     — HTML-to-PDF (PDF/A) conversion
    ├── xUnit          — unit-testing framework
    └── YamlLint       — YAML linting and auto-fix
```

Each item has its own integration design describing its Purpose, Features Used, and Integration
Pattern. This document covers the shared integration strategy.

## Integration Strategy

The OTS items fall into four consumption models:

- **.NET local tools** — BuildMark, the CanvasNet tool, FileAssert, LintMark, Pandoc, ReqStream,
  ReviewMark, SarifMark, SbomMark, SonarMark, SonarScanner for .NET, SysML2Tools, TextLint, VersionMark,
  WeasyPrint, and YamlLint are installed as local .NET tools through the `.config/dotnet-tools.json`
  manifest and restored with `dotnet tool restore`. They are invoked as `dotnet {tool}` commands from
  the CI workflows (`.github/workflows/build.yaml` and `release.yaml`), from `lint.ps1` (the lint
  subset), and from `fix.ps1` (the auto-fixers, run locally only). The Pandoc and WeasyPrint tools are
  DemaConsulting distributions (`DemaConsulting.PandocTool`, `DemaConsulting.WeasyPrintTool`) that
  package the underlying converters as .NET tools.
- **Build-time MSBuild package** — ApiMark (`DemaConsulting.ApiMark.MSBuild`) and SbomMark
  (`DemaConsulting.SbomMark.MSBuild`, which is also a .NET local tool) are private package
  references of each library project that generate and pack the API documentation and the SBOMs during the build.
- **Test framework** — xUnit is referenced as a NuGet test-framework dependency by the test projects
  and is exercised by `dotnet test`; it discovers and runs the repository's own test methods and
  records TRX results.
- **Runtime library** — CanvasNet is referenced as a NuGet package dependency by
  `DemaConsulting.Rendering.CanvasNet.csproj` and is linked into the delivered package; it provides
  the managed raster surface, drawing primitives, and image encoders that the CanvasNet raster
  renderer tier uses at run time, with no platform-specific native asset packages.

Configuration is file-driven: the tools read repository configuration such as `requirements.yaml`,
`.reviewmark.yaml`, `.versionmark.yaml`, `.yamllint.yaml`, `.lintmark.yaml`, `.textlint.yaml`, and the
per-collection Pandoc `definition.yaml` manifests, and they write their output into `generated/`
folders and `artifacts/` TRX files. Compliance tools that support an `--enforce` mode (ReqStream,
ReviewMark, SarifMark) can fail the build when a compliance condition is not met. CI only lints and
fails on findings; it never repairs files.

## Verification Strategy

Each OTS tool is verified by evidence produced in CI. Most expose a `--validate` mode that runs a
built-in self-validation suite and writes a TRX result (for example,
`dotnet reqstream --validate --results artifacts/reqstream-self-validation.trx`); ReqStream then
traces those TRX results against the OTS requirements in `requirements.yaml`. Tools without a
self-validation suite are verified through FileAssert checks of their output: the generated HTML and
PDF documents (Pandoc, WeasyPrint), the API documentation and the embedded SBOMs in the NuGet packages (ApiMark,
SbomMark), and the
analysis task recorded by SonarScanner. xUnit is verified by the repository's own passing tests. The
runtime CanvasNet library is verified by the repository's renderer tests that exercise it directly.
The per-item verification evidence is documented under `docs/verification/ots/`.
