//! Where `OutStream.Write(Value, Length)` reads assumption `outstream-write-length` (al-runner issue 11695): a stream on a File
//! does, exactly where the encoding makes a difference, and a Char, whose measured answer is not served, does not. The bytes
//! are in corpus codeunits "LT P89 Stream Text" and "LT P110 File Streams".

use super::files::text;
use al_builtins::assumptions::{Assumption, clear_hits, take_hits};

const CHAR: &str = r#"
table 60019 "OWL Row"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}
codeunit 50100 C
{
    procedure Lengths()
    var B: Record "OWL Row" temporary; OutS: OutStream; C: Char; Length: Integer;
    begin
        C := 233;
        B.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        for Length := 0 to 1 do
            OutS.Write(C, Length);
    end;
}
"#;

#[test]
fn a_file_stream_follows_its_encoding_and_reads_the_assumption_only_for_the_whole_text() {
    // corpus PR 2832 File_OutStreamWriteTextLength_{Utf8,Utf16,Windows,MsDos}_*, the cells of Length 2.
    for (encoding, len, assumed) in [
        ("UTF8", 6, true),
        ("UTF16", 12, true),
        ("Windows", 3, false),
        ("MSDos", 3, false),
    ] {
        clear_hits();
        let body = format!(
            "F.Create('a.txt', TextEncoding::{encoding}); F.CreateOutStream(OutS); OutS.Write('abcde', 2); exit(Format(F.Len()));"
        );
        assert_eq!(text("F: File; OutS: OutStream;", &body), len.to_string(), "{encoding}");
        assert_eq!(
            take_hits().contains(&Assumption::OutstreamWriteLength),
            assumed,
            "{encoding}"
        );
    }
}

// The bytes are not asserted: they are known to differ from the measured ones (OutStream_WriteLength_FixedSize_* of the probe).
#[test]
fn a_char_on_a_utf_8_stream_does_not_read_the_assumption() {
    clear_hits();
    al_testkit::run(CHAR, "Lengths").expect("both writes run");
    assert!(!take_hits().contains(&Assumption::OutstreamWriteLength));
}
