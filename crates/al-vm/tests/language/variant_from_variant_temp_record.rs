//! A Variant assigned from another Variant that holds a temporary record (al-runner issues 8070 and 12399): both hold one
//! table. The cells of corpus:"LT VFV Tests" (codeunit 96471) run clean; a read or write of the rows after any other such move
//! is flagged with assumption `variant-move-keeps-table`. A record put into a Variant from a record variable is a by-value
//! copy (corpus:"PW Record Misc Probe"/TempRecord_AssignedToVariantVariable).

use al_testkit::text;

const SRC: &str = r#"
table 69890 "VVT Line"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }

    procedure CopyInTable(P: Variant): Integer
    var
        V: Variant;
        RecRef: RecordRef;
    begin
        V := P;
        RecRef.GetTable(V);
        exit(RecRef.Count());
    end;
}
codeunit 69891 Lines
{
    var
        TempG: Record "VVT Line" temporary;

    procedure BuildLines(): Variant
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Amount := 10;
        TempLine.Insert();
        TempLine."Entry No." := 2;
        TempLine.Amount := 5;
        TempLine.Insert();
        exit(TempLine);
    end;

    procedure Wrap(var T: Record "VVT Line" temporary): Variant
    begin
        exit(T);
    end;

    procedure Echo(P: Variant): Variant
    begin
        exit(P);
    end;

    procedure BuildGlobal(): Variant
    begin
        TempG."Entry No." := 1;
        TempG.Insert();
        exit(TempG);
    end;

    procedure BuildWithReadIsolation(): Variant
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        TempLine.ReadIsolation := IsolationLevel::UpdLock;
        exit(TempLine);
    end;

    procedure BuildWithLoadFields(): Variant
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        TempLine.SetLoadFields(Amount);
        exit(TempLine);
    end;

    procedure InsertThrough(L: Variant)
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(L);
        RecRef.Field(1).Value := 9;
        RecRef.Insert();
    end;

    procedure BuildStored(): Variant
    var
        Line: Record "VVT Line";
    begin
        Line.DeleteAll();
        Line."Entry No." := 7;
        Line.Insert();
        exit(Line);
    end;

    procedure BuildFiltered(): Variant
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        TempLine."Entry No." := 2;
        TempLine.Insert();
        TempLine.SetRange("Entry No.", 2);
        exit(TempLine);
    end;

    procedure InsertNo(L: Variant; No: Integer)
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(L);
        RecRef.Field(1).Value := No;
        RecRef.Insert();
    end;

    procedure Filters(L: Variant): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(L);
        exit(RecRef.GetFilters());
    end;

    procedure CountRows(L: Variant): Integer
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(L);
        exit(RecRef.Count());
    end;

    procedure SumThroughEvent(L: Variant) Total: Decimal
    var
        IsHandled: Boolean;
    begin
        OnSumLines(L, Total, IsHandled);
        if not IsHandled then
            Error('OnSumLines was not handled.');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSumLines(var TempLines: Record "VVT Line" temporary; var Total: Decimal; var IsHandled: Boolean)
    begin
    end;
}
codeunit 69892 Subscriber
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Lines, OnSumLines, '', false, false)]
    local procedure SumLines(var TempLines: Record "VVT Line" temporary; var Total: Decimal; var IsHandled: Boolean)
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine.Copy(TempLines, true);
        if TempLine.FindSet() then
            repeat
                Total += TempLine.Amount;
            until TempLine.Next() = 0;
        IsHandled := true;
    end;
}
codeunit 69894 Storage
{
    var
        Values: array[10] of Variant;
        N: Integer;

    procedure Enqueue(V: Variant)
    begin
        N += 1;
        Values[N] := V;
    end;

    procedure PeekCount(): Integer
    var
        V: Variant;
        RecRef: RecordRef;
    begin
        V := Values[N];
        RecRef.GetTable(V);
        exit(RecRef.Count());
    end;

    procedure ElementCount(): Integer
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Values[N]);
        exit(RecRef.Count());
    end;

    procedure Dequeue(var V: Variant)
    begin
        V := Values[N];
        N -= 1;
    end;
}
interface "VVT Source"
{
    procedure Get(): Variant;
}
codeunit 69895 "VVT Impl" implements "VVT Source"
{
    procedure Get(): Variant
    var
        L: Codeunit Lines;
    begin
        exit(L.BuildLines());
    end;
}
codeunit 69896 "Not A Test"
{
    var
        L: Codeunit Lines;

    procedure CopyAndCount(): Integer
    var
        V: Variant;
    begin
        V := L.BuildLines();
        exit(L.CountRows(V));
    end;
}
codeunit 69893 T
{
    Subtype = Test;

    var
        L: Codeunit Lines;
        G: Variant;
        GI: Variant;

    // C1_ResultIntoLocalVariant, the reporter's ReturnValueStoredInVariantVariable.
    procedure ReturnValueStored(): Text
    var
        TheLines: Variant;
    begin
        TheLines := L.BuildLines();
        exit(Format(L.CountRows(TheLines)));
    end;

    procedure ReturnValueStoredThroughEvent(): Text
    var
        TheLines: Variant;
    begin
        TheLines := L.BuildLines();
        exit(Format(L.SumThroughEvent(TheLines)));
    end;

    // C1 in a [Test] method: the count comes back as the error text.
    [Test]
    procedure InTestMethod()
    var
        TheLines: Variant;
    begin
        TheLines := L.BuildLines();
        Error(Format(L.CountRows(TheLines)));
    end;

    // C2_ByValueParameterIntoLocalVariant, the reporter's VariantParameterCopiedToVariantVariable.
    procedure ParameterCopied(): Text
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        TempLine."Entry No." := 2;
        TempLine.Insert();
        exit(CountParameterAndCopy(TempLine));
    end;

    local procedure CountParameterAndCopy(P: Variant): Text
    var
        V: Variant;
    begin
        V := P;
        exit(Format(L.CountRows(P)) + '/' + Format(L.CountRows(V)));
    end;

    // C3_VarParameterIntoLocalVariant.
    procedure FromVarParameter(): Text
    var
        W: Variant;
    begin
        W := L.BuildLines();
        exit(CopyVarParameter(W));
    end;

    local procedure CopyVarParameter(var P: Variant): Text
    var
        V: Variant;
    begin
        V := P;
        exit(Format(L.CountRows(V)));
    end;

    // C4_LocalVariantIntoLocalVariant.
    procedure FromLocalVariant(): Text
    var
        W: Variant;
        V: Variant;
    begin
        W := L.BuildLines();
        V := W;
        exit(Format(L.CountRows(V)) + '/' + Format(L.CountRows(W)));
    end;

    // C5_ResultIntoGlobalVariant.
    procedure IntoGlobal(): Text
    begin
        G := L.BuildLines();
        exit(Format(L.CountRows(G)));
    end;

    // C6_WriteThroughEitherSide: one table for both holders.
    procedure WriteThroughEitherSide(): Text
    var
        W: Variant;
        V: Variant;
    begin
        W := L.BuildLines();
        V := W;
        L.InsertNo(V, 3);
        L.InsertNo(W, 4);
        exit(Format(L.CountRows(W)) + '/' + Format(L.CountRows(V)));
    end;

    // C7_FilteredTemporaryRecord: the filter travels.
    procedure FilteredResult(): Text
    var
        V: Variant;
    begin
        V := L.BuildFiltered();
        exit(Format(L.CountRows(V)) + ' ' + L.Filters(V));
    end;

    // C9_TargetAlreadyHoldsAValue.
    procedure IntoAssignedVariant(): Text
    var
        V: Variant;
        I: Integer;
    begin
        I := 7;
        V := I;
        V := L.BuildLines();
        exit(Format(L.CountRows(V)));
    end;

    // The target holds nothing after Clear, as C1's.
    procedure ClearedTarget(): Text
    var
        V: Variant;
    begin
        V := 5;
        Clear(V);
        V := L.BuildLines();
        exit(Format(L.CountRows(V)));
    end;

    procedure SharedThenCallerReads(): Text
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        CountParameterAndCopy(TempLine);
        exit(Format(TempLine.Count()));
    end;

    procedure RecordIntoVariant(): Text
    var
        TempLine: Record "VVT Line" temporary;
        V: Variant;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        V := TempLine;
        exit(Format(L.CountRows(V)));
    end;

    // C8_StoredRecord.
    procedure StoredReturnValue(): Text
    var
        V: Variant;
    begin
        V := L.BuildStored();
        exit(Format(L.CountRows(V)));
    end;

    procedure IntegerReturnValue(): Text
    var
        V: Variant;
        W: Variant;
        I: Integer;
    begin
        I := 4;
        W := I;
        V := W;
        exit(Format(V));
    end;

    procedure FromLocalCodeunitVariable(): Text
    var
        Lc: Codeunit Lines;
        V: Variant;
    begin
        V := Lc.BuildLines();
        exit(Format(L.CountRows(V)));
    end;

    procedure InTableProcedure(): Text
    var
        TempLine: Record "VVT Line" temporary;
        Other: Record "VVT Line";
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        exit(Format(Other.CopyInTable(TempLine)));
    end;

    procedure InNormalCodeunit(): Text
    var
        N: Codeunit "Not A Test";
    begin
        exit(Format(N.CopyAndCount()));
    end;

    procedure FilteredParameter(): Text
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        TempLine."Entry No." := 2;
        TempLine.Insert();
        TempLine.SetRange("Entry No.", 2);
        exit(CopyParameter(TempLine));
    end;

    local procedure CopyParameter(P: Variant): Text
    var
        V: Variant;
    begin
        V := P;
        exit(Format(L.CountRows(V)));
    end;

    procedure FromGlobal(): Text
    var
        V: Variant;
    begin
        G := L.BuildLines();
        V := G;
        exit(Format(L.CountRows(V)));
    end;

    procedure IntoGlobalHoldingInteger(): Text
    var
        I: Integer;
    begin
        I := 7;
        GI := I;
        GI := L.BuildLines();
        exit(Format(L.CountRows(GI)));
    end;

    procedure FromWrap(): Text
    var
        TempLine: Record "VVT Line" temporary;
        V: Variant;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        V := L.Wrap(TempLine);
        exit(Format(L.CountRows(V)));
    end;

    procedure FromEcho(): Text
    var
        TempLine: Record "VVT Line" temporary;
        V: Variant;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        V := L.Echo(TempLine);
        exit(Format(L.CountRows(V)));
    end;

    procedure FromCalleeGlobal(): Text
    var
        V: Variant;
    begin
        V := L.BuildGlobal();
        exit(Format(L.CountRows(V)));
    end;

    procedure WithReadIsolation(): Text
    var
        V: Variant;
    begin
        V := L.BuildWithReadIsolation();
        exit(Format(L.CountRows(V)));
    end;

    procedure WithLoadFields(): Text
    var
        V: Variant;
    begin
        V := L.BuildWithLoadFields();
        exit(Format(L.CountRows(V)));
    end;

    procedure IntoArrayElement(): Text
    var
        A: array[2] of Variant;
    begin
        A[1] := L.BuildLines();
        exit(Format(L.CountRows(A[1])));
    end;

    procedure InTryFunction(): Text
    var
        Got: Text;
    begin
        if CopyInTry(Got) then;
        exit(Got);
    end;

    [TryFunction]
    local procedure CopyInTry(var Got: Text)
    var
        V: Variant;
    begin
        V := L.BuildLines();
        Got := Format(L.CountRows(V));
    end;

    procedure FromTernary(): Text
    var
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        exit(CopyTernary(TempLine, true));
    end;

    local procedure CopyTernary(P: Variant; Flag: Boolean): Text
    var
        V: Variant;
    begin
        V := Flag ? P : P;
        exit(Format(L.CountRows(V)));
    end;

    procedure FromInterfaceMethod(): Text
    var
        Impl: Codeunit "VVT Impl";
        S: Interface "VVT Source";
        V: Variant;
    begin
        S := Impl;
        V := S.Get();
        exit(Format(L.CountRows(V)));
    end;

    procedure FieldsOfArrayElement(): Text
    var
        A: array[2] of Variant;
        TempLine: Record "VVT Line" temporary;
    begin
        A[1] := L.BuildLines();
        TempLine := A[1];
        exit(Format(TempLine."Entry No.") + '/' + Format(TempLine.Amount));
    end;

    procedure EnqueueDequeueField(): Text
    var
        S: Codeunit Storage;
        TempLine: Record "VVT Line" temporary;
        Back: Record "VVT Line" temporary;
        V: Variant;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        TempLine."Entry No." := 2;
        TempLine.Insert();
        S.Enqueue(TempLine);
        S.Dequeue(V);
        Back := V;
        exit(Format(Back."Entry No."));
    end;

    procedure WriteToUnmeasuredCopy(): Text
    var
        A: array[2] of Variant;
    begin
        A[1] := L.BuildLines();
        L.InsertThrough(A[1]);
        exit('written');
    end;

    procedure ElementIntoCalleeLocal(): Text
    var
        S: Codeunit Storage;
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        S.Enqueue(TempLine);
        exit(Format(S.PeekCount()));
    end;

    procedure ElementRead(): Text
    var
        S: Codeunit Storage;
        TempLine: Record "VVT Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        S.Enqueue(TempLine);
        exit(Format(S.ElementCount()));
    end;

    procedure EnqueueDequeueRows(): Text
    var
        S: Codeunit Storage;
        TempLine: Record "VVT Line" temporary;
        V: Variant;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        S.Enqueue(TempLine);
        S.Dequeue(V);
        exit(Format(L.CountRows(V)));
    end;
}
interface "VVT Reader"
{
    procedure Rows(P: Variant): Integer;
}
codeunit 69897 "VVT Reader Impl" implements "VVT Reader"
{
    procedure Rows(P: Variant): Integer
    var
        R: RecordRef;
    begin
        R.GetTable(P);
        exit(R.Count());
    end;
}
codeunit 69898 Keep
{
    SingleInstance = true;

    var
        Temp: Record "VVT Line" temporary;
        V: Variant;
        W: Variant;

    // V is "assigned", so W gets a table of its own.
    procedure Assign()
    begin
        Clear(V);
        Clear(W);
        V := Temp;
        W := V;
    end;

    procedure InsertV()
    begin
        Ins(V);
    end;

    procedure InsertW()
    begin
        Ins(W);
    end;

    procedure AssignAfterInsert()
    begin
        V := Temp;
        Ins(V);
        W := V;
    end;

    procedure RowsV(): Text
    begin
        exit(Format(N(V)));
    end;

    procedure RowsW(): Text
    begin
        exit(Format(N(W)));
    end;

    procedure RowsTemp(): Text
    begin
        exit(Format(Temp.Count()));
    end;

    procedure InsertTemp()
    begin
        Temp."Entry No." += 100;
        Temp.Insert();
    end;

    procedure InsertThroughMove()
    begin
        InsertMoved(Temp);
    end;

    local procedure InsertMoved(P: Variant)
    begin
        W := P;
        Ins(W);
    end;

    procedure OnlyInsertThroughMove()
    begin
        OnlyInsertMoved(Temp);
    end;

    local procedure OnlyInsertMoved(P: Variant)
    var
        R: RecordRef;
    begin
        W := P;
        R.GetTable(W);
        R.Field(1).Value := 5;
        R.Insert();
    end;

    procedure ReadThroughMove()
    begin
        ReadMoved(Temp);
    end;

    local procedure ReadMoved(P: Variant)
    begin
        W := P;
        N(W);
    end;

    procedure RecordParameterIntoInterface(): Text
    begin
        exit(InterfaceRows(V));
    end;

    local procedure InterfaceRows(var T: Record "VVT Line" temporary): Text
    var
        Impl: Codeunit "VVT Reader Impl";
        Reader: Interface "VVT Reader";
    begin
        Reader := Impl;
        exit(Format(Reader.Rows(T)));
    end;

    procedure RecordParameterAsResult(): Text
    begin
        W := Wrap(V);
        exit(Format(N(W)));
    end;

    local procedure Wrap(var T: Record "VVT Line" temporary): Variant
    begin
        exit(T);
    end;

    local procedure Ins(var P: Variant)
    var
        R: RecordRef;
    begin
        R.GetTable(P);
        R.Field(1).Value := R.Count() + 1;
        R.Insert();
    end;

    local procedure N(var P: Variant): Integer
    var
        R: RecordRef;
    begin
        R.GetTable(P);
        exit(R.Count());
    end;
}
"#;

/// Runs `routine` of codeunit `T` and returns its text and whether it marked any assumption.
fn run(routine: &str) -> (String, bool) {
    al_builtins::assumptions::clear_hits();
    let got = text(al_testkit::run_in(SRC, "T", routine));
    (got, marked())
}

fn marked() -> bool {
    !al_builtins::assumptions::take_hits().is_empty()
}

/// The reporter's three failing tests (al-runner issue 8070; real Business Central passes all of them), the probe's C1
/// and C2.
#[test]
fn the_reporters_shapes_keep_the_temporary_rows() {
    assert_eq!(run("ReturnValueStored"), ("2".into(), false));
    assert_eq!(run("ReturnValueStoredThroughEvent"), ("15".into(), false));
    assert_eq!(run("ParameterCopied"), ("2/2".into(), false));
}

/// The other cells of corpus:"LT VFV Tests" (codeunit 96471): a var parameter (C3), a
/// local (C4), a global target (C5), a filtered record (C7), a target holding an Integer (C9); C1 in a `[Test]` method.
#[test]
fn the_probes_cells_keep_the_temporary_rows() {
    assert_eq!(run("FromVarParameter"), ("2".into(), false));
    assert_eq!(run("FromLocalVariant"), ("2/2".into(), false));
    assert_eq!(run("IntoGlobal"), ("2".into(), false));
    assert_eq!(run("FilteredResult"), ("1 Entry No.: 2".into(), false));
    assert_eq!(run("IntoAssignedVariant"), ("2".into(), false));
    assert_eq!(run("ClearedTarget"), ("2".into(), false));
    al_builtins::assumptions::clear_hits();
    match al_testkit::run_in(SRC, "T", "InTestMethod") {
        Err(al_builtins::native::Signal::Error(e)) => assert_eq!(e.message, "2"),
        other => panic!("InTestMethod: {other:?}"),
    }
    assert!(!marked());
}

/// C6: one table for both holders, a write through either shows through the other; the caller's record reads it too.
#[test]
fn both_holders_share_one_table() {
    assert_eq!(run("WriteThroughEitherSide"), ("4/4".into(), false));
    assert_eq!(run("SharedThenCallerReads"), ("1".into(), false));
}

/// Main's results: a record variable into a Variant is a copy over an empty table (corpus:"PW Record Misc Probe"/TempRecord_AssignedToVariantVariable), a stored
/// record keeps reading the stored rows (C8), a value that is no record is copied.
#[test]
fn shapes_outside_the_cells_keep_mains_result() {
    assert_eq!(run("RecordIntoVariant"), ("0".into(), false));
    assert_eq!(run("StoredReturnValue"), ("1".into(), false));
    assert_eq!(run("IntegerReturnValue"), ("4".into(), false));
}

/// The moves corpus:"LT VFV Tests" does not have keep the rows too, on assumption `variant-move-keeps-table`. Each value is a
/// step the probe app tests/neighbors/variant-temp-record-moves measured on BC; its test is named beside the routine.
#[test]
fn the_other_moves_keep_the_rows_on_the_assumption() {
    for (routine, rows) in [
        ("FromLocalCodeunitVariable", "2"),   // H11
        ("InTableProcedure", "1"),            // TableTrigger
        ("InNormalCodeunit", "2"),            // H00
        ("FilteredParameter", "1"),           // H03: the filter goes along
        ("FromGlobal", "2"),                  // H02
        ("IntoGlobalHoldingInteger", "2"),    // H07, H23
        ("FromWrap", "1"),                    // H17
        ("FromEcho", "1"),                    // H13
        ("FromCalleeGlobal", "1"),            // H17
        ("WithReadIsolation", "1"),           // M07
        ("WithLoadFields", "1"),              // E15
        ("IntoArrayElement", "2"),            // T_GlobalAndArray
        ("FromTernary", "1"),                 // H12
        ("FromInterfaceMethod", "2"),         // H10
        ("InTryFunction", "2"),               // H00
        ("EnqueueDequeueRows", "1"),          // H16, H06, M02
        ("ElementIntoCalleeLocal", "1"),      // H16, H06, H05
        ("ElementRead", "1"),                 // H16, H06
        ("WriteToUnmeasuredCopy", "written"), // M06
    ] {
        assert_eq!(run(routine), (rows.into(), true), "{routine}");
    }
}

/// Runs the routines on one instance of codeunit `Keep`, as tests that follow each other use a single instance codeunit: the
/// text of the last one (empty when it returns none) and whether it alone marked an assumption.
fn last(routines: &[&str]) -> (String, bool) {
    let mut built = al_testkit::Built::from_source(SRC);
    let instance = built.session.instance(built.routine_in("Keep", routines[0]).0);
    let mut end = (String::new(), false);
    for routine in routines {
        al_builtins::assumptions::clear_hits();
        let (object, index) = built.routine_in("Keep", routine);
        let (value, _) = (built.session.call(object, index, instance.clone(), vec![]))
            .unwrap_or_else(|e| panic!("{routine} of {routines:?}: {e:?}"));
        let returns_text = matches!(value, al_builtins::value::Value::Text(..));
        end = (if returns_text { text(Ok(value)) } else { String::new() }, marked());
    }
    end
}

/// An "assigned" Variant (cells E01-E07 of the neighbor app): two empty tables look like one, so only an Insert, or rows from
/// before the move, show the assumption.
#[test]
fn an_assigned_variant_is_flagged_when_a_row_shows_it() {
    assert_eq!(last(&["Assign", "RowsW"]), ("0".into(), false));
    assert!(last(&["Assign", "InsertW"]).1);
    assert!(last(&["Assign", "InsertV"]).1);
    assert_eq!(last(&["AssignAfterInsert", "RowsW"]), ("0".into(), true));
    assert_eq!(last(&["AssignAfterInsert", "RowsV"]), ("1".into(), false));
}

/// Rows written on the assumption keep it: a later test that reads them through a record no move flagged is a flagged pass
/// too. A read on the assumption leaves no mark at the rows.
#[test]
fn rows_written_on_the_assumption_flag_a_later_test() {
    assert_eq!(last(&["InsertThroughMove", "RowsTemp"]), ("1".into(), true));
    assert_eq!(last(&["OnlyInsertThroughMove", "RowsTemp"]), ("1".into(), true));
    assert_eq!(
        last(&["InsertThroughMove", "InsertTemp", "RowsTemp"]),
        ("2".into(), true)
    );
    assert_eq!(last(&["Assign", "InsertW", "RowsV"]), ("0".into(), true));
    assert_eq!(last(&["Assign", "InsertV", "RowsW"]), ("0".into(), true));
    assert_eq!(
        last(&["ReadThroughMove", "InsertTemp", "RowsTemp"]),
        ("1".into(), false)
    );
}

/// A `var` Record parameter bound to an "assigned" Variant is a record variable: a Variant parameter of an interface method
/// (cell F06, there a procedure) and a Variant result (cells F06 and H17) share its table.
#[test]
fn a_record_parameter_over_an_assigned_variant_shares_its_table() {
    assert_eq!(last(&["AssignAfterInsert", "RecordParameterIntoInterface"]).0, "1");
    assert_eq!(last(&["AssignAfterInsert", "RecordParameterAsResult"]).0, "1");
}

/// `V := Rec` of a temporary record's own `Rec`, V used through a RecordRef. Each routine ends with the rows V or Rec saw.
const OWN: &str = r#"
table 69895 "VVT Own"
{
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }

    local procedure InsertThrough(var R: RecordRef; No: Integer): Boolean
    var
        F: FieldRef;
    begin
        F := R.Field(1);
        F.Value := No;
        exit(R.Insert());
    end;

    procedure FindAndInsertThroughV()
    var
        V: Variant;
        R: RecordRef;
        F: FieldRef;
    begin
        V := Rec;
        "Entry No." := 5;
        Insert();
        R.GetTable(V);
        F := R.Field(1);
        F.SetRange(9);
        if R.FindFirst() then;
        InsertThrough(R, 9);
    end;

    procedure ThenFindThroughRec()
    var
        V: Variant;
        R: RecordRef;
    begin
        V := Rec;
        R.GetTable(V);
        InsertThrough(R, 1);
        if FindFirst() then;
    end;

    procedure InsertExistingKeyThroughV()
    var
        V: Variant;
        R: RecordRef;
    begin
        V := Rec;
        "Entry No." := 1;
        Insert();
        R.GetTable(V);
        if InsertThrough(R, 1) then;
    end;

    procedure MissThroughRec()
    var
        V: Variant;
        R: RecordRef;
    begin
        V := Rec;
        R.GetTable(V);
        InsertThrough(R, 1);
        if Get(9) then;
        "Entry No." := 9;
        if Find('=') then;
        if Find('=>') then;
    end;

    procedure DeleteThroughRecThenFind()
    var
        V: Variant;
        R: RecordRef;
    begin
        V := Rec;
        R.GetTable(V);
        InsertThrough(R, 1);
        "Entry No." := 1;
        if Delete() then;
        if FindFirst() then;
    end;
}
page 69896 "VVT Own Page"
{
    SourceTable = "VVT Own";
    SourceTableTemporary = true;

    trigger OnOpenPage()
    var
        V: Variant;
        R: RecordRef;
    begin
        xRec."Entry No." := 1;
        xRec.Insert();
        V := xRec;
        R.GetTable(V);
        Error(Format(R.Count()));
    end;
}
codeunit 69897 Own
{
    procedure FindAndInsert() Rows: Integer
    var
        T: Record "VVT Own" temporary;
    begin
        T.FindAndInsertThroughV();
    end;

    procedure ThenFind() Rows: Integer
    var
        T: Record "VVT Own" temporary;
    begin
        T.ThenFindThroughRec();
    end;

    procedure ExistingKey() Rows: Integer
    var
        T: Record "VVT Own" temporary;
    begin
        T.InsertExistingKeyThroughV();
    end;

    procedure DeleteThenFind() Rows: Integer
    var
        T: Record "VVT Own" temporary;
    begin
        T.DeleteThroughRecThenFind();
    end;

    procedure Miss() Rows: Integer
    var
        T: Record "VVT Own" temporary;
    begin
        T.MissThroughRec();
    end;

    procedure PageXRec()
    var
        P: TestPage "VVT Own Page";
    begin
        P.OpenView();
    end;
}
"#;

/// Whether routine `routine` of `OWN` runs and marks an assumption.
fn own(routine: &str) -> bool {
    al_builtins::assumptions::clear_hits();
    al_testkit::run_in(OWN, "Own", routine).unwrap_or_else(|e| panic!("{routine}: {e:?}"));
    marked()
}

/// A `FindFirst` without a hit and an `Insert` of a new key answer the same with one table or two: clean.
#[test]
fn a_find_without_a_row_and_a_new_key_through_the_own_records_variant_are_clean() {
    assert!(!own("FindAndInsert"));
}

/// A `Get` or `Find('=')` that finds no row answers the same with one table or two: clean.
#[test]
fn a_get_and_a_find_equal_without_a_row_are_clean() {
    assert!(!own("Miss"));
}

/// A row V wrote, found through `Rec`, is there only because the two share a table.
#[test]
fn a_row_of_the_other_holder_found_by_a_single_row_read_is_flagged() {
    assert!(own("ThenFind"));
}

/// An `Insert` through V of a key `Rec` wrote fails only because the two share a table.
#[test]
fn an_insert_of_a_key_the_other_holder_wrote_is_flagged() {
    assert!(own("ExistingKey"));
}

/// A `Delete` through `Rec` of V's row is flagged, also when the reads after it find nothing.
#[test]
fn a_delete_of_the_other_holders_row_is_flagged() {
    assert!(own("DeleteThenFind"));
}

/// The page's `xRec` has a table of its own in the runner: `V := xRec` keeps main's answer, an empty table, unflagged.
#[test]
fn a_pages_xrec_into_a_variant_keeps_mains_result() {
    al_builtins::assumptions::clear_hits();
    match al_testkit::run_in(OWN, "Own", "PageXRec") {
        Err(al_builtins::native::Signal::Error(e)) => assert_eq!((e.message.as_str(), marked()), ("0", false)),
        other => panic!("PageXRec: {other:?}"),
    }
}

/// Every taker answers with the rows it sees of a record that already holds one row.
const RESULTS: &str = r#"
table 69898 "VVT Result" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } }
    procedure Own(var Out: Record "VVT Result" temporary) begin end;
    procedure Buffer(): Record "VVT Result" temporary
    var
        T: Record "VVT Result" temporary;
    begin
        T.Id := 1;
        T.Insert();
        exit(T);
    end;
}
interface "VVT Source" { procedure Buffer(): Record "VVT Result" temporary; }
interface "VVT Taker" { procedure Take(V: Variant): Integer; }
codeunit 69899 "VVT Impl" implements "VVT Source", "VVT Taker"
{
    procedure Buffer(): Record "VVT Result" temporary
    var
        T: Record "VVT Result" temporary;
    begin
        T.Id := 1;
        T.Insert();
        exit(T);
    end;

    procedure Take(V: Variant): Integer
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        exit(R.Count());
    end;
}
codeunit 69900 Results
{
    var
        Impl: Codeunit "VVT Impl";

    procedure Interface_(): Integer
    var
        I: Interface "VVT Source";
    begin
        I := Impl;
        exit(Impl.Take(I.Buffer()));
    end;

    procedure TernaryOfResults(): Integer
    var
        B: Boolean;
    begin
        exit(Impl.Take(B ? Impl.Buffer() : Impl.Buffer()));
    end;

    procedure TernaryOfVariables(): Integer
    var
        T: Record "VVT Result" temporary;
        B: Boolean;
    begin
        T.Id := 1;
        T.Insert();
        exit(Impl.Take(B ? T : T));
    end;

    procedure TernaryOfResultAndVariable(): Integer
    var
        T: Record "VVT Result" temporary;
        B: Boolean;
    begin
        exit(Impl.Take(B ? T : Impl.Buffer()));
    end;

    procedure InterfaceCallee(): Integer
    var
        I: Interface "VVT Taker";
    begin
        I := Impl;
        exit(I.Take(Impl.Buffer()));
    end;

    procedure TableMethodResult(): Integer
    var
        T: Record "VVT Result" temporary;
    begin
        exit(Impl.Take(T.Buffer()));
    end;
}
"#;

fn rows_taken(routine: &str) -> String {
    match al_testkit::run_in(RESULTS, "Results", routine) {
        Ok(al_builtins::value::Value::Integer(n)) => n.to_string(),
        other => panic!("{routine}: {other:?}"),
    }
}

/// A record result handed straight to a by-value Variant parameter is an empty table, however the result was produced; a
/// record variable keeps sharing, and the shapes no cell measured keep main's answer.
#[test]
fn a_record_result_gives_a_variant_parameter_an_empty_table() {
    for (routine, rows) in [
        ("Interface_", "0"),
        ("TernaryOfResults", "0"),
        ("TernaryOfVariables", "1"),
        ("TernaryOfResultAndVariable", "1"),
        ("InterfaceCallee", "1"),
        ("TableMethodResult", "1"),
    ] {
        assert_eq!(rows_taken(routine), rows, "{routine}");
    }
}

/// The parameter that took a record result has a table of its own, and every move from it shares that table.
const MOVED_ON: &str = r#"
table 69897 "VMO Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 69896 "VMO Moves"
{
    var
        G: Record "VMO Row" temporary;
        Out: Integer;

    local procedure Source(): Record "VMO Row" temporary
    begin
        G.Id := 1;
        if not G.Insert() then;
        exit(G);
    end;

    local procedure Rows(V: Variant): Integer
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        exit(R.Count());
    end;

    local procedure Add(var V: Variant; Id: Integer)
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.GetTable(V);
        F := R.Field(1);
        F.Value := Id;
        R.Insert();
    end;

    local procedure Assign(V: Variant)
    var
        W: Variant;
    begin
        Add(V, 2);
        W := V;
        Add(W, 3);
        Out := Rows(V) * 10 + G.Count();
    end;

    local procedure Copy(V: Variant)
    var
        A: array[1] of Variant;
        B: array[1] of Variant;
    begin
        Add(V, 2);
        A[1] := V;
        CopyArray(B, A, 1);
        Add(B[1], 3);
        Out := Rows(V) * 10 + G.Count();
    end;

    local procedure Same(V: Variant): Variant
    begin
        Add(V, 2);
        exit(V);
    end;

    procedure Assigned(): Integer
    begin
        Assign(Source());
        exit(Out);
    end;

    procedure CopiedArray(): Integer
    begin
        Copy(Source());
        exit(Out);
    end;

    procedure Returned(): Integer
    var
        W: Variant;
    begin
        W := Same(Source());
        Add(W, 3);
        exit(Rows(W) * 10 + G.Count());
    end;
}
"#;

#[test]
fn a_parameter_that_took_a_record_result_moves_its_own_table_on() {
    for routine in ["Assigned", "CopiedArray", "Returned"] {
        match al_testkit::run_in(MOVED_ON, "VMO Moves", routine) {
            Ok(al_builtins::value::Value::Integer(n)) => assert_eq!(n, 21, "{routine}"),
            other => panic!("{routine}: {other:?}"),
        }
    }
}

/// A `var Variant` procedure puts a marked record that nothing used into its parameter: the hand-back gives the caller's
/// Variant a handle of its own.
const HANDED_BACK: &str = r#"
table 69895 "VHB Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 69894 "VHB Moves"
{
    var
        G: Record "VHB Row" temporary;
        Out: Integer;

    local procedure Source(): Record "VHB Row" temporary
    begin
        exit(G);
    end;

    local procedure Echo(P: Variant): Variant
    begin
        exit(P);
    end;

    local procedure Take(var X: Variant; Q: Variant)
    begin
        X := Q;
    end;

    local procedure TakeEchoed(var X: Variant)
    begin
        X := Echo(Source());
    end;

    procedure FilledSource(): Integer
    var
        V: Variant;
        R: RecordRef;
    begin
        G.Id := 1;
        G.Insert();
        Take(V, Source());
        R.GetTable(V);
        exit(R.Count());
    end;

    procedure EmptySource(): Integer
    var
        V: Variant;
        R: RecordRef;
        F: FieldRef;
    begin
        TakeEchoed(V);
        R.GetTable(V);
        F := R.Field(1);
        F.Value := 2;
        R.Insert();
        exit(R.Count() * 10 + G.Count());
    end;
}
"#;

/// The hand-back keeps the handle's marks: its rows (a written source) and its Inserts (an empty one) stay on the assumption.
#[test]
fn a_var_hand_back_of_an_unused_record_keeps_its_marks() {
    for (routine, rows) in [("FilledSource", 0), ("EmptySource", 10)] {
        al_builtins::assumptions::clear_hits();
        match al_testkit::run_in(HANDED_BACK, "VHB Moves", routine) {
            Ok(al_builtins::value::Value::Integer(n)) => assert_eq!(n, rows, "{routine}"),
            other => panic!("{routine}: {other:?}"),
        }
        assert!(marked(), "{routine}");
    }
}

/// `src/BaseGlobals.al` of the neighbor app: each of its tests ends in `Error` with the rows it saw.
const BASE_GLOBALS: &str = include_str!("../../../../tests/neighbors/variant-temp-record-moves/src/BaseGlobals.al");

/// The text test `routine` of the neighbor app ends with, and whether it marked an assumption.
fn base_globals(routine: &str) -> (String, bool) {
    al_builtins::assumptions::clear_hits();
    match al_testkit::run_in(BASE_GLOBALS, "VBG Tests", routine) {
        Err(al_builtins::native::Signal::Error(e)) => (e.message, marked()),
        other => panic!("{routine}: {other:?}"),
    }
}

/// A protected Variant variable of a base page or table that an extension reads or sets is a global as any other: a move out
/// of it or into it keeps the table, and an "assigned" one gives an empty table.
#[test]
fn a_protected_variant_of_the_base_object_moves_as_a_global() {
    for (routine, rows) in [
        ("B01_PageGlobalReadInExtension", "rows=3"),
        ("B02_PageElementReadInExtension", "rows=3"),
        ("B03_PageGlobalReadThenInsert", "V=4 base=4 tmp=4"),
        ("B04_PageGlobalSetInExtension", "rows=3"),
        ("B05_PageGlobalResultOfExtension", "rows=3"),
        ("B06_PageGlobalByValueInExtension", "rows=3"),
        ("B07_AssignedPageGlobalReadInExtension", "V=0 base=0"),
        ("B08_TableGlobalReadInExtension", "rows=3"),
        ("B10_TableGlobalOfOtherRecordRead", "rows=3"),
    ] {
        assert_eq!(base_globals(routine), (rows.into(), true), "{routine}");
    }
}

/// A ternary with one Variant arm is a Variant, whichever arm is taken: its content moves on, and a record variable of the
/// other arm gives its own table. A ternary of two records is a record: `V := c ? A : B` is a by-value copy, and no move.
#[test]
fn a_ternary_with_one_variant_arm_moves_as_a_variant() {
    for (routine, rows, flagged) in [
        ("T01_TernaryConstantArmNotTaken", "V=4 P=4", true),
        ("T02_TernaryRecordArmNotTaken", "V=4 P=4 own=1", true),
        ("T03_TernaryRecordArmTaken", "V=2 P=3 own=2", true),
        ("T04_TernaryConstantArmFromAssigned", "W=0 V=0", true),
        ("T05_TernaryOfTwoRecords", "V=0 A=3", false),
    ] {
        assert_eq!(base_globals(routine), (rows.into(), flagged), "{routine}");
    }
}

/// The move alone notes nothing: a read of the moved record's field values (the source's current row) stays clean, also after
/// the Enqueue and Dequeue moves of a library that keeps Variants in an array.
#[test]
fn field_values_of_a_moved_record_read_without_the_assumption() {
    assert_eq!(run("FieldsOfArrayElement"), ("2/5".into(), false));
    assert_eq!(run("EnqueueDequeueField"), ("2".into(), false));
}
