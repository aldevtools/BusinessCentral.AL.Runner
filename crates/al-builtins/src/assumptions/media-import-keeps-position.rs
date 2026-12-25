MediaImportKeepsPosition => {
    id: "media-import-keeps-position",
    assumed: "Media.ImportStream and MediaSet.ImportStream do not move the InStream they read: position and EOS are the same afterwards, the next read gets the byte there and a second import gets the same bytes. Measured for an import that succeeds (used result and statement) and one that fails (used result, asserterror and, with four arguments, the statement), for Media with two, three and four arguments and MediaSet with two and three, for the MIME types image/png, image/jpeg, IMAGE/PNG, text/plain, application/octet-stream, application/pdf, the Word document type and an empty one, for the InStream of a Temp Blob, a Blob field, an HttpContent, a File, a resource and a Report.SaveAs Xml output, unread and partly read, and (empty MIME type) for an InStream over a Report.SaveAs Pdf or Word output and a partly read Xml output into a MediaSet, where CopyStream afterwards copies everything from the position on; not every combination of these is a cell. An Excel or Html report output has no cell of its own. File.UploadIntoStream gives a test no bytes (refused, or answers No under --no-client), so no upload stream reaches an import. A later use of such a stream flags the run; ResetPosition and Position := end the difference and flag nothing.",
    tests: "No Microsoft test. Corpus PR 2577 (tests/al-language/streams/media/MediaImportStreamPosition.al, and the four-argument cells in tests/al-language-onprem/streams/media/MediaImportStreamPositionFour.al): every case passes as a standalone app on a local BC of majors 27 and 28. The position after imports from Temp Blob, resource, File and Report.SaveAs Xml InStreams was also measured on major 29.",
    probe: "The CI run of corpus PR 2577 (the three supported majors).",
    awaiting: Awaiting {
        issues: &[10777],
        cases: &[r#"corpus-pr2577:"LT MSP Position""#, r#"corpus-pr2577:"LT MSP Position Four""#],
        since: "2026-12-23",
    },
}
