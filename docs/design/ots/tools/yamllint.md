## YamlLint Integration Design

### Purpose

YamlLint (`DemaConsulting.YamlLint.Tool`) lints and auto-fixes the YAML files of the repository (workflows,
requirements, review, and tool configuration). It reads `.yamllint.yaml` and runs on .NET, so the toolchain
needs no Python environment.

### Features Used

- **Lint** (`dotnet yamllint .`) — checks YAML files against the rules in `.yamllint.yaml`.
- **Auto-fix** (`--fix`) — repairs fixable problems in place with LF line endings.
- **Self-validation** (`--validate --results`) — runs the built-in test suite and writes a TRX result.

### Integration Pattern

YamlLint is installed as a .NET local tool via `.config/dotnet-tools.json`. `lint.ps1` runs `dotnet yamllint .`
and fails the lint gate on any reported problem. `fix.ps1`, run locally by developers and agents, runs
`dotnet yamllint --fix` on the changed YAML files or on the whole repository; CI never repairs files. The
`ignore` globs of `.yamllint.yaml` exclude vendored and generated YAML in both cases. The CI quality-checks job
runs the self-validation and stores `artifacts/yamllint-self-validation.trx` as OTS evidence.
