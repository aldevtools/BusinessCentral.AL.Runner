XmlWriteToAfterStop => {
    id: "xml-write-to-after-stop",
    assumed: "After a WriteTo(OutStream) of a document with XmlWriteOptions that raised for a character XML 1.0 does not allow, or of a document or element without options that raised for one in the namespace of the element written (`xml-invalid-chars` and its pins), the Blob keeps what was written up to the value and the position its streams share is 0 (al-builtins `stream_after_stop.rs`). Through an OutStream of the default encoding the next writer goes on from there (through a new OutStream on the same Blob only WriteText is measured, the other writers are inferred from the same position 0): WriteText (also without a text), Write of a Text and the WriteTo of a JSON type write over the held bytes, the rest stays; a document without a declaration (with options or without) and an element (without options) do so too, with the byte order mark only at position 0, and leave the position; CopyStream without a count from an InStream at the start of another Blob replaces all bytes, also from an empty one; CopyStream from the same Blob adds what it holds from position 0; the same WriteTo raises again and leaves the bytes. A call that writes nothing changes nothing. Any other writer, and any through another encoding, keeps main's result: it goes on from the whole document main wrote and what measured writers added after it; after the WriteTo of a JSON type (which main refuses there) or a measured CopyStream the Blob is one like any other. That holds for CopyStream with a count, from an InStream that was read before, or after another writer; and for a WriteTo that would raise after another writer, which then does not raise, as on main.",
    tests: "No Microsoft test, and al-runner issue 11371 does not write after the error.",
    probe: "Corpus PR 2704 (codeunit 96922 \"Xml Invalid Chars Paths\", the tests OutStream_AfterWriteTo_*), measured on every supported major by the corpus CI.",
    awaiting: Awaiting {
        issues: &[11371],
        cases: &[
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocOptText_TextOverwritesFromStart"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocOptText_XmlOverwritesFromStart"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocOptText_RepeatedAndChainedWrites"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocOptText_OtherWritesOverwriteFromStart"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocOptNamespace_TextOverwritesFromStart"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocOptNamespace_XmlOverwritesFromStart"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocOptNamespace_RepeatedAndChainedWrites"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocOptNamespace_OtherWritesOverwriteFromStart"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocNamespace_TextOverwritesFromStart"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocNamespace_XmlOverwritesFromStart"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocNamespace_RepeatedAndChainedWrites"#,
            r#"corpus-pr2704:"Xml Invalid Chars Paths"/OutStream_AfterWriteTo_StoppedDocNamespace_OtherWritesOverwriteFromStart"#,
        ],
        since: "2026-12-24",
    },
}
