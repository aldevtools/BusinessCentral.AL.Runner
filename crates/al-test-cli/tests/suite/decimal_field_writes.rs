//! Which writes past the range of a record Decimal field carry the mark of assumption `decimal-field-write-range`
//! (al-builtins `ops/decimal_overflow/field_range.rs`, al-vm `var_decimal_field.rs`). The values are corpus cells; the
//! corpus cannot see the marks. A write a pinned cell shows raises without a mark, every other write raises with it:
//! corpus:"LT DOX Var Tests" has `X := V` and `X += V` through a `var` argument, and no cell with `X -= V`, a callee with
//! an attribute, a second write, `TempRow.Amount *= 2`, or `:=` or `+=` into a field of a global record.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50100 "VD Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 50103 "VD Tests"
{
    Subtype = Test;

    var
        GRow: Record "VD Row";

    local procedure SetTo(var X: Decimal; V: Decimal) begin X := V; end;
    local procedure AddTo(var X: Decimal; V: Decimal) begin X += V; end;
    local procedure SubFrom(var X: Decimal; V: Decimal) begin X -= V; end;
    local procedure SetTwice(var X: Decimal; V: Decimal) begin X := 5; X := V; end;
    [NonDebuggable]
    local procedure SetToNonDebuggable(var X: Decimal; V: Decimal) begin X := V; end;

    local procedure Check(Row: Record "VD Row"; Want: Decimal)
    begin
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('code %1', GetLastErrorCode());
        if Row.Amount <> Want then
            Error('field %1', Row.Amount);
    end;

    [Test] procedure Set() var Row: Record "VD Row"; begin Row.Amount := 1; asserterror SetTo(Row.Amount, 10000000000000000.0); Check(Row, 1); end;
    [Test] procedure Add() var Row: Record "VD Row"; begin Row.Amount := 1; asserterror AddTo(Row.Amount, 10000000000000000.0); Check(Row, 1); end;
    [Test] procedure Sub() var Row: Record "VD Row"; begin Row.Amount := 1; asserterror SubFrom(Row.Amount, 10000000000000000.0); Check(Row, 1); end;
    [Test] procedure Twice() var Row: Record "VD Row"; begin Row.Amount := 1; asserterror SetTwice(Row.Amount, 10000000000000000.0); Check(Row, 5); end;
    [Test] procedure NonDebuggableCallee() var Row: Record "VD Row"; begin Row.Amount := 1; asserterror SetToNonDebuggable(Row.Amount, 10000000000000000.0); Check(Row, 1); end;
    [Test] procedure ExplicitTimes() var TempRow: Record "VD Row" temporary; begin TempRow.Amount := 900000000000000.0; asserterror TempRow.Amount := TempRow.Amount * 2; Check(TempRow, 900000000000000.0); end;
    [Test] procedure CompoundTimes() var TempRow: Record "VD Row" temporary; begin TempRow.Amount := 900000000000000.0; asserterror TempRow.Amount *= 2; Check(TempRow, 900000000000000.0); end;
    [Test] procedure GlobalAssign() begin GRow.Amount := 1; asserterror GRow.Amount := 10000000000000000.0; Check(GRow, 1); end;
    [Test] procedure GlobalPlus() begin GRow.Amount := 1; asserterror GRow.Amount += 10000000000000000.0; Check(GRow, 1); end;
    [Test] procedure GlobalVar() begin GRow.Amount := 1; asserterror SetTo(GRow.Amount, 10000000000000000.0); Check(GRow, 1); end;
}
"#;

#[test]
fn only_a_write_without_a_pinned_cell_carries_the_mark() {
    let all = al_testkit::outcomes_and_marks_in(SRC, "VD Tests");
    let flagged = |test: &str| {
        let (_, outcome, marks) = all.iter().find(|(n, ..)| n == test).expect(test);
        assert_eq!(*outcome, Outcome::Pass, "{test}");
        marks.contains(&Assumption::DecimalFieldWriteRange)
    };
    for test in ["Set", "Add", "ExplicitTimes", "GlobalVar"] {
        assert!(!flagged(test), "{test}");
    }
    for test in [
        "Sub",
        "Twice",
        "NonDebuggableCallee",
        "CompoundTimes",
        "GlobalAssign",
        "GlobalPlus",
    ] {
        assert!(flagged(test), "{test}");
    }
}

/// A DotNet member writes the parameter by reference (`System.Decimal.TryParse` through the sidecar) before a `:=` past the
/// range: the parameter stays bound to the field, so the `:=` raises. The by-reference write itself is not checked (no cell).
const DOTNET_SRC: &str = r#"
dotnet { assembly("mscorlib") { type("System.Decimal"; VdDnDecimal) { } } }

table 50100 "VD Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 50101 "VD DotNet"
{
    local procedure DotNetSameThenPast(var X: Decimal; V: Decimal)
    var
        D: DotNet VdDnDecimal;
    begin
        D.TryParse('1', X);
        X := V;
    end;

    procedure Cell(): Boolean
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        asserterror DotNetSameThenPast(Row.Amount, 10000000000000000.0);
        exit((GetLastErrorCode() = 'OutsidePermittedRange') and (Row.Amount = 1));
    end;
}
"#;

#[test]
fn a_write_past_the_range_after_a_dotnet_by_reference_write_raises() {
    let Some(h) = super::dotnet_typed_values::host() else {
        return;
    };
    let l = al_testkit::compile(DOTNET_SRC);
    let cfg = al_vm::dotnet::DotNetConfig {
        host: h,
        ..Default::default()
    };
    let oi = l.program.objects.iter().position(|o| o.name == "VD DotNet").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "Cell")
        .unwrap();
    let engine = al_vm::Engine::with_dotnet(l.program.clone(), al_testkit::blocked(&l), cfg);
    let mut s = al_vm::Session::new(engine);
    let inst = s.instance(oi);
    let got = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    assert!(matches!(got, Ok(al_builtins::value::Value::Boolean(true))), "{got:?}");
}

/// The shapes around a stored Decimal past its range that are refused (assumption `stored-decimal-range`, corpus PR 3342):
/// - a Get or a Count of one stored row by its primary key while the error of an Insert is pending: BC's answer depends on the
///   rows it holds from earlier reads (`Insert_NextReadOfOneRow_PastRange`);
/// - a second pending error, in another table: BC keeps one per table (`Insert_TwoTables_PastRange`);
/// - a Modify of a changed row with a subscriber around it, and OutStream.Write under a language with its own text: not measured.
#[test]
fn the_refused_shapes_around_a_stored_decimal_past_the_range() {
    const SRC: &str = r#"
table 50100 "SD Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } field(3; Other; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50101 "SD Two" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50102 "SD Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 50102 "SD Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"SD Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "SD Row") begin end;
}

codeunit 50103 "SD Tests"
{
    Subtype = Test;

    local procedure Past(var Row: Record "SD Row")
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Amount := 999999999999999.99;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.CalcSums(Amount);
        Row.Id := 3;
    end;

    local procedure Stale(var Row: Record "SD Row")
    var
        Other: Record "SD Row";
    begin
        Past(Row);
        Commit();
        Row.Get(1);
        Other.Get(1);
        Other.Other := 1;
        Other.Modify();
        Commit();
        Row.CalcSums(Amount);
    end;

    local procedure CheckRange()
    begin
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test] procedure GetOne() var Row: Record "SD Row"; begin Past(Row); Row.Insert(); if Row.Get(1) then; end;
    [Test] procedure CountOne() var Row: Record "SD Row"; begin Past(Row); Row.Insert(); Row.SetRange(Id, 1); if Row.Count() > 0 then; end;
    [Test] procedure CountAll() var Row: Record "SD Row"; begin Past(Row); Row.Insert(); asserterror if Row.Count() > 0 then; CheckRange(); end;
    [Test] procedure TwoTables() var Row: Record "SD Row"; Two: Record "SD Two"; begin Past(Row); Row.Insert(); Two.Id := 1; Two.Insert(); Two.Insert(); end;
    [Test] procedure StalePlain() var Row: Record "SD Row"; begin Stale(Row); asserterror Row.Modify(); CheckRange(); end;
    [Test] procedure StaleSubscribed() var Row: Record "SD Row"; Subs: Codeunit "SD Subs"; begin Stale(Row); BindSubscription(Subs); asserterror Row.Modify(); end;
    [Test] procedure StreamEnglish() var Row: Record "SD Row"; Blob: Record "SD Blob"; O: OutStream; begin Past(Row); Blob.Data.CreateOutStream(O); asserterror O.Write(Row.Amount); CheckRange(); end;
    [Test] procedure StreamGerman() var Row: Record "SD Row"; Blob: Record "SD Blob"; O: OutStream; begin Past(Row); Blob.Data.CreateOutStream(O); GlobalLanguage(1031); asserterror O.Write(Row.Amount); end;
}
"#;
    let all = al_testkit::outcomes_and_marks_in(SRC, "SD Tests");
    let of = |test: &str| &all.iter().find(|(n, ..)| n == test).expect(test).1;
    for (test, text) in [
        ("GetOne", "while the range error of an Insert into it is deferred"),
        ("CountOne", "while the range error of an Insert into it is deferred"),
        ("TwoTables", "while that of an Insert into another table is"),
        ("StaleSubscribed", "with trigger code or subscribers"),
        ("StreamGerman", "under a global language other than English"),
    ] {
        let outcome = format!("{:?}", of(test));
        assert!(outcome.contains(text), "{test}: {outcome}");
    }
    for test in ["CountAll", "StalePlain", "StreamEnglish"] {
        assert_eq!(*of(test), Outcome::Pass, "{test}");
    }
}
