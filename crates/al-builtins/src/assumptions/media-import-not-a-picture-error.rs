MediaImportNotAPictureError => {
    id: "media-import-not-a-picture-error",
    assumed: "On majors 27 and 28 (al-version `media_image_mime_validated`), an ImportStream of a Media or MediaSet field with no MIME type (two arguments, or three with an empty one), of bytes that are no picture (the classes of media-image-mime-validated, and a media of 0 bytes), succeeds and leaves 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG.' (code ImageLoadError:Argument) as the last error. With the MIME type text/plain it leaves none. Measured on a local BC of major 28 for digits and for no bytes left; another content that is no picture is taken from the picture classes of corpus PR 2531. Not served (no error is set, as before): major 29, a zip and a rendered report output.",
    tests: "Corpus PR 2771 (open): tests/al-language/datatypes/media/importstream/MediaImportStreamEnd.al (Unread, PartlyRead, ReadToEnd, AtCutEnd and Mime_ cells).",
    probe: "Corpus PR 2771.",
    awaiting: Awaiting {
        issues: &[10777],
        cases: &[r#"corpus-pr2771:"REC MediaEos Tests""#],
        since: "2026-12-25",
    },
}
