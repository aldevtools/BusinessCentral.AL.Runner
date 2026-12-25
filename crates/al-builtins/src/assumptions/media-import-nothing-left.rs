MediaImportNothingLeft => {
    id: "media-import-nothing-left",
    assumed: "ImportStream of a Media or MediaSet field from a stream that holds bytes and has none left (read to the end, or standing at the new end after a shorter CopyStream) imports 0 bytes: the field takes a new id, a MediaSet gains a member (its first, or one more under the same set id), and the stream stays where it was, with the result used or dropped, into empty and filled fields. The MIME type is the argument as written; a blank one with a file name (the four-argument form, which only Microsoft's apps call) takes it from the name's extension, and a call with neither has none (media-import-not-a-picture-error). Under an Office type (the list of media_nothing_left.rs, in any spelling, or one of its extensions) the load fails with the Office header error (MediaUnsupportedFormat, naming the MIME type as written or the listed one) and no media is made: a statement raises, a used result is the null Guid and the field stays. Under a type that starts with image/ in any spelling, with or without a parameter, except exactly image/svg+xml, or a picture extension or .avif, the load fails the same way with the picture error where al-version `media_image_mime_validated` holds (majors 27 and 28). Every other MIME type and extension imports. All values were read on a local BC of major 28 only: majors 27 and 29 are not read, and on major 29 the runner raises the Office error and imports under a picture type. A source without bytes raises EmptyMediaStream instead (media-import-empty-stream).",
    tests: "Corpus PR 2771 (open): tests/al-language/datatypes/media/importstream/MediaImportStreamEnd.al (ReadToEnd, AtCutEnd and Mime_ cells) and MediaImportStreamEndTypes.al (one cell per MIME type, spelling and file name extension).",
    probe: "Corpus PR 2771.",
    awaiting: Awaiting {
        issues: &[10777],
        cases: &[r#"corpus-pr2771:"REC MediaEos Tests""#, r#"corpus-pr2771:"REC MediaEos Type Tests""#],
        since: "2026-12-25",
    },
}
