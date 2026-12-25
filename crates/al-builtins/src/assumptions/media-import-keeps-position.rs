MediaImportKeepsPosition => {
    id: "media-import-keeps-position",
    assumed: "ImportStream of Media and MediaSet leaves the InStream at its position, for a stream of a stored Blob, NavApp.GetResource, HttpContent.ReadAs or File.CreateInStream that holds a text, a PNG, a JPEG or a Word document: a later read, CopyStream or ImportStream of the same stream starts where the import started. The media holds the bytes from that position on. (A saved report's stream is measured by corpus PR 2648, merged and not pinned yet.)",
    tests: "No Microsoft test.",
    probe: "corpus PR 2770",
}
