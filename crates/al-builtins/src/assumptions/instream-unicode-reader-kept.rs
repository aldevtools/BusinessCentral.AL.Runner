InstreamUnicodeReaderKept => {
    id: "instream-unicode-reader-kept",
    assumed: "An InStream variable keeps the UTF-8 or UTF-16 decoder of its first text read of a stream on a Blob: ReadText without a length or with the length 1, Read(Text) and BigText.Read of data without a zero byte, and Read(Text, Length) of such data with a length above the bytes that are left. After a CreateInStream of the same variable on a Blob with the other of the two encodings, those reads decode with the kept decoder and count in the new stream's encoding (al-builtins `stream_text_reader`). A read that raises on bytes that are no UTF-8 moves past the byte that stopped the decoder. Where the switch is otherwise refused, a ReadText through the other encoding than the kept one is served when both decoders answer the same: at the end of the data, and on one ASCII character as UTF-16. Read(Byte) and CopyStream neither set nor use it; MS-DOS, Windows and default streams are not affected and do not drop it. Measured on a 28 series tier, and for ReadText after ReadText from UTF-8 to UTF-16 on every major the runner tests. The runner keeps its earlier answer where BC was measured to differ and the runner does not follow it (after Clear of the variable, after `:=` onto or from it, data that starts with a byte order mark), and where BC is not measured: another length, a zero byte outside ReadText, a character or surrogate pair cut off in the data, a stream moved by ResetPosition or Position, a stream from another source than a Blob in between, and a first read of an empty stream.",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2384 (merged as 49511c9f3e, not in this corpus pin): OutStreamWriteTextAccent.al, codeunit \"OutStream WriteText Accent\", reads UTF-8 then UTF-16 on one InStream variable. Open corpus pull request 3271, codeunit \"LT ISR Tests\", measures the other shapes on a 28 series tier.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2384:"OutStream WriteText Accent""#,
            r#"corpus-pr3271:"LT ISR Tests""#,
        ],
        since: "2027-01-01",
    },
}
