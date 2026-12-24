MediaImportEmptyStream => {
    id: "media-import-empty-stream",
    assumed: "ImportStream of a Media or MediaSet field from a stream that holds no bytes, with any argument count: a call whose result is used answers the null Guid, and a statement raises 'Media object cannot be imported because the InStream object is empty.' (code EmptyMediaStream, the same text for GetLastErrorText(true)). The field and its members stay as they were, empty or filled, and the call does not count as a write for AreFieldsLoaded.",
    tests: "No Microsoft test beyond corpus:\"LT StT Media\"/MediaImportEmptyStream (an empty Media, result used). Corpus PR 2606 (open): tests/al-language/record/load-fields/AreFieldsLoadedEmptyImport.al.",
    probe: "Corpus PR 2606.",
    awaiting: Awaiting {
        issues: &[11469],
        cases: &[r#"corpus-pr2606:"AFE Empty Import Tests""#],
        since: "2026-12-24",
    },
}
