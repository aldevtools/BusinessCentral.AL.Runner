XmlWriteDeclaredEncoding => {
    id: "xml-write-declared-encoding",
    assumed: "WriteTo(OutStream) without XmlWriteOptions, called on an XmlDocument with a declaration of version 1.0 without standalone, into an OutStream on an empty Blob, whatever the encoding of that OutStream (`xml/declared_encoding.rs`): the document is written in the encoding its declaration names, compared without case, and the declaration stays as it was given. utf-8, utf-16 (little endian) and utf-32 (little endian) start with their byte order mark; iso-8859-1, latin1, iso-8859-15, windows-1252 and us-ascii have none; the name `nope`, which names no encoding, is written as utf-16. This holds for a document read from text, with the root alone or after one line feed that follows the declaration (what WriteTo(Text) gives, read again), and for one built with XmlDeclaration.Create, with the root alone. A document read with a declaration that names no encoding and a line feed after it says `utf-8` in the stream. In the text of an element a character up to U+FFFF that iso-8859-1, latin1 or us-ascii has no byte for is written as a character reference in capital hex digits (`&#x20AC;`), by WriteTo(OutStream) and by WriteTo(Text). The utf-8 and iso-8859-1 shapes that the pinned corpus measured before do not use this entry, with two exceptions that pass through it: corpus:\"LT DE Xml Declaration Encoding\"/WriteToOutStream_EncodingNameCasing (names in another case, built with XmlDeclaration.Create) and :WriteToOutStream_LoadedIso88591Document (a loaded ISO-8859-1 document). Refused, as before: WriteTo(OutStream) of any other name, through an XmlNode, with XmlWriteOptions, with a standalone value, with another node beside the root, with a character XML 1.0 does not allow, into a Blob that holds bytes, and of a character the encoding has no byte for that stands in an attribute value, a comment, CDATA or a name, is above U+FFFF, or meets iso-8859-15 or windows-1252; WriteTo(Text) writes such a character as it is, as before. A later write through an OutStream opened before the WriteTo is refused: where it goes was not measured.",
    tests: "No Microsoft test. al-runner issue 10603 names the shape.",
    probe: "Corpus PR 2447 (codeunit 69660 \"XML WriteTo Declared Encodings\", tests/al-language/datatypes/xmldocument/writeto/XmlWriteToDeclaredEncodings.al): 44 cells, each with the Text, the length and the bytes, measured on every supported major by the corpus CI. It is merged there and not in the pinned corpus yet.",
    awaiting: Awaiting {
        issues: &[10603],
        cases: &[
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_ParsedUtf8Spellings_WritesUtf8WithByteOrderMark"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_ParsedUtf16Spellings_WritesUtf16WithByteOrderMark"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_ParsedUtf32Spellings_WritesUtf32WithByteOrderMark"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_ParsedSingleByteEncodings_AsciiContent_WritesPlainBytesWithoutByteOrderMark"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_ParsedUnknownEncodingName_WritesUtf16WithByteOrderMark"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_ParsedNonAsciiContent_BytesPerDeclaredEncoding"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_LineFeedAfterDeclaration_SecondLineBreakOnlyWithEncodingAttribute"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_AfterWriteToTextAndReadFrom_SecondLineBreakAndDeclaredEncoding"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_BuiltWithXmlDeclarationCreate_WritesTheDeclaredEncoding"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_Utf16AndUtf32Declarations_StreamEncodingIgnored"#,
            r#"corpus-pr2447:"XML WriteTo Declared Encodings"/XmlDocument_WriteToOutStream_ParsedLatin1AndIso885915_NonAsciiContent_WritesSingleBytesWithoutByteOrderMark"#,
        ],
        since: "2026-12-25",
    },
}
