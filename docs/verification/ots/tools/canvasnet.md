## CanvasNet Tool Verification

This document provides the verification evidence for the CanvasNet Tool OTS software item. Requirements
for this OTS item are defined in the CanvasNet Tool OTS Software Requirements document.

### Verification Approach

CanvasNet Tool is verified by its self-validation. The CI build-docs job runs
`dotnet canvasnet --validate --results artifacts/canvasnet-self-validation.trx`,
which exercises the built-in test suite and records the results for ReqStream.
It runs before the first document is compiled; every Pandoc step of the job then runs the CanvasNet filter, and
FileAssert checks each generated document.

### Test Scenarios

**Pandoc filter** (`CanvasNetTool_PandocFilter`): the tool renders diagram blocks as a Pandoc filter.

**Mermaid rendering** (`CanvasNetTool_RenderMermaid`): the tool renders a Mermaid diagram.

**SVG rendering** (`CanvasNetTool_RenderSvg`): the tool renders to SVG.

**PNG rendering** (`CanvasNetTool_RenderPng`): the tool renders to PNG.

**Image comparison** (`CanvasNetTool_Compare`): the tool compares two images against thresholds.

### Requirements Coverage

- **`Rendering-OTS-CanvasNetTool-PandocFilter`**: CanvasNetTool_PandocFilter, CanvasNetTool_RenderMermaid,
  CanvasNetTool_RenderSvg
- **`Rendering-OTS-CanvasNetTool-Render`**: CanvasNetTool_RenderPng, CanvasNetTool_Compare
