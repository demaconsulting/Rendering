## ApiMark Integration Design

### Purpose

ApiMark (`DemaConsulting.ApiMark.MSBuild`) generates Markdown API documentation from each Rendering library
assembly and its XML documentation file, and packs it into the NuGet package, so every public type and member
is discoverable by package consumers, including automated agents.

### Features Used

- **Assembly-based API documentation** — reads the compiled library assembly and its XML documentation file.
- **Hierarchical Markdown output** — an `api.md` index plus namespace, type, and member pages.
- **Package inclusion** (`ApiMarkPackDocs=true`) — packs the generated files under `api/` in the package.

### Integration Pattern

ApiMark is a private (`PrivateAssets="All"`) MSBuild package reference of each of the five library projects,
so it runs during `dotnet build` and `dotnet pack` and does not flow to consumers. After the CI build job packs
the libraries into `packages/`, it runs `dotnet fileassert api-docs`, which asserts that all five packages
contain `api/api.md` and further documentation pages, and stores the results as OTS evidence.
