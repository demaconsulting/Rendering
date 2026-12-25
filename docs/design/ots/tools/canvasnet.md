## CanvasNet Tool Integration Design

### Purpose

The CanvasNet tool (`DemaConsulting.CanvasNet.Tool`) draws the pictures of the repository at authoring time: it
renders the SVG source of the README hero image (`docs/images/hero.svg`) to the PNG image that the README shows,
and compares a fresh drawing with the committed PNG. The documents of the repository are compiled by PrintMark,
which draws their pictures itself, so the CanvasNet command-line tool is not a part of the document pipeline. It is
distinct from the CanvasNet runtime library that the `DemaConsulting.Rendering.CanvasNet` package links (see
*CanvasNet Integration Design*), and it never ships.

### Features Used

- **Rendering** (`canvasnet render`) — `docs/images/render-hero.ps1` renders `docs/images/hero.svg` to PNG.
- **Image comparison** (`canvasnet compare`) — `docs/images/render-hero.ps1` compares the committed PNG with a
  fresh drawing against thresholds.
- **Self-validation** (`--validate --results`) — runs the built-in test suite and writes a TRX result.

### Integration Pattern

The CanvasNet tool is installed as a .NET local tool via `.config/dotnet-tools.json`. `docs/images/render-hero.ps1` runs
`dotnet canvasnet render` to draw the hero image and `dotnet canvasnet compare` to check that the committed image is
current. The build-docs job runs `dotnet canvasnet --validate --results artifacts/canvasnet-self-validation.trx` before
the first document is compiled and stores the results as OTS evidence. It then runs
`pwsh docs/images/render-hero.ps1 -Check`, which draws the image again and fails the build when the committed `hero.png`
differs.
