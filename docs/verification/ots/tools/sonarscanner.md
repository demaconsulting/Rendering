## SonarScanner Verification

This document provides the verification evidence for the SonarScanner OTS software item. Requirements
for this OTS item are defined in the SonarScanner OTS Software Requirements document.

### Verification Approach

SonarScanner has no self-validation, so it is verified by the evidence of its CI run. After the
`dotnet dotnet-sonarscanner end` step, the CI build job runs
`dotnet fileassert --results artifacts/fileassert-sonarscanner-{os}.trx sonarscanner`, which asserts that the
scanner wrote its `report-task.txt` file with the identifier of the analysis task it submitted to SonarCloud.
SonarMark then reports the quality gate of that analysis in the Code Quality document. The build job runs on
Windows, Ubuntu, and macOS with network access to SonarCloud and a valid `SONAR_TOKEN`.

### Test Scenarios

**Analysis submitted** (`SonarScanner_AnalysisSubmitted`): SonarScanner uploads the analysis of the build and
records the submitted task in `.sonarqube/**/report-task.txt` (`ceTaskId=`).

### Requirements Coverage

- **`Rendering-OTS-SonarScanner-Analysis`**: SonarScanner_AnalysisSubmitted
