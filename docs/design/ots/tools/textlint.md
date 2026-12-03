## TextLint Integration Design

### Purpose

TextLint (`DemaConsulting.TextLint.Tool`) spell-checks the documentation, configuration, and source files of
the repository, so spelling errors do not reach the release documents.

### Features Used

- **Spell checking** — checks the files selected by the `files` globs of `.textlint.yaml`.
- **Technical-term dictionary** — accepts the project terms listed in `.textlint.yaml`.
- **Self-validation** (`--validate --results`) — runs the built-in test suite and writes a TRX result.

### Integration Pattern

TextLint is installed as a .NET local tool via `.config/dotnet-tools.json`. `lint.ps1` runs it with the
settings of `.textlint.yaml` and fails the lint gate on any reported issue. The CI quality-checks job runs the
self-validation and stores `artifacts/textlint-self-validation.trx` as OTS evidence.
