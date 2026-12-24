CopystreamCutsBlob => {
    id: "copystream-cuts-blob",
    assumed: "CopyStream(OutStream, InStream) without a byte count cuts the Blob its OutStream writes at the end of the copied bytes, also when nothing is left to copy (al-builtins `stream_copy_cut.rs`). A copy starts where the OutStream stands, so text written before it stays, and text written after it goes behind it. Served only where bytes would remain: the copy goes through the newest OutStream of the Blob and no older OutStream of it was used since that one was opened; the Blob is no File, carries no .NET stream, and holds no render or .NET mark; the row of a temporary record read without CalcFields is served. The source is any InStream that does not read the same Blob, or a .NET MemoryStream. An InStream made before the copy keeps its position and reads the new content; a read from beyond the new end is refused, because BC returns freed memory there. Not served, main keeps its answer: a copy after a CalcFields of the Blob since the OutStream was opened, a copy through an OutStream an assignment moved to another Blob content, a copy through an older OutStream or after a use of one (BC gives each OutStream its own position, the runner one per Blob) and through a copy of an OutStream (an assignment, a parameter by value, a returned one), a source on the same Blob without a shared position (`stream_self_copy.rs` owns the measured ones), a source that holds a report placeholder or content carried unread, a .NET stream other than a MemoryStream, and a File. A copy with a byte count keeps the rest, which the corpus pins.",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2683 (open): tests/al-language/streams/StTCopyBlob.al, the CopyOverContent_ tests of \"LT StT CopyStream\", and tests/al-language-onprem-dotnet/TestDotNetValueKindsContracts.al CopyStream_FromMemoryStream_OverLongerContent. Not served of it: CopyOverContent_OtherOutStreamWrote and CopyOverContent_OtherOutStreamWritesAfter (two OutStreams), the count and no-write cells of a temporary row read without CalcFields, and the temporary row of CopyOverContent_NoModify_GetAgain. Still to measure: a File as the target, a .NET stream on the Blob, a source on the same Blob outside the cells of corpus pull request 1978.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2683:"LT StT CopyStream"/CopyOverContent_Whole"#,
            r#"corpus-pr2683:"LT StT CopyStream"/CopyOverContent_SourceDrained"#,
            r#"corpus-pr2683:"LT StT CopyStream"/CopyOverContent_AfterWriteText"#,
            r#"corpus-pr2683:"LT StT CopyStream"/CopyOverContent_ThenWriteText"#,
            r#"corpus-pr2683:"LT StT CopyStream"/CopyOverContent_Twice"#,
            r#"corpus-pr2683:"LT StT CopyStream"/CopyOverContent_InStreamMadeBefore_Read2"#,
            r#"corpus-pr2683:"LT StT CopyStream"/CopyOverContent_Source_Kinds"#,
            r#"corpus-pr2683:"LT StT CopyStream"/CopyOverContent_TempRowGet_Whole"#,
            r#"corpus-pr2683:"Test DotNet Value Kinds"/CopyStream_FromMemoryStream_OverLongerContent"#,
        ],
        since: "2026-12-24",
    },
}
