CopyStreamResourceContentStays => {
    id: "copy-stream-resource-content-stays",
    assumed: "A whole CopyStream of a PNG or JPEG resource stream without an encoding, or of an HttpContent stream that holds a PNG, a JPEG or bytes that start with the ZIP signature PK 03 04 (measured: a plain ZIP, a .docx, an .xlsx, a .pptx and the signature before plain text), at its start and not moved or used otherwise, does not move the stream: Position stays 1, EOS is No and a second CopyStream copies everything again.",
    tests: "No Microsoft test.",
    probe: "corpus PR 2770",
}
