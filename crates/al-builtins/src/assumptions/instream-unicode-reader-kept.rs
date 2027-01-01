InstreamUnicodeReaderKept => {
    id: "instream-unicode-reader-kept",
    assumed: "An InStream variable keeps the UTF-8 or UTF-16 decoder of its first text read of a stream on a Blob: ReadText with any length or none, Read into a Text or a Code and BigText.Read of data without a zero byte, and Read with a length into a Text or a Code of such data with a length above the bytes that are left. After a CreateInStream of the same variable on a Blob with the other of the two encodings, those reads (not into a Code) decode with the kept decoder from the position of the stream, also when Read(Byte) left it inside a character (not between the halves of a UTF-16 surrogate pair), and count in the new stream's encoding (al-builtins `stream_text_reader`). A read that the runner refuses with the kept decoder keeps the earlier answer. An earlier stream that ResetPosition or Position moved after its read keeps the decoder for the next one. A read with the kept decoder that raises on bytes that are no UTF-8 moves past the byte that stopped the decoder. Where the switch is otherwise refused, a ReadText through the other encoding than the kept one is served when both decoders answer the same: at the end of the data, and on one ASCII character as UTF-16. Read(Byte) and CopyStream neither set nor use it; MS-DOS, Windows and default streams are not affected and do not drop it. The Blob records the new stream's encoding as before, so a later variable that reads it the other way keeps the earlier answer. Measured on a 28 series tier, and for ReadText after ReadText from UTF-8 to UTF-16 on every major the runner tests. The runner keeps its earlier answer where BC was measured to differ and the runner does not follow it (after Clear of the variable, after `:=` onto or from it, data that starts with a byte order mark, a read of a new stream that ResetPosition or Position moved, a switched read into a Code, a UTF-16 read that starts between the halves of a surrogate pair), and where BC is not measured: a zero byte outside ReadText, a character or surrogate pair cut off in the data, a stream from another source than a Blob in between, and a first read of an empty stream.",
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
