## SbomMark

### Purpose

SbomMark (`DemaConsulting.SbomMark.MSBuild` and `DemaConsulting.SbomMark.Tool`) is chosen to give each
library package its software bill of materials (SBOM): a CycloneDX 1.6 and an SPDX 2.3 document that
describe the package, the components it contains, and the files it ships. Consumers of the packages
can use them to inventory their dependencies and match them against vulnerability data. Shipped
third-party packages carry reviewed concluded licenses (`SbomMarkConclude`) in the SBOMs.

### Features Used

- Generation of the SBOMs during `dotnet pack`, embedded in each package at
  `_manifest/cyclonedx_1.6/manifest.cdx.json` and `_manifest/spdx_2.3/manifest.spdx.json`
- Decoration files for content that the restore graph cannot show (the source-only Polyfill package and the
  embedded Noto Sans fonts)
- Package verification (`sbommark verify`), which compares every file of a package with the files
  that the SBOM lists
- Conformance checking (`sbommark check --profile ntia-2021`), which evaluates the SBOM against the
  NTIA 2021 minimum elements
- The dependency report (`sbommark report`), which renders the SBOM of each package as a section of the build
  notes
- Built-in self-validation suite (`--validate`)

### Integration Pattern

The MSBuild extension is a build-time package reference of each of the five library projects
(`PrivateAssets="all"`), so it never becomes a dependency of a package. The projects set no SBOM identity or
supplier properties: the identity of each SBOM comes from the nuspec of the package, and its supplier defaults
to the package authors. Each project sets `SbomMarkConformance` to `ntia-2021`, so that `dotnet pack` evaluates
the same conformance profile as the CI gate, and `SbomMarkDecorationFile`. The shared `src/sbom-decoration.yaml`
credits Simon Cropp as the supplier and manufacturer of the source-only Polyfill package, whose nuspec names only
the package as its author, and records the upstream source repository and a description of the package. The
CanvasNet renderer project adds `sbom-fonts-decoration.yaml`, which describes the Noto Sans fonts that its assembly
embeds as resources (SIL Open Font License 1.1) as a component of the kind `data` that the package contains. The
component has an identity of its own (`pkg:generic/noto-sans-embedded@2.015`), because the embedded SBOM of the
`DemaConsulting.Fonts.NotoSans` package, a dependency of `DemaConsulting.CanvasNet` 0.4.2, already lists the
dependency's copy of Noto Sans 2.015 as `pkg:generic/noto-sans@2.015`.

Each library project references its sibling projects, which are published as packages of their own, so a
sibling is a NuGet dependency in the SBOM and not bundled content: the projects need neither bundled assets nor
a list of published projects. The libraries are multi-targeted, so each package ships one assembly per target
framework, and every shipped file is recorded under the component that brought it.

The `sbommark` command is also consumed as a dotnet tool restored from the tool manifest. The CI
build job runs `dotnet sbommark --validate --results artifacts/sbommark-self-validation-{os}.trx`
before the build. After `dotnet pack` it loops over the packages in `packages/*.nupkg` and, for each one, runs
`dotnet sbommark verify <package>` and `dotnet sbommark check <package> --profile ntia-2021`, which fail
the build on any finding. A further informational step runs
`dotnet sbommark check <package> --profile bsi-tr-03183-2` for each package and never fails the job.
The build job also runs
`dotnet fileassert --results artifacts/fileassert-sbommark-{os}.trx sbommark`, which asserts that every
package contains both SBOMs and stores the results as OTS evidence. The documents job runs
`dotnet sbommark report` on each of the five packages of the Windows build and includes the five reports in the
build notes. Each invocation is a single process call with no persistent state.
