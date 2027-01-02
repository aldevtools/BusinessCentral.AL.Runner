//! ADR-040 amendment 2026-11-12 (A4): the size of a placeholder report output (`Value::PlaceholderSize`) answers only a
//! comparison with 0. A builtin or a .NET member given it as an argument or receiver would compare it with its own code (a
//! record filter, a List or Dictionary) or read its number, so every such call is refused before it runs
//! (`al_builtins::placeholder_output::size_guard`). Rust tests: the corpus has no case that hands BC's size to a builtin.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::Built;

const SRC: &str = r#"
dotnet { assembly("mscorlib") { type("System.String"; DnString) { } } }

table 50993 "RPS Attachment"
{
    fields { field(1; Id; Integer) { } field(2; Length; Integer) { } field(3; Txt; Text[50]) { } }
    keys { key(PK; Id) { } }
}

table 50990 "RPS Row"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}

report 50991 "RPS Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "RPS Row") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'RpsWord.docx'; } }
}

codeunit 50992 "RPS Tests"
{
    // Rows 50, 150 and 5000, and the size of an Html placeholder.
    local procedure Size(): Integer
    var R: Record "RPS Row"; Tmp: Record "RPS Row" temporary; Out: OutStream;
    begin
        R.DeleteAll();
        R.Id := 50; R.Insert();
        R.Id := 150; R.Insert();
        R.Id := 5000; R.Insert();
        Tmp.Id := 9;
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"RPS Word", '', ReportFormat::Html, Out);
        exit(Tmp.Data.Length());
    end;

    // The size of a Pdf placeholder, held in a record field and read back (System Application's Email Message Attachment.Length).
    local procedure PdfSizeThroughField(): Integer
    var Att: Record "RPS Attachment"; R: Record "RPS Row"; Tmp: Record "RPS Row" temporary; Out: OutStream;
    begin
        R.DeleteAll();
        R.Id := 50; R.Insert();
        Tmp.Id := 9;
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"RPS Word", '', ReportFormat::Pdf, Out);
        Att.Init();
        Att.Id := 1;
        Att.Length := Tmp.Data.Length();
        Att.Insert();
        Att.Get(1);
        exit(Att.Length);
    end;

    // As System Application's Temp Blob.Length() returns Blob.Length through a procedure.
    local procedure Wrapped(): Integer begin exit(Size()); end;

    procedure FilterNotEqual(): Integer var R: Record "RPS Row"; N: Integer; begin N := Size(); R.SetFilter(Id, '<>%1', N); exit(R.Count()); end;
    procedure FilterGreater(): Integer var R: Record "RPS Row"; N: Integer; begin N := Size(); R.SetFilter(Id, '>%1', N); exit(R.Count()); end;
    procedure FilterLess(): Integer var R: Record "RPS Row"; N: Integer; begin N := Size(); R.SetFilter(Id, '<%1', N); exit(R.Count()); end;
    procedure RangeZeroToSize(): Integer var R: Record "RPS Row"; N: Integer; begin N := Size(); R.SetRange(Id, 0, N); exit(R.Count()); end;
    procedure RangeSizeFindFirst(): Boolean var R: Record "RPS Row"; N: Integer; begin N := Size(); R.SetRange(Id, N); exit(R.FindFirst()); end;
    procedure RangeSizeIsEmpty(): Boolean var R: Record "RPS Row"; begin R.SetRange(Id, Wrapped()); exit(R.IsEmpty()); end;
    procedure FieldRefSetRange(): Integer
    var R: Record "RPS Row"; RR: RecordRef; FR: FieldRef; N: Integer;
    begin
        N := Size();
        RR.Open(Database::"RPS Row");
        FR := RR.Field(1);
        FR.SetRange(N);
        exit(RR.Count());
    end;
    procedure FieldRefSetFilter(): Integer
    var RR: RecordRef; FR: FieldRef; N: Integer;
    begin
        N := Size();
        RR.Open(Database::"RPS Row");
        FR := RR.Field(1);
        FR.SetFilter('<>%1', N);
        exit(RR.Count());
    end;
    procedure DeleteAllBelowSize(): Integer
    var R: Record "RPS Row"; N: Integer;
    begin
        N := Size();
        R.SetFilter(Id, '<%1', N);
        R.DeleteAll();
        R.Reset();
        exit(R.Count());
    end;
    procedure GetBySize(): Boolean var R: Record "RPS Row"; begin exit(R.Get(Size())); end;
    procedure ValidateSize() var R: Record "RPS Row"; N: Integer; begin N := Size(); R.Validate(Id, N); end;

    procedure ListHoldsSize(): Boolean var L: List of [Integer]; begin L.Add(Size()); exit(L.Contains(93)); end;
    procedure ListContainsSize(): Boolean var L: List of [Integer]; N: Integer; begin N := Size(); L.Add(93); exit(L.Contains(N)); end;
    procedure ListIndexOfSize(): Integer var L: List of [Integer]; N: Integer; begin N := Size(); L.Add(93); exit(L.IndexOf(N)); end;
    procedure ListRemoveSize(): Boolean var L: List of [Integer]; N: Integer; begin N := Size(); L.Add(93); exit(L.Remove(N)); end;
    procedure ListGetBySize(): Text var L: List of [Text]; N: Integer; begin N := Size(); L.Add('a'); exit(L.Get(N)); end;
    procedure DictKeySize(): Boolean
    var D: Dictionary of [Integer, Text]; N: Integer;
    begin
        N := Size();
        D.Add(N, 'size');
        D.Add(93, 'other');
        exit(D.ContainsKey(93));
    end;
    procedure DictContainsKeySize(): Boolean var D: Dictionary of [Integer, Text]; N: Integer; begin N := Size(); D.Add(93, 'a'); exit(D.ContainsKey(N)); end;
    procedure DictValueSize(): Boolean var D: Dictionary of [Integer, Integer]; N: Integer; begin N := Size(); D.Add(1, N); exit(D.ContainsKey(1)); end;

    procedure FileLenInFilter(): Integer
    var R: Record "RPS Row"; F: File; Len: Integer;
    begin
        Size();
        Report.SaveAsHtml(Report::"RPS Word", 'out/rps.html');
        F.Open('out/rps.html');
        Len := F.Len();
        F.Close();
        R.SetRange(Id, Len);
        exit(R.Count());
    end;
    procedure DotNetArgument(): Text var S: DotNet DnString; N: Integer; begin N := Size(); S := 'abcdef'; exit(S.Substring(N)); end;

    // The size as a value of StrSubstNo, the text only logged as telemetry (System Application's EmailDispatcher.LogAttachments).
    procedure SubstLogged(): Boolean
    begin
        Session.LogMessage('0000CTS', StrSubstNo('Sending email with attachment file size: %1, Content type: %2', PdfSizeThroughField(), 'application/pdf'), Verbosity::Normal, DataClassification::SystemMetadata, TelemetryScope::ExtensionPublisher, 'Category', 'Email');
        exit(true);
    end;
    procedure SubstKeptAndLogged(): Text
    var T: Text;
    begin
        T := StrSubstNo('size %1', PdfSizeThroughField());
        Session.LogMessage('0000CTS', T, Verbosity::Normal, DataClassification::SystemMetadata, TelemetryScope::ExtensionPublisher, 'Category', 'Email');
        exit('kept');
    end;
    procedure SubstStrLen(): Integer begin exit(StrLen(StrSubstNo('size %1', PdfSizeThroughField()))); end;
    procedure SubstMessage() begin Message(StrSubstNo('size %1', PdfSizeThroughField())); end;
    procedure SubstError() begin Error(StrSubstNo('size %1', PdfSizeThroughField())); end;
    procedure SubstField(): Text begin exit(StrSubstNo('#1####', PdfSizeThroughField())); end;
    procedure SubstAsTemplate(): Text begin exit(StrSubstNo(PdfSizeThroughField(), 'x')); end;
    procedure MessageWithSize() begin Message('size %1', PdfSizeThroughField()); end;
    procedure FormatOfSize(): Text begin exit(Format(PdfSizeThroughField())); end;
    // Review round 1: the text is no value of Message, Error or Confirm, no Text[n] and no record field, with SQL counters inactive.
    procedure SubstAsMessageValue() begin Message('%1', StrSubstNo('size %1', PdfSizeThroughField())); end;
    procedure SubstAsErrorValue() begin Error('%1', StrSubstNo('size %1', PdfSizeThroughField())); end;
    procedure SubstAsConfirmValue(): Boolean begin exit(Confirm('%1', false, StrSubstNo('size %1', PdfSizeThroughField()))); end;
    procedure SubstIntoShortText(): Text var S: Text[5]; begin S := StrSubstNo('a long text of more than five %1', PdfSizeThroughField()); exit(S); end;
    procedure SubstIntoField()
    var Att: Record "RPS Attachment";
    begin
        Att.Txt := StrSubstNo('size %1', PdfSizeThroughField());
    end;
    // A Variant keeps the size itself (accepted 2026-12-24): every read of its value out of the Variant refuses.
    local procedure Held(): Variant var V: Variant; N: Integer; begin N := Size(); V := N; exit(V); end;
    procedure VarFormatCompared(): Boolean var T: Text; begin T := Format(Held()); exit(T = '93'); end;
    procedure VarFormatMessage() var T: Text; begin T := Format(Held()); Message(T); end;
    procedure VarFormatMessageValue() begin Message('%1', Format(Held())); end;
    procedure VarMessage() begin Message('%1', Held()); end;
    procedure VarEqualNumber(): Boolean var V: Variant; begin V := Held(); exit(V = 93); end;
    procedure VarGreaterNumber(): Boolean var V: Variant; begin V := Held(); exit(V > 93); end;
    procedure VarEqualVariant(): Boolean var V: Variant; W: Variant; begin V := Held(); W := 93; exit(V = W); end;
    procedure VarToInteger(): Boolean var N: Integer; begin N := Held(); exit(N = 93); end;
    procedure VarToDecimal(): Boolean var D: Decimal; begin D := Held(); exit(D < 93); end;
    procedure VarToText(): Boolean var T: Text; V: Variant; begin V := Held(); T := V; exit(T = '93'); end;
    procedure VarEvaluate(): Boolean var N: Integer; begin Evaluate(N, Format(Held())); exit(N = 93); end;
    procedure VarAboveZero(): Boolean var V: Variant; begin V := Held(); exit(V > 0); end;
    procedure VarPassedOn(): Boolean begin exit(ReadThere(Held())); end;
    local procedure ReadThere(V: Variant): Boolean var N: Integer; begin N := V; exit(N = 93); end;
    procedure VarPassedOnCompared(): Boolean begin exit(CompareThere(Held())); end;
    local procedure CompareThere(V: Variant): Boolean begin exit(V = 93); end;
    procedure VarPassedOnFormatted(): Boolean begin exit(FormatThere(Held())); end;
    local procedure FormatThere(V: Variant): Boolean begin exit(Format(V) = '93'); end;
    procedure SubstOrdinary(): Text begin exit(StrSubstNo('size %1', 5)); end;

    // Neighbors that keep their answers: an ordinary number in the same filter and List after a size was made, the size against
    // 0, and the type of a Variant that holds it (Library Assert's AreNotEqual asks it).
    procedure OrdinaryNumbersStillAnswer(): Text
    var R: Record "RPS Row"; L: List of [Integer]; N: Integer; V: Variant;
    begin
        N := Size();
        R.SetFilter(Id, '<>%1', 150);
        L.Add(93);
        V := N;
        exit(Format(R.Count()) + '|' + Format(L.Contains(93)) + '|' + Format(N > 0) + '|' + Format(V.IsInteger()));
    end;
}
"#;

fn run(proc: &str) -> Result<Value, Signal> {
    Built::from_source(SRC).run_in("RPS Tests", proc)
}

const SIZE: &str = "the byte size of a placeholder";

#[test]
fn report_placeholder_size_is_refused_as_a_filter_value() {
    for p in [
        "FilterNotEqual",
        "FilterGreater",
        "FilterLess",
        "RangeZeroToSize",
        "RangeSizeFindFirst",
        "RangeSizeIsEmpty",
        "FieldRefSetRange",
        "FieldRefSetFilter",
        "DeleteAllBelowSize",
        "GetBySize",
        "ValidateSize",
        "FileLenInFilter",
    ] {
        match run(p) {
            Err(Signal::Unsupported(why)) => assert!(why.contains(SIZE), "{p}: {why}"),
            other => panic!("{p}: expected the size to be refused, got {other:?}"),
        }
    }
}

#[test]
fn report_placeholder_size_is_refused_as_a_list_or_dictionary_element_key_or_index() {
    for p in [
        "ListHoldsSize",
        "ListContainsSize",
        "ListIndexOfSize",
        "ListRemoveSize",
        "ListGetBySize",
        "DictKeySize",
        "DictContainsKeySize",
        "DictValueSize",
    ] {
        match run(p) {
            Err(Signal::Unsupported(why)) => assert!(why.contains(SIZE), "{p}: {why}"),
            other => panic!("{p}: expected the size to be refused, got {other:?}"),
        }
    }
}

#[test]
fn report_placeholder_size_is_refused_as_a_dotnet_argument() {
    match run("DotNetArgument") {
        Err(Signal::Unsupported(why)) => assert!(why.contains(SIZE), "{why}"),
        other => panic!("expected the size to be refused, got {other:?}"),
    }
}

#[test]
fn report_placeholder_size_in_a_variant_gives_no_value() {
    // Not a read of the number: the same type error as for any Integer in a Variant. 0 is the one value the size is compared with.
    match run("VarToText") {
        Err(Signal::Error(e)) => assert_eq!(e.code, "TypeConversion"),
        other => panic!("VarToText: {other:?}"),
    }
    assert!(matches!(run("VarAboveZero"), Ok(Value::Boolean(true))));
}

#[test]
fn report_placeholder_size_in_a_variant_is_refused_at_every_read() {
    for p in [
        "VarFormatCompared",
        "VarFormatMessage",
        "VarFormatMessageValue",
        "VarMessage",
        "VarEqualNumber",
        "VarGreaterNumber",
        "VarEqualVariant",
        "VarToInteger",
        "VarToDecimal",
        "VarEvaluate",
        "VarPassedOn",
        "VarPassedOnCompared",
        "VarPassedOnFormatted",
    ] {
        match run(p) {
            Err(Signal::Unsupported(why)) => assert!(why.contains(SIZE), "{p}: {why}"),
            other => panic!("{p}: expected the size to be refused, got {other:?}"),
        }
    }
}

#[test]
fn report_placeholder_size_leaves_ordinary_numbers_and_the_comparison_with_0() {
    assert_eq!(al_testkit::text(run("OrdinaryNumbersStillAnswer")), "2|Yes|Yes|Yes");
}

// Corpus has no case that hands BC's size to StrSubstNo; the digits are unknown and the result is a marked text that no text function
// reads, so it may go to telemetry (as a formatted SQL counter value does, corpus:"LT BL Sql Counters"/P6924_Counters_FormattedInTelemetryDimension_NoError).
// Format(Integer) never raises (corpus:"LT ScT Fmt Integer"/Integer_Extremes).
#[test]
fn report_placeholder_size_in_strsubstno_only_logged_runs() {
    assert!(matches!(run("SubstLogged"), Ok(Value::Boolean(true))));
    assert_eq!(al_testkit::text(run("SubstKeptAndLogged")), "kept");
    assert_eq!(al_testkit::text(run("SubstOrdinary")), "size 5");
}

#[test]
fn report_placeholder_size_in_strsubstno_is_refused_where_its_digits_would_be_read() {
    // `Format` of the size is the size text itself (al-runner issue 11423).
    assert_eq!(al_testkit::text(run("FormatOfSize")), "\u{FDD5}");
    for p in [
        "SubstStrLen",
        "SubstMessage",
        "SubstError",
        "SubstField",
        "SubstAsTemplate",
        "MessageWithSize",
        "SubstAsMessageValue",
        "SubstAsErrorValue",
        "SubstAsConfirmValue",
        "SubstIntoShortText",
        "SubstIntoField",
    ] {
        match run(p) {
            Err(Signal::Unsupported(_)) => {}
            other => panic!("{p}: expected a refusal, got {other:?}"),
        }
    }
}
