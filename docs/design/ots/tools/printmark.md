## PrintMark Integration Design

### Purpose

PrintMark (`DemaConsulting.PrintMark.Tool`) compiles the Markdown source of each documentation collection
directly into a tagged PDF/UA and PDF/A-3u PDF document as part of the documentation build pipeline. It is used to
compile the build notes, code quality, code review plan and report, design, verification, user guide, requirements,
and trace matrix collections. It needs no intermediate HTML stage, no HTML template, and no filter, and it draws the
SVG pictures of the documents itself, so each documentation collection is delivered as a final PDF artifact by one
tool.

### Features Used

- **Project-file driven compilation** (`--project docs/{collection}/printmark.yaml`) — reads each collection's
  project file: the ordered Markdown files, the cover, contents, and content parts, the metadata, and the output
  settings. Because the heading-depth rule keeps every file's top heading aligned to its folder depth, the listed
  files combine into one coherent outline.
- **Shared house theme** (`docs/theme/dema.theme.yaml`) — the DEMA Consulting theme that styles every document.
- **Numbered headings and a generated table of contents.**
- **Metadata overrides** (`--meta version={version}`, `--meta date={date}`) — stamps the build version and date into
  each document.
- **PDF/A-3u output with a tagged PDF/UA structure** — produces archival, accessible documents suitable for
  compliance retention.
- **Native picture drawing** — draws the SVG pictures of the documents, including the views that SysML2Tools
  renders for the design document.
- **Strict mode** (`--strict`) — fails the build on errors and on the warnings that strict mode turns into errors,
  such as a broken link, a missing or unreadable picture, or a project or theme warning; some layout and content
  warnings (for example PM0004, PM0007, and PM0011) remain non-fatal warnings under `--strict` and still exit 0.

### Integration Pattern

PrintMark is installed as a .NET local tool via `.config/dotnet-tools.json` and invoked as `dotnet printmark` from
the build-docs job of `.github/workflows/build.yaml`, once per document collection:

```pwsh
dotnet printmark --project docs/{collection}/printmark.yaml `
  --meta version={version} --meta date={date} --strict --output "docs/generated/Rendering {Document}.pdf"
```

Its inputs are the collection's `printmark.yaml` project file, the checked-in and generated Markdown files it lists,
and the shared theme; paths in a project file are relative to the folder of the project file. Its output is the PDF
written into `docs/generated/` (for example `docs/generated/Rendering Build Notes.pdf`). The build does not run the
self-validation of PrintMark as evidence; its correct operation is verified by FileAssert assertions on each
generated PDF instead. The requirements and trace matrix documents are compiled twice: after a first, non-enforcing
ReqStream run, so that their FileAssert result exists as evidence, and again after the enforcing run that consumes
it. Each invocation is a single process call with no persistent state. PrintMark is not referenced by the delivered
Rendering packages.
