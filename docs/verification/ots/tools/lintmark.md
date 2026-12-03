## LintMark Verification

This document provides the verification evidence for the LintMark OTS software item. Requirements
for this OTS item are defined in the LintMark OTS Software Requirements document.

### Verification Approach

LintMark is verified by its self-validation. The CI quality-checks job runs
`dotnet lintmark --validate --results artifacts/lintmark-self-validation.trx`,
which exercises the built-in test suite and records the results for ReqStream.
The same job then runs `lint.ps1 -All`, which lints every Markdown file of the repository and fails the build
on any finding.

### Test Scenarios

**Clean file** (`LintMark_CleanFileNoFindings`): LintMark reports no finding for a clean file.

**Violations** (`LintMark_ViolationsReported`): LintMark reports the rule violations of a file.

**Configuration** (`LintMark_ConfigurationHonored`): LintMark applies the settings of its configuration file.

**Fix** (`LintMark_FixRewritesToCanonicalForm`): LintMark rewrites fixable problems to the canonical form.

### Requirements Coverage

- **`Rendering-OTS-LintMark-Lint`**: LintMark_CleanFileNoFindings, LintMark_ViolationsReported,
  LintMark_ConfigurationHonored
- **`Rendering-OTS-LintMark-Fix`**: LintMark_FixRewritesToCanonicalForm
