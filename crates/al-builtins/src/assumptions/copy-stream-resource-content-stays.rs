CopyStreamResourceContentStays => {
    id: "copy-stream-resource-content-stays",
    assumed: "A whole CopyStream of a PNG or JPEG resource stream without an encoding, or of an HttpContent stream that holds a PNG, a JPEG or a ZIP package (a Word document), at its start and not moved or used otherwise, does not move the stream: Position stays 1, EOS is No and a second CopyStream copies everything again.",
    tests: "No Microsoft test.",
    probe: "corpus PR 2770",
}
