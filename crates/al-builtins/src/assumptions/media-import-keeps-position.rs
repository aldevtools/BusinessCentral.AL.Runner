MediaImportKeepsPosition => {
    id: "media-import-keeps-position",
    assumed: "Media.ImportStream and MediaSet.ImportStream do not move the InStream they read: position and EOS are the same afterwards, the next read gets the byte there and a second import gets the same bytes. Measured for an import that succeeds (used result and statement) and one that fails (used result and asserterror), with two and three arguments, image/png and text/plain, a Temp Blob, a Blob field and an HttpContent InStream, unread and partly read; the other shapes of the two methods serve the same answer. A later use of such a stream flags the run; ResetPosition and Position := end the difference and flag nothing.",
    tests: "No Microsoft test. Corpus PR 2577 (tests/al-language/streams/media/MediaImportStreamPosition.al): the same cells measured as a standalone app on a local BC of majors 27 and 28, the same on both.",
    probe: "The CI run of corpus PR 2577 (the three supported majors).",
    awaiting: Awaiting {
        issues: &[10777],
        cases: &[r#"corpus-pr2577:"LT MSP Position""#],
        since: "2026-12-23",
    },
}
