//! `Base64Convert.ToBase64(InStream, true[, OutStream])` runs only on the streams and targets corpus:"B64 LineBreaks InStream",
//! corpus:"STR B64 Blob Holders" and corpus:"STR B64 Blob Stream History" measured (al-builtins `stream_line_breaks`). Each
//! neighbor refuses.
//!
//! The app is named "System Application" and holds a "Temp Blob Impl." shaped as System Application's (its temporary record's
//! Blob field takes the streams) and an impl that asks the stream what "Base64 Convert Impl." asks (Length, EOS, Length,
//! Base64ConvertImpl.Codeunit.al:75-78) before it calls the native.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{AppSource, Built, app_named, compile_apps};

const SYSTEM_APP: &str = r#"
codeunit 50101 Base64Convert
{
    [Native] procedure ToBase64(InStream: InStream; InsertLineBreaks: Boolean): Text begin end;
    [Native] procedure ToBase64(InStream: InStream; InsertLineBreaks: Boolean; OutStream: OutStream) begin end;
}
table 50102 "Temp Blob" { fields { field(1; "Primary Key"; Integer) { } field(2; Blob; Blob) { } } keys { key(PK; "Primary Key") { } } }
table 50103 "Plain Blob" { fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { } } }
table 50106 "Own Temporary" { TableType = Temporary; fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { } } }
codeunit 50104 "Temp Blob Impl."
{
    var TempBlob: Record "Temp Blob" temporary;
    procedure CreateInStream(var InStream: InStream) begin TempBlob.Blob.CreateInStream(InStream); end;
    procedure CreateOutStream(var OutStream: OutStream) begin TempBlob.Blob.CreateOutStream(OutStream); end;
}
codeunit 50105 "B64 Impl"
{
    var Native: Codeunit Base64Convert;
    procedure ToBase64(InStream: InStream): Text
    var L: Integer;
    begin
        if (InStream.Length < 1) or InStream.EOS then
            exit('');
        L := InStream.Length;
        exit(Native.ToBase64(InStream, true));
    end;
    procedure ToBase64Out(InStream: InStream; OutStream: OutStream)
    var L: Integer;
    begin
        if (InStream.Length < 1) or InStream.EOS then
            exit;
        L := InStream.Length;
        Native.ToBase64(InStream, true, OutStream);
    end;
}
codeunit 50100 C
{
    var Impl: Codeunit "B64 Impl";
    local procedure Digits(): Text
    var R: Text;
    begin
        while StrLen(R) < 100 do R += '0123456789';
        exit(R);
    end;
    local procedure Fill(var Blob: Codeunit "Temp Blob Impl."; var InS: InStream)
    var OutS: OutStream;
    begin
        Blob.CreateOutStream(OutS);
        OutS.WriteText(Digits());
        Blob.CreateInStream(InS);
    end;
    procedure Pinned(): Text
    var Blob: Codeunit "Temp Blob Impl."; InS: InStream; T: Text;
    begin
        Fill(Blob, InS);
        InS.ReadText(T, 10);
        exit(Format(StrLen(Impl.ToBase64(InS))));
    end;
    procedure EosBefore(): Text
    var Blob: Codeunit "Temp Blob Impl."; InS: InStream;
    begin
        Fill(Blob, InS);
        if InS.EOS then exit('eos');
        exit(Impl.ToBase64(InS));
    end;
    procedure BinaryRead(): Text
    var Blob: Codeunit "Temp Blob Impl."; InS: InStream; C: Char;
    begin
        Fill(Blob, InS);
        InS.Read(C);
        exit(Impl.ToBase64(InS));
    end;
    procedure AssignedStream(): Text
    var Blob: Codeunit "Temp Blob Impl."; InS: InStream; InS2: InStream;
    begin
        Fill(Blob, InS);
        InS2 := InS;
        exit(Impl.ToBase64(InS));
    end;
    procedure TwoWrites(): Text
    var Blob: Codeunit "Temp Blob Impl."; OutS: OutStream; InS: InStream;
    begin
        Blob.CreateOutStream(OutS);
        OutS.WriteText(CopyStr(Digits(), 1, 50));
        OutS.WriteText(CopyStr(Digits(), 51, 50));
        Blob.CreateInStream(InS);
        exit(Impl.ToBase64(InS));
    end;
    procedure SecondInStream(): Text
    var Blob: Codeunit "Temp Blob Impl."; InS: InStream; InS2: InStream;
    begin
        Fill(Blob, InS);
        Blob.CreateInStream(InS2);
        exit(Impl.ToBase64(InS));
    end;
    procedure AfterTheCall(Utf8: Boolean; Use: Integer): Text
    var Row: Record "Plain Blob" temporary; Native: Codeunit Base64Convert; OutS: OutStream; InS: InStream; T: Text;
    begin
        Row.B.CreateOutStream(OutS);
        OutS.WriteText(Digits());
        if Utf8 then Row.B.CreateInStream(InS, TextEncoding::UTF8) else Row.B.CreateInStream(InS);
        T := Native.ToBase64(InS, true);
        case Use of
            1: exit(Format(StrLen(Native.ToBase64(InS, true))));
            2: if InS.EOS then exit('eos') else exit('more');
            3: exit(Format(InS.Length));
        end;
        exit(Format(StrLen(T)));
    end;
    procedure TempRecordOutsideTheImpl(): Text
    var Row: Record "Plain Blob" temporary; OutS: OutStream; InS: InStream;
    begin
        Row.B.CreateOutStream(OutS);
        OutS.WriteText(Digits());
        Row.B.CreateInStream(InS);
        exit(Impl.ToBase64(InS));
    end;
    procedure LineReadBefore(): Text
    var Row: Record "Plain Blob" temporary; OutS: OutStream; InS: InStream; T: Text;
    begin
        Row.B.CreateOutStream(OutS);
        OutS.WriteText('one');
        OutS.WriteText();
        OutS.WriteText('two');
        Row.B.CreateInStream(InS);
        InS.ReadText(T);
        exit(Impl.ToBase64(InS));
    end;
    procedure ClearedRecord(): Text
    var Row: Record "Plain Blob" temporary; OutS: OutStream; InS: InStream;
    begin
        Row.B.CreateOutStream(OutS);
        OutS.WriteText(Digits());
        Row.B.CreateInStream(InS);
        Clear(Row);
        exit(Impl.ToBase64(InS));
    end;
    procedure WrittenAfterCreate(): Text
    var Blob: Codeunit "Temp Blob Impl."; OutS: OutStream; InS: InStream;
    begin
        Fill(Blob, InS);
        Blob.CreateOutStream(OutS);
        exit(Impl.ToBase64(InS));
    end;
    procedure RecordTarget(Temporary: Boolean): Text
    var Source: Codeunit "Temp Blob Impl."; Own: Record "Own Temporary"; Plain: Record "Plain Blob" temporary; InS: InStream; OutS: OutStream;
    begin
        Fill(Source, InS);
        if Temporary then Own.B.CreateOutStream(OutS) else Plain.B.CreateOutStream(OutS);
        Impl.ToBase64Out(InS, OutS);
        exit(Format(Own.B.Length()));
    end;
    local procedure Target(var OutS: OutStream; Shape: Integer): Integer
    var Source: Codeunit "Temp Blob Impl."; Dest: Codeunit "Temp Blob Impl."; InS: InStream; TIn: InStream; T: Text;
    begin
        Fill(Source, InS);
        Dest.CreateOutStream(OutS);
        case Shape of
            1: OutS.WriteText('AB');
            2: Dest.CreateInStream(TIn);
            3: begin OutS.WriteText('AB'); OutS.WriteText('CD'); end;
            4: begin OutS.WriteText('AB'); Dest.CreateInStream(TIn); TIn.ReadText(T); end;
        end;
        Impl.ToBase64Out(InS, OutS);
        exit(1);
    end;
    procedure TargetShape(Shape: Integer): Text
    var OutS: OutStream;
    begin
        exit(Format(Target(OutS, Shape)));
    end;
}
"#;

fn session() -> Built {
    Built::new(compile_apps(vec![system_app("System Application")]))
}

/// The app under `name`, with a GUID id: the VM names the app of the calling object only for an app whose id is a GUID.
fn system_app(name: &str) -> AppSource {
    AppSource {
        id: "63ca2fa4-4f03-4f2b-a480-172fef340d3f".into(),
        ..app_named(name, SYSTEM_APP)
    }
}

fn refused(r: Result<Value, Signal>, what: &str) {
    match r {
        Err(Signal::Unsupported(why)) => assert!(why.contains("Base64Convert.ToBase64"), "{what}: {why}"),
        other => panic!("{what}: expected a refusal, got {other:?}"),
    }
}

fn target(shape: i32) -> Result<Value, Signal> {
    let mut b = session();
    let (oi, ri) = b.routine_in("C", "TargetShape");
    b.call(oi, ri, vec![Value::Integer(shape)]).map(|(v, _)| v)
}

#[test]
fn the_pinned_stream_converts_the_whole_stream() {
    // corpus:"B64 LineBreaks InStream"/ToBase64_InStream_EmptyPartReadAndSecondCall (BC28PLUS): 10 bytes read, 138 characters.
    let r = session().run_in("C", "Pinned");
    assert!(matches!(&r, Ok(Value::Text(t)) if &**t == "138"), "{r:?}");
}

/// The measured neighbors of the first pin: each gives the 138 characters of the 100 bytes.
#[test]
fn the_measured_histories_and_holders_convert_the_whole_blob() {
    for (routine, pin) in [
        ("EosBefore", "ToBase64_EosBeforeCall_LineBreaks"),
        ("AssignedStream", "ToBase64_AssignedInStream_LineBreaks"),
        ("TwoWrites", "ToBase64_TwoWriteTexts_LineBreaks"),
        ("SecondInStream", "ToBase64_SecondCreateInStream_LineBreaks"),
        (
            "TempRecordOutsideTheImpl",
            "ToBase64_TemporaryVariableNotInserted_LineBreaks",
        ),
    ] {
        let r = session().run_in("C", routine);
        assert!(matches!(&r, Ok(Value::Text(t)) if t.len() == 138), "{pin}: {r:?}");
    }
}

#[test]
fn a_stream_moved_by_an_unmeasured_read_refuses() {
    refused(session().run_in("C", "BinaryRead"), "a binary Read");
    refused(
        session().run_in("C", "LineReadBefore"),
        "ReadText that stops at a line feed",
    );
}

#[test]
fn a_blob_changed_after_the_stream_was_made_refuses() {
    refused(session().run_in("C", "ClearedRecord"), "Clear of the record");
    refused(session().run_in("C", "WrittenAfterCreate"), "a CreateOutStream after");
}

/// The cells of the state after a call read a stream of the default encoding
/// (corpus:"STR B64 Blob Stream History"/ToBase64_SecondCallSameStream_LineBreaks); the UTF-8 cell converts once
/// (corpus:"STR B64 Blob Stream History"/ToBase64_Utf8InStream_LineBreaks).
#[test]
fn a_converted_utf8_stream_refuses_every_later_use() {
    let call = |utf8: bool, later: i32| {
        let mut b = session();
        let (oi, ri) = b.routine_in("C", "AfterTheCall");
        b.call(oi, ri, vec![Value::Boolean(utf8), Value::Integer(later)])
            .map(|(v, _)| v)
    };
    for (later, expected) in [(0, "138"), (1, "138"), (2, "more"), (3, "100")] {
        let r = call(false, later);
        assert!(
            matches!(&r, Ok(Value::Text(t)) if &**t == expected),
            "use {later}: {r:?}"
        );
    }
    let once = call(true, 0);
    assert!(matches!(&once, Ok(Value::Text(t)) if &**t == "138"), "{once:?}");
    for (later, what) in [(1, "a second call"), (2, "EOS"), (3, "Length")] {
        refused(call(true, later), what);
    }
}

#[test]
fn a_record_target_needs_a_temporary_table() {
    let call = |temporary: bool| {
        let mut b = session();
        let (oi, ri) = b.routine_in("C", "RecordTarget");
        b.call(oi, ri, vec![Value::Boolean(temporary)]).map(|(v, _)| v)
    };
    // corpus:"STR B64 Blob Stream History"/ToBase64_OutStreamFormToTempTableBlob_LineBreaks.
    let r = call(true);
    assert!(matches!(&r, Ok(Value::Text(t)) if &**t == "138"), "{r:?}");
    refused(call(false), "a temporary variable of a normal table");
}

#[test]
fn only_the_measured_targets_take_the_output() {
    // Empty (:284-286), holding `AB` (:385-389), an unused InStream on the empty target (:364-367).
    for shape in [0, 1, 2] {
        let r = target(shape);
        assert!(matches!(&r, Ok(Value::Text(t)) if &**t == "1"), "shape {shape}: {r:?}");
    }
    refused(target(3), "a target written twice");
    refused(target(4), "a target an InStream read before");
}
