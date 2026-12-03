## ApiMark Verification

This document provides the verification evidence for the ApiMark OTS software item. Requirements
for this OTS item are defined in the ApiMark OTS Software Requirements document.

### Verification Approach

ApiMark is verified through artifact content validation. After the CI build job packs the five libraries
into `packages/`, it runs `dotnet fileassert --results artifacts/fileassert-api-docs-{os}.trx api-docs`, which
asserts that every `DemaConsulting.Rendering*.nupkg` package contains exactly one `api/api.md` index and
at least three documentation pages under `api/`. Passing this assertion proves ApiMark ran during the build
and its output was packed. No network access or external services are required.

### Test Scenarios

**Packages contain API documentation** (`ApiMark_NuGetPackagesContainDocs`): each of the five NuGet packages
contains the API documentation that ApiMark generated for its library.

### Requirements Coverage

- **`Rendering-OTS-ApiMark`**: ApiMark_NuGetPackagesContainDocs
