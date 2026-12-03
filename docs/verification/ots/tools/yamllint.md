## YamlLint Verification

This document provides the verification evidence for the YamlLint OTS software item. Requirements
for this OTS item are defined in the YamlLint OTS Software Requirements document.

### Verification Approach

YamlLint is verified by its self-validation. The CI quality-checks job runs
`dotnet yamllint --validate --results artifacts/yamllint-self-validation.trx`,
which exercises the built-in test suite and records the results for ReqStream.
The same job then runs `lint.ps1 -All`, which lints every YAML file of the repository and fails the build on
any reported problem.

### Test Scenarios

**Problems detected** (`YamlLintTool_LintDetectsProblems`): YamlLint reports the problems of a file with rule
violations and exits 1.

**Clean file accepted** (`YamlLintTool_LintAcceptsCleanFile`): YamlLint reports nothing for a clean file and
exits 0.

**Configuration honored** (`YamlLintTool_LintHonorsConfiguration`): YamlLint applies the rule levels of its
configuration file.

**Problems fixed** (`YamlLintTool_FixRepairsProblems`): YamlLint repairs fixable problems with `--fix` so the
file then lints clean.

### Requirements Coverage

- **`Rendering-OTS-YamlLint-Lint`**: YamlLintTool_LintDetectsProblems, YamlLintTool_LintAcceptsCleanFile,
  YamlLintTool_LintHonorsConfiguration
- **`Rendering-OTS-YamlLint-Fix`**: YamlLintTool_FixRepairsProblems
