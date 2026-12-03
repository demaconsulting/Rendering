package OtsDependencies {
    private import SoftwareItemMetadata::*;

    doc /* Off-the-shelf (OTS) runtime dependencies shipped with the Rendering libraries: the CanvasNet raster library. */

    part def CanvasNet {
        doc /* OTS: CanvasNet pure managed raster graphics library (surface drawing, text, and PNG/JPEG encoding) linked into the Rendering.CanvasNet package. */

        metadata info : SoftwareInfo {
            designFiles = ("docs/design/ots/canvasnet.md");
            verificationFiles = ("docs/verification/ots/canvasnet.md");
            requirementFiles = ("docs/reqstream/ots/canvasnet.yaml");
        }
    }
}