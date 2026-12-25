# Project Overview

- **project-name**: Rendering
- **organization**: DEMA Consulting
- **project-tagline**: General-purpose diagram layout and rendering for .NET
- **description**: General-purpose diagram layout and rendering for .NET. Describe a diagram as a
  graph, lay it out with a pluggable algorithm, and render it to SVG, PNG, or JPEG. The design
  is inspired by the Eclipse Layout Kernel (ELK): layout and rendering are configured through an
  open, extensible property system, and new algorithms, renderers, and options are added additively.
- **languages**: C#
- **technologies**: .NET (netstandard2.0, net8.0, net9.0, net10.0, net11.0; the CanvasNet
  renderer package targets net8.0, net9.0, net10.0, net11.0), CanvasNet
- **packages**: `DemaConsulting.Rendering`, `DemaConsulting.Rendering.Abstractions`, `DemaConsulting.Rendering.Layout`,
  `DemaConsulting.Rendering.Svg`, `DemaConsulting.Rendering.CanvasNet` (libraries; no tool commands)
- **dotnet**: `netstandard2.0;net8.0;net9.0;net10.0;net11.0` (CanvasNet: `net8.0;net9.0;net10.0;net11.0`); any
  .NET Standard 2.0 runtime (tests also run on `net481`), .NET 8 or later for the CanvasNet package
- **tests**: `xUnit` (`xunit.v3` package), `Microsoft.Testing.Platform`, one test project per package with
  `{Unit}Tests.cs` (`Engine/` for the layout engine), plus the `DemaConsulting.Rendering.Gallery` render tests
- **naming**: `Rendering-{System}-{Item}-{Feature}` (OTS: `Rendering-OTS-{Item}-{Feature}`);
  `{Class}_{Method}_{Scenario}_{Result}`
- **self-hosted-tool**: none

# Project Structure

```text
├── docs/
│   ├── build_notes/
│   ├── code_quality/
│   ├── code_review_plan/
│   ├── code_review_report/
│   ├── design/
│   ├── requirements_doc/
│   ├── requirements_report/
│   ├── reqstream/
│   ├── sysml2/
│   ├── theme/
│   ├── user_guide/
│   └── verification/
├── src/
│   ├── DemaConsulting.Rendering/                (layout model: LayoutTree IR, property system, LayoutGraph)
│   ├── DemaConsulting.Rendering.Abstractions/    (SPI: LayoutAlgorithmBase/IRenderer, registries, Theme, metrics)
│   ├── DemaConsulting.Rendering.Layout/          (layout algorithms: layered pipeline, LayeredLayoutAlgorithm)
│   ├── DemaConsulting.Rendering.Svg/             (SVG renderer, zero external dependencies)
│   └── DemaConsulting.Rendering.CanvasNet/       (CanvasNet raster renderers: PNG, JPEG)
└── test/
    ├── DemaConsulting.Rendering.Tests/
    ├── DemaConsulting.Rendering.Abstractions.Tests/
    ├── DemaConsulting.Rendering.Layout.Tests/
    ├── DemaConsulting.Rendering.Svg.Tests/
    ├── DemaConsulting.Rendering.CanvasNet.Tests/
    └── DemaConsulting.Rendering.Gallery/         (visual gallery/sample output generator)
```

# Language and Spelling (ALL Agents)

Always use **US English** spelling in all output (code, comments, documentation,
commit messages, and reports).

# Reference Template

This repository follows a reference template for structure and file conventions.

- **template-url**: `https://github.com/demaconsulting/Agents/raw/refs/heads/template`
- **Repository map**: `{template-url}/repository-map.md`
- **Template files**: `{template-url}/{file-path}` for files described in the map; `AGENTS.md`, `.github/`, and
  `scripts/` come from the Agents release zip instead

# Codebase Navigation (ALL Agents)

When working with source code, design, or requirements artifacts, query the SysML2
architecture model under `docs/sysml2/` first (see the `sysml2tools-query` skill) to
understand software structure, purpose, and relationships. Fall back to
`docs/design/introduction.md` for the human-facing narrative, folder layout, and
companion artifact locations, and use it as the primary map when the model doesn't
yet cover something.

# Key Configuration Files

- **`.config/dotnet-tools.json`** - Local tool manifest for Continuous Compliance tools
- **`.editorconfig`** - Code formatting rules
- **`.clang-format`** - C/C++ formatting (if applicable)
- **`.textlint.yaml`** - Spell-check configuration and technical term dictionary (TextLint)
- **`.lintmark.yaml`** - Markdown formatting rules (LintMark)
- **`.yamllint.yaml`** - YAML lint rules (`dotnet yamllint`; see `dotnet yamllint help`)
- **`.reviewmark.yaml`** - File review definitions and tracking
- **`nuget.config`** - NuGet package sources (if .NET)
- **`requirements.yaml`** - Root requirements file with includes
- **`docs/sysml2/`** - SysML2 architecture model; authoritative source for software structure
- **`fix.ps1`** - Applies the auto-fixers (dotnet format, LintMark, YAML); a fixer run always exits 0.
  Requires a scope; see `pwsh ./fix.ps1 -Help`.
- **`build.ps1`** - Builds the solution and runs the tests. Requires a scope (`-All` is the full build);
  see `pwsh ./build.ps1 -Help`.
- **`lint.ps1`** - Runs the lint checks (`-All` is the CI merge gate). Requires a scope; see
  `pwsh ./lint.ps1 -Help`.
- **`AGENT-NOTES.md`** - Facts agents discovered in this repository; the orchestrator agent alone manages its entries
  (template-sync may only create the file or restore missing section headings).
- **`scripts/ProjectScripts.psm1`** - PowerShell module with the scoping logic the three scripts share.
  Delivered by the Agents release zip and shared verbatim across repositories: never edit it here
  (see *Project Scripts*).

# Standards Application (ALL Agents Must Follow)

Before any work, read and apply the relevant standards from `.github/standards/` per this matrix:

- **Any code**: `coding-principles.md`
- **C# code**: `coding-principles.md`, `csharp-language.md`
- **Any tests**: `testing-principles.md`
- **C# tests**: `testing-principles.md`, `csharp-testing.md`
- **Requirements**: `requirements-principles.md`, `software-items.md`, `reqstream-usage.md`
- **Design docs**: `software-items.md`, `design-documentation.md`, `technical-documentation.md`
- **Verification docs**: `software-items.md`, `verification-documentation.md`, `technical-documentation.md`
- **Review configuration**: `software-items.md`, `reviewmark-usage.md`
- **Software structure**: `sysml2-modeling.md`
- **Any documentation**: `technical-documentation.md`
- **Diagrams in documentation**: `diagram-documentation.md` (and the `canvasnet` skill for tooling)
- **Reading PDF or Office documents**: the `docdown` skill
- **Producing or restyling PDF documents** (`printmark.yaml`, themes, cover, TOC, PM diagnostics): the `printmark` skill
  (and `technical-documentation.md` for the document structure)
- **Project scripts** (changing `build.ps1`, `lint.ps1`, `fix.ps1`, or `scripts/`): `project-scripts.md`

Load only the standards your task needs.

# Repository-Specific Standards Exceptions

The files in `.github/standards/` are shared verbatim across repositories. This repository
applies these accepted exceptions on top of them:

## Microsoft.Testing.Platform Test Runner (`csharp-testing.md`)

The test projects run xUnit on Microsoft.Testing.Platform (MTP) rather than the VSTest host,
as selected by `global.json` (`"test": { "runner": "Microsoft.Testing.Platform" }`). In place
of the package references listed in `csharp-testing.md`:

- Reference `xunit.v3` (xUnit, with built-in MTP support),
  `Microsoft.Testing.Extensions.CodeCoverage` (coverage collector), and
  `Microsoft.Testing.Extensions.TrxReport` (adds `--report-trx`).
- Set `<UseMicrosoftTestingPlatformRunner>true</UseMicrosoftTestingPlatformRunner>` so each
  test assembly runs as a standalone MTP executable.
- Do not reference `Microsoft.NET.Test.Sdk` or `xunit.runner.visualstudio`; `dotnet test`
  rejects VSTest-based projects under the MTP runner.
- Produce TRX results with `dotnet test --report-trx` (not `--logger trx`).

## SysML2 package structure (legacy layout, migration pending)

The model under `docs/sysml2/` declares one uniquely named package per file, but the engine subsystem
(`model/rendering-layout/engine/engine.sysml`) predates the subsystem naming rule: it uses package
`RenderingLayout_Engine` and `part def Engine` (qualified name `RenderingLayout_Engine::Engine`) rather than
`RenderingLayout_EngineSubsystem` / `EngineSubsystem`. The `sysml2-modeling.md` Package Structure rules and the
`sysml2tools-query` qualified-name examples apply once the model is migrated in a dedicated PR; until then agents use
the existing package names and must not partially restructure the model.

# Agent Delegation Guidelines

Handle simple tasks directly; delegate to specialized agents only for:

- **Pre-PR lint cleanup** (fix all lint issues before pull request) → Call the lint-fix agent
- **Scoped fixes with no new user-visible behavior** (PR review comments, doc
  corrections, known bug fixes with defined root cause) → Call the developer agent
- **Light quality checking** (basic validation) → Call the quality agent
- **Any change introducing new user-visible behavior** (features, enhancements,
  new commands or options) → Call the implementation agent
- **Formal bug resolution** (complex debugging, unknown root cause) → Call the implementation agent
- **Formal reviews** (compliance verification, detailed analysis) → Call the formal-review agent
- **Structural audit**: (repository layout vs. template) → Call the template-sync agent
- **Implementation planning only** (review a plan before committing to implementation) → Call the planning agent

# Agent Reporting (Specialized Agents Must Follow)

Specialized agents MUST generate a completion report:

1. Save to `.agent-logs/{agent-name}-{subject}-{unique-id}.md`
   where `{subject}` is a kebab-case task summary (max 5 words) and
   `{unique-id}` is a short unique suffix (e.g., 8-char hex or timestamp)
2. Start with `**Result**: (SUCCEEDED|FAILED|INCOMPLETE)` as the first metadata field
3. Include the agent-specific report sections defined in each agent's prompt
4. Return the summary to the caller, naming any surprise that cost effort (tool quirk, false positive, or a gap in
   the agents or standards) so the orchestrator can record it

Result semantics for orchestrator decision-making:

- **SUCCEEDED**: Work completed and all quality gates applicable to that agent's scope met
- **FAILED**: Work could not be completed or quality gates not met
- **INCOMPLETE**: Work cannot proceed without information only the user can
  provide (implementation, planning, and template-sync agents)

# Formatting (After Making Changes)

After making changes, run the auto-fix pass. It **always exits 0**; do not respond to its output.

```pwsh
pwsh ./fix.ps1 -Changed   # during development: only the fixers for the changed file types
pwsh ./fix.ps1 -All       # everything; run before the pull request
```

Full lint compliance is a **pre-PR step**: invoke the lint-fix agent once before the pull request.

## CI Quality Tools

CI runs `lint.ps1 -All` which checks: lintmark, textlint, yamllint, dotnet format,
reqstream, versionmark, reviewmark, and sysml2tools.

# Efficient Validation (ALL Agents)

Full `build.ps1 -All` and `lint.ps1 -All` runs can take many minutes: run them once, not after every edit.

- **While iterating**, use `-Changed` (or `lint.ps1`/`fix.ps1 -Check`, or `build.ps1 -Project` where the repository's
  `build.ps1 -Help` lists it) so only the affected work runs; add `-DryRun` to see the selection without running
  anything
- **Before handing back**, run the full gates your agent requires once (`build.ps1 -All`,
  `lint.ps1 -All`); re-run them only if you change files after they pass
- **Documentation-only changes** need no build
- Scripts and DEMA tools are self-describing: run a script with no arguments (e.g. `pwsh ./build.ps1`) for its
  options, and `dotnet <tool> --help` / `dotnet <tool> help <topic>` before reading tool source; never guess
- Never report a targeted check as the full gate - state which full gates ran in your report

# Scope Discipline (ALL Agents Must Follow)

- Never read, lint, or modify files in a `generated/` folder (build outputs)
- Modify only files the task requires; list them before changing anything and justify any file outside that list
- No speculative refactoring or drive-by fixes: report pre-existing issues in files you are not modifying

# Right-Sized Work (ALL Agents)

Work in steps, one pull request each unless the user combines them. A step is one coherent capability that can be tried,
reviewed and accepted alone (never a layer, file, or chore), built and verified in one agent pass: typically a few
hundred to a few thousand changed lines including tests and docs; at most one subsystem of new design. Merge steps
whose process (planning, gates, review) outlasts their work or that are not usable alone; split only steps too big for
one pass or mixing independent capabilities. A YAML linter is 2-4 steps (parser + rule engine + first rules + CLI;
remaining rules; fix/format mode; config compatibility and docs), not 20; a multi-user GUI operating system is dozens.

# Protected Configuration Files

Modify these only when the task requires it, preserving the design intent documented in their header comments:

- `.reviewmark.yaml`, `.textlint.yaml`, `.editorconfig`
- `.lintmark.yaml`, `.yamllint.yaml`
- `requirements.yaml`

# Project Scripts

`build.ps1`, `lint.ps1`, and `fix.ps1` belong to the project: extend them as it grows. Add project-specific
steps, update tool versions, and add optional parameters that focus a run (for example one library in a
multi-library repository, or headless tests without GUI automation). Two rules keep them trustworthy:

- No arguments must still print the usage and exit 1, and `-All` must still do the script's full job (CI and the
  agents rely on that); slow or environment-dependent test tiers may be opt-in switches of `build.ps1`.
- Never remove or weaken a check to make lint or tests pass.

The shared scoping logic lives in `scripts/ProjectScripts.psm1`, delivered by the Agents release zip (extracted into the
repository root; source of truth: `src/scripts/ProjectScripts.psm1` in the Agents repository) and byte-identical to
that copy: never edit it in a repository. Repository-specific
behavior belongs in the scripts' `[PROJECT-SPECIFIC]` blocks. See `project-scripts.md`.

# Continuous Compliance Overview

This repository follows the [Continuous Compliance](https://github.com/demaconsulting/ContinuousCompliance)
approach. Tools: **ReqStream** (requirements traceability), **ReviewMark** (file review enforcement),
**BuildMark** (tool versions), **VersionMark** (version tracking).
