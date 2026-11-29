//! `OutStream.WriteText` of U+0301 to an MS-DOS (default) stream (al-builtins `stream_msdos_acute.rs`; pin: corpus
//! tests/al-language/json/JsonYamlUtf8.al:836-850, ReadFromYaml reads `e<U+FFFD>`). ReadFromYaml and HasValue are
//! answered; every read of the bytes and every write in another context refuses.

use al_builtins::native::Signal;
use al_builtins::value::Value;

const SRC: &str = r#"
codeunit 50100 C
{
    local procedure Chr(Code: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := Code;
        exit(C);
    end;

    procedure Write(Before: Text; After: Text; var Rec: Record "Acute Blob" temporary)
    var
        OutS: OutStream;
    begin
        Rec.Data.CreateOutStream(OutS);
        OutS.WriteText(Before + Chr(769) + After);
    end;

    procedure Yaml(): Text
    var
        Rec: Record "Acute Blob" temporary;
        InS: InStream;
        JO: JsonObject;
        T: JsonToken;
    begin
        Write('q: e', ' x', Rec);
        Rec.Data.CreateInStream(InS);
        JO.ReadFromYaml(InS);
        JO.Get('q', T);
        exit(T.AsValue().AsText());
    end;

    procedure ReadText(): Text
    var
        Rec: Record "Acute Blob" temporary;
        InS: InStream;
        T: Text;
    begin
        Write('q: e', ' x', Rec);
        Rec.Data.CreateInStream(InS);
        InS.ReadText(T);
        exit(T);
    end;

    procedure HasValue(): Boolean
    var
        Rec: Record "Acute Blob" temporary;
    begin
        Write('q: e', ' x', Rec);
        exit(Rec.Data.HasValue());
    end;

    procedure Length(): Integer
    var
        Rec: Record "Acute Blob" temporary;
    begin
        Write('q: e', ' x', Rec);
        exit(Rec.Data.Length());
    end;

    procedure AtEnd()
    var
        Rec: Record "Acute Blob" temporary;
    begin
        Write('q: e', '', Rec);
    end;

    procedure NextToNonAscii()
    var
        Rec: Record "Acute Blob" temporary;
    begin
        Write('q: ' + Chr(233), ' x', Rec);
    end;
}

table 50100 "Acute Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;

fn call(routine: &str) -> Result<Value, Signal> {
    al_testkit::run_with(SRC, "C", routine, vec![]).map(|(v, _)| v)
}

fn refused(r: Result<Value, Signal>, what: &str) {
    match r {
        Err(Signal::Unsupported(m)) => assert!(m.contains(what), "{m}"),
        other => panic!("expected a refusal naming {what:?}, got {other:?}"),
    }
}

/// ReadFromYaml reads the byte as one U+FFFD (JsonYamlUtf8.al:836-850 `default-default`), also from a temporary row.
#[test]
fn read_from_yaml_reads_one_replacement_character() {
    match call("Yaml") {
        Ok(Value::Text(t)) => assert_eq!(t.as_str(), "e\u{FFFD} x"),
        other => panic!("{other:?}"),
    }
}

/// HasValue does not read the byte: written content is not empty (streams/TestInOutStream.al:149
/// InOutStream_WriteText_BlobHasValue), so main's answer stays.
#[test]
fn has_value_keeps_main() {
    assert!(matches!(call("HasValue"), Ok(Value::Boolean(true))));
}

/// The bytes themselves are not pinned: ReadText and Length refuse.
#[test]
fn reads_of_the_bytes_refuse() {
    refused(call("ReadText"), "the bytes of a Blob an MS-DOS stream wrote U+0301");
    refused(call("Length"), "the bytes of a Blob an MS-DOS stream wrote U+0301");
}

/// Only an ASCII character on both sides is the pinned context.
#[test]
fn other_contexts_refuse() {
    refused(
        call("AtEnd"),
        "OutStream.WriteText of U+0301 to an MS-DOS stream next to",
    );
    refused(
        call("NextToNonAscii"),
        "OutStream.WriteText of U+0301 to an MS-DOS stream next to",
    );
}
