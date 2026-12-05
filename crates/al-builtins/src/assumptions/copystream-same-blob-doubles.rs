CopystreamSameBlobDoubles => {
    id: "copystream-same-blob-doubles",
    assumed: "CopyStream(OutStream, InStream) without a byte count, where the InStream reads the same Blob the OutStream writes (al-builtins `stream_self_copy.rs`): when the InStream stands at its start, was created right before the Blob.CreateOutStream that made the OutStream, and nothing wrote to the Blob since, the copy is appended after the content, so the Blob holds its bytes twice. Every other order, an InStream read from first, an OutStream written first and the byte-count form keep the result they had before.",
    tests: "No Microsoft test. Corpus PR 1848 (merged on corpus master, not in the pin): tests/al-language/session-system/system-application/lt-image-handler/ImageHandlerScale.al:555 (ScaleDownFromBlob_WithinLimit_BlobLength: Temp Blob CreateInStream, CreateOutStream, then CopyStream inside Image Handler Management.ScaleDown; lengths 69 -> 138, 251 -> 502, 20 -> 40, 236 -> 472), measured on each BC major the corpus CI runs (27, 28 and 29).",
    probe: "Corpus PR 1848 (the bump pins it). Still to measure: the same copy without an ImageHandler constructor in between, the OutStream created before the InStream, an InStream read from first, an OutStream written to first, the byte-count form, and a database record's Blob field.",
    awaiting: Awaiting {
        issues: &[10021],
        cases: &[r#"corpus-pr1848:"LT IH Scale""#],
        since: "2026-12-05",
    },
}
