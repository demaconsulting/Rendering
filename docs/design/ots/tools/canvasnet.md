## CanvasNet Tool Integration Design

### Purpose

The CanvasNet tool (`DemaConsulting.CanvasNet.Tool`) draws diagrams and images for the documentation. It
renders the diagram blocks of the Markdown documents during the Pandoc conversion and draws the README hero
image. It is distinct from the CanvasNet runtime library that the `DemaConsulting.Rendering.CanvasNet`
package links (see *CanvasNet Integration Design*), and it never ships.

### Features Used

- **Pandoc filter** — `docs/filters/canvasnet.lua` starts `canvasnet pandoc-filter` once per document to
  render diagram blocks into the HTML.
- **Rendering** — `docs/images/render-hero.ps1` renders `docs/images/hero.svg` to PNG.
- **Image comparison** — `docs/images/render-hero.ps1` compares the committed PNG with a fresh drawing.
- **Self-validation** (`--validate --results`) — runs the built-in test suite and writes a TRX result.

### Integration Pattern

The CanvasNet tool is installed as a .NET local tool via `.config/dotnet-tools.json`. Every document
definition lists `docs/filters/canvasnet.lua` as a Pandoc filter, so each Pandoc step of the build-docs job
uses it. The build-docs job runs the self-validation before the first document is compiled and stores
`artifacts/canvasnet-self-validation.trx` as OTS evidence.
