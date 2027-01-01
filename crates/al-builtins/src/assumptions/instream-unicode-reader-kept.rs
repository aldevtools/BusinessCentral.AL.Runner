InstreamUnicodeReaderKept => {
    id: "instream-unicode-reader-kept",
    assumed: "An InStream variable keeps the UTF-8 or UTF-16 decoder of its first text read (ReadText with or without a length, Read(Text), Read(Text, Length), BigText.Read) of a stream on a Blob. After a CreateInStream of the same variable on a Blob with the other of the two encodings, those reads decode with the kept decoder and count in the new stream's encoding (al-builtins `stream_text_reader`). Read(Byte) and CopyStream neither set nor use it; MS-DOS, Windows and default streams are not affected and do not drop it. Measured on a 28 series tier, and for ReadText after ReadText from UTF-8 to UTF-16 on every major the runner tests. The runner keeps its earlier answer where BC was measured to differ and the runner does not follow it (after Clear of the variable, after `:=` onto or from it, data that starts with a byte order mark).",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2384 (merged as 49511c9f3e, not in this corpus pin): OutStreamWriteTextAccent.al, codeunit \"OutStream WriteText Accent\", reads UTF-8 then UTF-16 on one InStream variable. The other shapes come from a standalone app on a local 28 series tier; their corpus probe is still to be opened.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2384:"OutStream WriteText Accent""#],
        since: "2027-01-01",
    },
}
