MediaImportNothingLeft => {
    id: "media-import-nothing-left",
    assumed: "ImportStream of a Media or MediaSet field from a stream that holds bytes and has none left (read to the end, or standing at the new end after a shorter CopyStream) imports a media of 0 bytes: the field takes a new id, a MediaSet gains a member (its first, or one more under the same set id), and the stream stays where it was. Measured with a description alone and with the MIME type text/plain, result used and dropped, into empty and filled fields. Under a picture MIME type (image/png, image/jpeg, image/gif, image/webp, image/tiff, image/bmp, image/x-icon, IMAGE/PNG measured) no bytes are no picture and the load fails as media-image-mime-validated describes; application/pdf and application/octet-stream import; under the Word document, template and macro-enabled MIME types the load fails with the Office header error (MediaUnsupportedFormat). The Mime_ cells of corpus PR 2771 hold those, with values read on a local BC of major 28. A source without bytes raises EmptyMediaStream instead (media-import-empty-stream).",
    tests: "Corpus PR 2771 (open): tests/al-language/datatypes/media/importstream/MediaImportStreamEnd.al (ReadToEnd, AtCutEnd and Mime_ cells).",
    probe: "Corpus PR 2771.",
    awaiting: Awaiting {
        issues: &[10004],
        cases: &[r#"corpus-pr2771:"REC MediaEos Tests""#],
        since: "2026-12-25",
    },
}
