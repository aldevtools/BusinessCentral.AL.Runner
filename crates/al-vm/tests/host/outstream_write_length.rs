//! `OutStream.Write(Value, Length)` where assumption `outstream-write-length` does not reach (al-runner issue 11695): a stream on
//! a File, which the corpus cannot measure, and a Char, whose measured answer is not served. Both keep
//! their answer and read no assumption. What the assumption serves is in corpus codeunit "LT P89 Stream Text".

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
fn a_file_stream_keeps_the_first_characters_on_every_encoding() {
    for (encoding, len) in [("UTF8", 3), ("UTF16", 6), ("Windows", 3), ("MSDos", 3)] {
        clear_hits();
        let body = format!(
            "F.Create('a.txt', TextEncoding::{encoding}); F.CreateOutStream(OutS); OutS.Write('abcde', 2); exit(Format(F.Len()));"
        );
        assert_eq!(text("F: File; OutS: OutStream;", &body), len.to_string(), "{encoding}");
        assert!(!take_hits().contains(&Assumption::OutstreamWriteLength), "{encoding}");
    }
}

// The bytes are not asserted: they are known to differ from the measured ones (OutStream_WriteLength_FixedSize_* of the probe).
#[test]
fn a_char_on_a_utf_8_stream_does_not_read_the_assumption() {
    clear_hits();
    al_testkit::run(CHAR, "Lengths").expect("both writes run");
    assert!(!take_hits().contains(&Assumption::OutstreamWriteLength));
}
