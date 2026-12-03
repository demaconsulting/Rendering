## LintMark Integration Design

### Purpose

LintMark (`DemaConsulting.LintMark`) lints and auto-fixes the Markdown files of the repository, so the
documentation compiled into the release documents keeps a consistent structure and formatting.

### Features Used

- **Lint** — checks Markdown files against the rules in `.lintmark.yaml`.
- **Auto-fix** — rewrites fixable problems to the canonical form in place.
- **Self-validation** (`--validate --results`) — runs the built-in test suite and writes a TRX result.

### Integration Pattern

LintMark is installed as a .NET local tool via `.config/dotnet-tools.json`. `lint.ps1` runs it and fails the
lint gate on any finding. `fix.ps1`, run locally by developers and agents, runs it in fix mode on the changed
Markdown files or on the whole repository; CI never repairs files. The CI quality-checks job runs the
self-validation and stores `artifacts/lintmark-self-validation.trx` as OTS evidence.
