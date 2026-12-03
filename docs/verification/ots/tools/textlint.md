## TextLint Verification

This document provides the verification evidence for the TextLint OTS software item. Requirements
for this OTS item are defined in the TextLint OTS Software Requirements document.

### Verification Approach

TextLint is verified by its self-validation. The CI quality-checks job runs
`dotnet textlint --validate --results artifacts/textlint-self-validation.trx`,
which exercises the built-in test suite and records the results for ReqStream.
The same job then runs `lint.ps1 -All`, which spell-checks the repository and fails the build on any reported
issue.

### Test Scenarios

**Clean file** (`TextLintTool_CheckCleanFile`): TextLint reports no issue for a correctly spelled file.

**Misspelling** (`TextLintTool_CheckMisspelling`): TextLint reports a misspelled word.

**Settings file** (`TextLintTool_CheckSettingsFile`): TextLint reads its settings file.

**Technical terms** (`TextLintTool_CheckTechnicalTerms`): TextLint accepts the words of the configured
technical-term dictionary.

### Requirements Coverage

- **`Rendering-OTS-TextLint-SpellCheck`**: TextLintTool_CheckCleanFile, TextLintTool_CheckMisspelling,
  TextLintTool_CheckSettingsFile, TextLintTool_CheckTechnicalTerms
