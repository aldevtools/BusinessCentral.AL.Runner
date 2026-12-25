MediaImportKeepsPosition => {
    id: "media-import-keeps-position",
    assumed: "ImportStream of Media and MediaSet leaves every InStream at its position, whatever its source and content: a later read, CopyStream or ImportStream of the same stream starts where the import started. The media holds the bytes from that position on. Measured: a Temp Blob stream (a text, a saved PDF), and streams of a stored Blob, NavApp.GetResource, HttpContent.ReadAs and File.CreateInStream (a PNG, a JPEG, a Word document). (A saved report's stream is also measured by corpus PR 2648, merged and not pinned yet.)",
    tests: "No Microsoft test.",
    probe: "corpus PR 2770",
}
