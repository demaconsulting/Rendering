# Introduction

This document provides the verification design for the Rendering libraries, a set of
general-purpose .NET packages for laying out and rendering node-and-edge diagrams.

## Purpose

The purpose of this document is to serve as the verification design entry point and to document
how requirements will be tested across all software items in the five Rendering systems. It
enables formal review by mapping every requirement to named test scenarios, supports compliance
auditing by providing traceability from requirements through verification design to tests, and
lets test completeness be assessed without reading implementation code.

This document is intended for:

- Software developers implementing and maintaining tests
- Code reviewers validating test completeness against requirements
- Compliance auditors tracing requirements through verification design to tests
- Quality assurance teams validating test coverage and scenario adequacy

## Scope

This document covers the verification design for the five Rendering systems and their
constituent software items:

- **Rendering (System)** — layout model: `LayoutTree` IR, property system, `LayoutGraph`
- **Rendering.Abstractions (System)** — SPI contracts, registries, theme, notation metrics
- **Rendering.Layout (System)** — layered pipeline engines and `LayeredLayoutAlgorithm`
- **Rendering.Svg (System)** — SVG renderer
- **Rendering.CanvasNet (System)** — CanvasNet raster renderers (PNG, JPEG)

The following OTS items are also covered:

- **BuildMark** — build-notes documentation tool
- **FileAssert** — document assertion tool
- **Pandoc** — Markdown-to-HTML conversion tool
- **ReqStream** — requirements traceability tool
- **ReviewMark** — file review enforcement tool
- **SarifMark** — SARIF report conversion tool
- **SbomMark** — package SBOM generation and checking tool
- **CanvasNet** — pure managed raster graphics library (surface drawing and PNG/JPEG encoding)
- **SonarMark** — SonarCloud quality report tool
- **SysML2Tools** — SysML2 architecture-model linting and view-rendering tool
- **VersionMark** — tool-version documentation tool
- **WeasyPrint** — HTML-to-PDF conversion tool
- **xUnit** — unit-testing framework

This verification documentation covers the same in-house software items as the design
documentation. The following topics are explicitly excluded:

- Build pipeline and CI/CD process testing
- Infrastructure and hosting environment testing
- Test projects and test infrastructure
- The opt-in benchmark under `benchmarks/` (measurement tooling, run by `benchmark.ps1`, not delivered software and
  not part of the solution); performance and memory properties are design properties, verified by it and by analysis,
  never by a requirement-linked test

## Verification Approach

Each software item is verified by xUnit tests executed by `dotnet test` (invoked by
`build.ps1` and CI) across the supported target frameworks (.NET 8, 9, 10, and 11). Because the
libraries are pure and deterministic, no mocking is required: tests supply controlled inputs
(graphs, layout trees, options) and assert on returned values, produced geometry, or rendered
output. The layered pipeline additionally carries byte-for-byte equivalence and legacy-oracle
tests that pin its numeric output. Requirement coverage is proven by an auto-generated trace
matrix linking each requirement to the passing tests named in its verification scenarios.

## Companion Artifact Structure

In-house items have artifacts in these parallel locations:

- Requirements: `docs/reqstream/{system-name}.yaml` (system-level) and
  `docs/reqstream/{system-name}/{unit-name}.yaml` (unit-level, kebab-case; nested one level
  further under a subsystem folder when the unit belongs to one, e.g.
  `docs/reqstream/{system-name}/{subsystem-name}/{unit-name}.yaml`)
- Design docs: `docs/design/{system-name}.md` (system-level) and
  `docs/design/{system-name}/{unit-name}.md` (unit-level, kebab-case; nested under a subsystem
  folder the same way as requirements)
- Verification design: `docs/verification/{system-name}.md` (system-level) and
  `docs/verification/{system-name}/{unit-name}.md` (unit-level, kebab-case; nested under a
  subsystem folder the same way as requirements)
- Source code: `src/{System}/.../{Item}.cs` (PascalCase for C#)
- Tests: `test/{System}.Tests/.../{Item}Tests.cs` (PascalCase for C#)

OTS items have parallel artifacts in:

- Requirements: `docs/reqstream/ots/{ots-name}.yaml` (runtime OTS) or
  `docs/reqstream/ots/tools/{tool-name}.yaml` (OTS tools), kebab-case
- Verification: `docs/verification/ots/{ots-name}.md` or `docs/verification/ots/tools/{tool-name}.md`

Review-sets: defined in `.reviewmark.yaml`

## References

- [REF-1] Rendering User Guide (<https://github.com/demaconsulting/Rendering/blob/main/docs/user_guide/introduction.md>)
- [REF-2] Rendering Repository (<https://github.com/demaconsulting/Rendering>)
