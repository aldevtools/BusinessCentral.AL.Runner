//! `FieldRef.Value(X)` and `FieldRef.Value := X` with `X` an Integer on a Date field (issue 9264, assumption
//! `fieldref-value-integer-into-date`), served by the facts at the write: `X` a local variable or by-value parameter of
//! static type Integer or Variant holding the Integer 0, 1 or 31, a Normal Date field (in the primary key: the measured shapes),
//! of a non-temporary record of the session's company, the write run directly in a used TryFunction or
//! as the one statement of an `asserterror`, from BC 28 in an en-US session. Corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:152-374) measured
//! the Integer 1 in nine record states and corpus PR 2084 six RecordRef states in a used TryFunction, corpus PR 1629
//! (FvcTemporalIntoNumberPlaces.al:832-938)
//! 0, 1 and 31, typed and in a Variant, in a used TryFunction, and corpus PR 1984 (FvcIntegerIntoDateAssertError.al:68-293)
//! the same under `asserterror`: the date-format error of the text, the field unchanged. Corpus PR 2021
//! (FvcIntegerIntoDateSteps.al:52-319) measured six steps between the Open and the write in both frames with the same
//! answer, so the record state and the steps are no fact. Every other operand, value, field, record kind, frame, major and session
//! keeps main's answer.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::value::Value;
use al_testkit::refusal;

const SRC: &str = r#"
table 50717 IntoDateRow
{
    fields
    {
        field(1; K; Integer) { } field(2; D; Date) { } field(3; T; Time) { } field(4; Dt; DateTime) { }
        field(5; DFilter; Date) { FieldClass = FlowFilter; }
        field(6; DFlow; Date) { FieldClass = FlowField; CalcFormula = max(IntoDateRow.D); }
        field(7; N; Integer) { }
        field(8; O; Option) { OptionMembers = A,B,C; }
    }
    keys { key(PK; K) { } }
}
table 50718 IntoDateBlobRow
{
    fields { field(1; K; Integer) { } field(2; D; Date) { } field(3; B; Blob) { } }
    keys { key(PK; K) { } }
}
table 50721 IntoDateTextRow
{
    fields { field(1; K; Integer) { } field(2; D; Date) { } field(3; Name; Text[20]) { } }
    keys { key(PK; K) { } }
}
table 50719 DateKeyRow
{
    fields { field(1; D; Date) { } field(2; N; Integer) { } }
    keys { key(PK; D) { Clustered = true; } }
}
table 50720 TriggerRow
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { } }
    // The cells' steps inside a table trigger: a place no cell has.
    trigger OnInsert()
    var RR: RecordRef; FR: FieldRef; Ok: Boolean;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryW(FR, 1);
        if not Ok then Error(GetLastErrorText());
    end;
    [TryFunction]
    local procedure TryW(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
}
codeunit 50772 Helper {
    procedure Noop()
    begin
    end;
    [TryFunction]
    procedure TryW(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
}
// The cells' frames inside the OnRun of a `Codeunit.Run` whose result is used: a second trap no cell has.
codeunit 50774 RunLone {
    trigger OnRun()
    var RR: RecordRef; FR: FieldRef; I: Integer;
    begin
        I := 1;
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        asserterror FR.Value(I);
    end;
}
codeunit 50775 RunTry {
    trigger OnRun()
    var RR: RecordRef; FR: FieldRef; H: Codeunit Helper; Ok: Boolean;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        Ok := H.TryW(FR, 1);
    end;
}
codeunit 50771 ByValue {
    procedure Write(RR: RecordRef): Text
    var FR: FieldRef; I: Integer;
    begin
        FR := RR.Field(2);
        I := 1;
        FR.Value := I;
    end;
}
// The issue's statements in a [Test] method of a test codeunit, as each cell of corpus PR 1984 runs them
// (FvcIntegerIntoDateAssertError.al:42-66).
codeunit 50773 AssertT
{
    Subtype = Test;
    var GFR: FieldRef; GRR: RecordRef; GI: Integer;
    [Test]
    procedure Cell(Call: Text; X: Integer; Typed: Boolean): Text
    var Row: Record IntoDateRow; RR: RecordRef; FR: FieldRef; V: Variant;
    begin
        Row.DeleteAll();
        V := X;
        ClearLastError();
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        if Typed then begin
            if Call = 'value' then
                asserterror FR.Value(X)
            else
                asserterror FR.Value := X;
        end else begin
            if Call = 'value' then
                asserterror FR.Value(V)
            else
                asserterror FR.Value := V;
        end;
        exit(GetLastErrorText() + ' | ' + GetLastErrorCode() + ' | after ' + Format(FR.Value, 0, 9));
    end;
    local procedure WriteIn(var F: FieldRef; X: Integer)
    begin
        asserterror F.Value(X);
    end;
    // The review's repro: the asserterror statement's receiver is a call that writes the Integer 1 itself.
    local procedure GiveRef(var Outer: FieldRef; var Inner: FieldRef): FieldRef
    var X: Integer;
    begin
        X := 1;
        Inner.Value := X;
        exit(Outer);
    end;
    local procedure Idx(var Inner: FieldRef): Integer
    var X: Integer;
    begin
        X := 1;
        Inner.Value := X;
        exit(1);
    end;
    // A lone asserterror inside a TryFunction whose result is not used: two traps.
    [TryFunction]
    local procedure LoneInTry(var F: FieldRef; X: Integer)
    begin
        asserterror F.Value(X);
    end;
    // A cell's statements in a [Test] method another [Test] method calls as a helper.
    [Test]
    procedure Opener(): Text
    var RR: RecordRef; FR: FieldRef; I: Integer;
    begin
        I := 1;
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        asserterror FR.Value(I);
        exit(GetLastErrorText());
    end;
    local procedure DoNothing()
    begin
    end;
    // A step of corpus PR 2021 between the Open and the write, in its shape, then the typed Integer 1 by `asserterror
    // FR.Value := X` or, with `Call` 'value', `asserterror FR.Value(X)`.
    [Test]
    procedure Step(Step: Text; Call: Text): Text
    var RR: RecordRef; RR2: RecordRef; FR: FieldRef; X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::IntoDateRow);
        if Step = 'reopen' then begin
            RR.Close();
            RR.Open(Database::IntoDateRow);
        end;
        FR := RR.Field(2);
        case Step of
            'commit':
                Commit();
            'second_recordref':
                RR2.Open(Database::IntoDateRow);
            'date_first':
                FR.Value := 20260115D;
            'noop_call':
                DoNothing();
            'rolled_back_error':
                asserterror Error('x');
        end;
        if Call = 'value' then
            asserterror FR.Value(X)
        else
            asserterror FR.Value := X;
        exit(GetLastErrorText() + ' | after ' + Format(FR.Value, 0, 9));
    end;
    // Shapes next to the cells.
    [Test]
    procedure Shape(Shape: Text): Text
    var Row: Record IntoDateRow; RR: RecordRef; FR: FieldRef; I: Integer; Outer: FieldRef; Inner: FieldRef;
        FRs: array[2] of FieldRef; RR2: RecordRef;
    begin
        I := 1;
        case Shape of
            'receiver_call_writes', 'receiver_index_call':
                begin
                    RR.Open(Database::IntoDateRow);
                    Inner := RR.Field(2);
                    RR2.Open(Database::IntoDateRow);
                    Outer := RR2.Field(7);
                    FRs[1] := Outer;
                    I := 32;
                    if Shape = 'receiver_call_writes' then
                        asserterror GiveRef(Outer, Inner).Value := I
                    else
                        asserterror FRs[Idx(Inner)].Value := I;
                end;
            'receiver_field_call':
                begin
                    RR.Open(Database::IntoDateRow);
                    asserterror RR.Field(2).Value := I;
                end;
            'lone_in_unused_try':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    LoneInTry(FR, I);
                end;
            'plain':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    FR.Value(I);
                end;
            'block_before_open':
                asserterror begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    FR.Value(I);
                end;
            'block_two_statements':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    asserterror begin
                        FR.Value(I);
                        Error('x');
                    end;
                end;
            'global_fieldref':
                begin
                    RR.Open(Database::IntoDateRow);
                    GFR := RR.Field(2);
                    asserterror GFR.Value(I);
                end;
            'callee_var_param':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    WriteIn(FR, I);
                end;
            'clear_between':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    asserterror FR.Value(I);
                end;
            'gettable':
                begin
                    RR.GetTable(Row);
                    FR := RR.Field(2);
                    asserterror FR.Value(I);
                end;
            'reopened':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Close();
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    asserterror FR.Value(I);
                end;
            'two':
                begin
                    I := 2;
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    asserterror FR.Value(I);
                end;
            'nested_open_inside_outer':
                asserterror begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    asserterror FR.Value(I);
                    Error('outer');
                end;
            'test_method_as_helper':
                exit(Opener());
            'global_recordref':
                begin
                    GRR.Open(Database::IntoDateRow);
                    FR := GRR.Field(2);
                    asserterror FR.Value(I);
                end;
            'block_one_write':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    asserterror begin
                        FR.Value(I);
                    end;
                end;
            'literal_value', 'literal_assign', 'expression', 'global_integer', 'record_field', 'parens':
                begin
                    Row.N := 1;
                    GI := 1;
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    case Shape of
                        'literal_value': asserterror FR.Value(1);
                        'literal_assign': asserterror FR.Value := 1;
                        'expression': asserterror FR.Value(I + 0);
                        'global_integer': asserterror FR.Value(GI);
                        'record_field': asserterror FR.Value := Row.N;
                        'parens': asserterror FR.Value((I));
                    end;
                end;
            // Statements before the Open that leave nothing the fresh Open's buffer or the write reads: served.
            'after_asserterror', 'after_commit', 'after_insert':
                begin
                    case Shape of
                        'after_asserterror': asserterror Error('x');
                        'after_commit': Commit();
                        'after_insert':
                            begin
                                Row.DeleteAll();
                                Row.K := 3;
                                Row.Insert();
                            end;
                    end;
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    asserterror FR.Value(I);
                    Row.DeleteAll();
                end;
        end;
        exit(GetLastErrorText());
    end;
}
// One Date field per key position. Corpus PR 2219 measured `Alone` (FvcIntegerIntoSecondaryKeyDate.al:40-56), corpus PR 2220
// the other fields (FvcIntegerIntoDateKeyPositions.al:161-2246, FvcIntegerIntoDateKeyShapes.al:286-3763) and the primary keys of
// DateKeyRow, DateSecondInKeyRow, DateFirstInKeyRow, DateInBothRow and UnclusteredRow (FvcIntegerIntoPrimaryKeyDate.al:163-904,
// FvcIntegerIntoDateKeyShapes.al:3766-4879).
table 50731 KeyPositionRow
{
    fields
    {
        field(1; K; Integer) { } field(2; Alone; Date) { } field(3; None; Date) { } field(4; N; Integer) { }
        field(5; First; Date) { } field(6; Second; Date) { } field(7; Both; Date) { } field(8; Off; Date) { }
        field(9; Sums; Date) { } field(10; InExtKey; Date) { } field(11; First3; Date) { } field(12; Second3; Date) { }
        field(13; Third3; Date) { } field(14; Uni; Date) { } field(15; Inc; Date) { } field(16; NoSql; Date) { }
        field(17; NoSift; Date) { } field(18; Pend; Date) { } field(19; SumSift; Date) { }
        field(20; SqlIdx; Date) { }
    }
    keys
    {
        key(PK; K) { } key(S; Alone) { } key(A; First, N) { } key(B; N, Second) { } key(C; Both) { } key(D; Both, N) { }
        key(E; Off) { Enabled = false; } key(F; Sums) { SumIndexFields = N; } key(H; First3, N, K) { }
        key(I; N, Second3, K) { } key(J; N, K, Third3) { } key(L; Uni) { Unique = true; }
        key(M; Inc) { IncludedFields = N; } key(O; NoSql) { MaintainSqlIndex = false; }
        key(P; NoSift) { MaintainSiftIndex = false; } key(Q; Pend) { ObsoleteState = Pending; }
        key(R; SumSift) { SumIndexFields = N; MaintainSiftIndex = false; } key(T; SqlIdx) { SqlIndex = SqlIdx; }
    }
}
tableextension 50732 KeyPositionExt extends KeyPositionRow
{
    keys { key(G; InExtKey) { } }
}
table 50733 DateSecondInKeyRow
{
    fields { field(1; K; Integer) { } field(2; D; Date) { } }
    keys { key(PK; K, D) { Clustered = true; } }
}
table 50734 DateFirstInKeyRow
{
    fields { field(1; D; Date) { } field(2; K; Integer) { } }
    keys { key(PK; D, K) { Clustered = true; } }
}
table 50735 UnclusteredRow
{
    fields { field(1; D; Date) { } field(2; K; Integer) { } }
    keys { key(PK; D) { Clustered = false; } key(S; K) { Clustered = true; } }
}
codeunit 50770 C {
    // The typed Integer 1 into the Date field `FieldNo` of `TableNo`, reached by `Route`, with current key `Key` (0: as the
    // Open left it).
    procedure KeyPosition(TableNo: Integer; Route: Text; FieldNo: Integer; Key: Integer): Text
    var RR: RecordRef; FR: FieldRef; KR: KeyRef;
    begin
        RR.Open(TableNo);
        if Key <> 0 then
            RR.CurrentKeyIndex(Key);
        case Route of
            'field': FR := RR.Field(FieldNo);
            'keyindex': FR := RR.KeyIndex(2).FieldIndex(1);
            'keyref':
                begin
                    KR := RR.KeyIndex(2);
                    FR := KR.FieldIndex(1);
                end;
        end;
        ClearLastError();
        exit(Outcome(TryInt(FR, 'assign', 1)));
    end;
    var GRow: Record IntoDateRow; GFR: FieldRef; GSrc: FieldRef; GSrcRR: RecordRef; GV: Variant; GI: Integer; GRR: RecordRef;
    local procedure Outcome(Ok: Boolean): Text
    begin
        if Ok then exit('ok');
        exit('E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;
    [TryFunction]
    local procedure TryInt(var FR: FieldRef; Call: Text; X: Integer)
    begin
        case Call of
            'value': FR.Value(X);
            'assign': FR.Value := X;
            'validate': FR.Validate(X);
        end;
    end;
    [TryFunction]
    local procedure TryVariant(var FR: FieldRef; Call: Text; X: Variant)
    begin
        case Call of
            'value': FR.Value(X);
            'assign': FR.Value := X;
        end;
    end;
    [TryFunction]
    local procedure TryOther(var FR: FieldRef; Kind: Text)
    var B: BigInteger; D: Decimal;
    begin
        B := 1;
        D := 1;
        case Kind of
            'biginteger': FR.Value := B;
            'decimal': FR.Value := D;
        end;
    end;
    // `Call` on the field `FieldNo` with the Integer `X`, typed (`Typed`) or in a Variant.
    procedure Cell(FieldNo: Integer; Call: Text; X: Integer; Typed: Boolean): Text
    var RR: RecordRef; FR: FieldRef; V: Variant; Ok: Boolean;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(FieldNo);
        ClearLastError();
        if Typed then
            Ok := TryInt(FR, Call, X)
        else begin
            V := X;
            Ok := TryVariant(FR, Call, V);
        end;
        exit(Outcome(Ok));
    end;
    procedure Other(Kind: Text): Text
    var RR: RecordRef; FR: FieldRef;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        exit(Outcome(TryOther(FR, Kind)));
    end;
    procedure RecordValidateVariant(): Text
    var Row: Record IntoDateRow; V: Variant;
    begin
        V := 1;
        Row.Validate(D, V);
    end;
    local procedure GetTableOf(var RR: RecordRef; var R: Record IntoDateRow)
    begin
        RR.GetTable(R);
    end;
    // A record state of corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:70-115, the same steps) or one next to them, then
    // `Call` with `X` on the Date field, written as an Integer (`Typed`) or in a Variant; then the outcome and the field's
    // value after the call.
    procedure RecState(State: Text; Call: Text; X: Integer; Typed: Boolean): Text
    var Row: Record IntoDateRow; Row2: Record IntoDateRow; Fetched: Record IntoDateRow; Clean: Record IntoDateRow;
        TempRow: Record IntoDateRow temporary; RR: RecordRef; RR2: RecordRef; FR: FieldRef; Other: FieldRef; KR: KeyRef;
        V: Variant; XV: Variant; Ok: Boolean; T: Text; FieldNo: Integer; B: BigInteger; Seven: Integer;
    begin
        // Another variable empties the table: the `gettable_new` and `gettable_var` states hand GetTable a Row nothing used.
        Clean.DeleteAll();
        FieldNo := 2;
        case State of
            // The nine states of corpus PR 1979.
            'control':
                RR.Open(Database::IntoDateRow);
            'gettable_new':
                RR.GetTable(Row);
            'gettable_var':
                begin
                    V := Row;
                    RR.GetTable(V);
                end;
            'gettable_init':
                begin
                    Row.Init();
                    RR.GetTable(Row);
                end;
            'gettable_set':
                begin
                    Row.N := 7;
                    RR.GetTable(Row);
                end;
            'inserted':
                begin
                    Row.DeleteAll();
                    Row.K := 1;
                    Row.Insert();
                    RR.GetTable(Row);
                end;
            'fetched':
                begin
                    Row.DeleteAll();
                    Row.K := 1;
                    Row.Insert();
                    Fetched.Get(1);
                    RR.GetTable(Fetched);
                end;
            'otherfield':
                begin
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(7);
                    Other.Value := 7;
                end;
            'samefield':
                begin
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(2);
                    Other.Value := 20260115D;
                end;
            // A first write that is not the literal 7 or 20260115D written by `:=` as the cells write it (:104-115).
            'first_boolean', 'first_biginteger', 'first_variant', 'first_value_call', 'first_eight', 'first_variable':
                begin
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(7);
                    B := 7;
                    V := 7;
                    Seven := 7;
                    case State of
                        'first_variable': Other.Value := Seven;
                        'first_boolean': Other.Value := true;
                        'first_biginteger': Other.Value := B;
                        'first_variant': Other.Value := V;
                        'first_value_call': Other.Value(7);
                        'first_eight': Other.Value := 8;
                    end;
                end;
            'reopen_otherfield':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Close();
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(7);
                    Other.Value := 7;
                end;
            'first_date_variant', 'first_other_date':
                begin
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(2);
                    V := 20260115D;
                    case State of
                        'first_date_variant': Other.Value := V;
                        'first_other_date': Other.Value := 20260116D;
                    end;
                end;
            'gettable_variant_global':
                begin
                    GV := Row;
                    RR.GetTable(GV);
                end;
            // Corpus PR 1629 closes and opens again before each call (FvcTemporalIntoNumberPlaces.al:707-723).
            'reopen':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Close();
                    RR.Open(Database::IntoDateRow);
                end;
            // States no cell measured.
            'temporary':
                RR.Open(Database::IntoDateRow, true);
            'gettable_temporary':
                RR.GetTable(TempRow);
            'open_company':
                RR.Open(Database::IntoDateRow, false, CompanyName());
            'rr_insert':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Field(1).Value := 5;
                    RR.Insert();
                end;
            'rr_init':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Init();
                end;
            'rr_findfirst':
                begin
                    Row.K := 6;
                    Row.Insert();
                    RR.Open(Database::IntoDateRow);
                    RR.FindFirst();
                end;
            'rr_get_recordid':
                begin
                    Row.K := 6;
                    Row.Insert();
                    RR.Open(Database::IntoDateRow);
                    RR.Get(Row.RecordId());
                end;
            'gettable_stored_date':
                begin
                    Row.DeleteAll();
                    Row.K := 1;
                    Row.D := 20260115D;
                    Row.Insert();
                    Fetched.Get(1);
                    RR.GetTable(Fetched);
                end;
            'rr_setrange':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Field(7).SetRange(7);
                end;
            'rr_reset':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Reset();
                end;
            'settable_after':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.SetTable(Row);
                end;
            'two_fields':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Field(7).Value := 7;
                    RR.Field(2).Value := 20260115D;
                end;
            'validate_other':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Field(7).Validate(7);
                end;
            'key_written':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Field(1).Value := 7;
                end;
            'duplicate':
                begin
                    RR2.Open(Database::IntoDateRow);
                    RR := RR2.Duplicate();
                end;
            'rr_assign':
                begin
                    RR2.Open(Database::IntoDateRow);
                    RR := RR2;
                end;
            'rr_copy':
                begin
                    RR2.Open(Database::IntoDateRow);
                    RR.Open(Database::IntoDateRow);
                    RR.Copy(RR2);
                end;
            'gettable_variant_ref':
                begin
                    RR2.Open(Database::IntoDateRow);
                    V := RR2;
                    RR.GetTable(V);
                end;
            'gettable_global':
                RR.GetTable(GRow);
            'gettable_var_param':
                GetTableOf(RR, Row);
            'gettable_filtered':
                begin
                    Row.SetRange(N, 7);
                    RR.GetTable(Row);
                end;
            'gettable_findfirst':
                begin
                    Row.DeleteAll();
                    Row.K := 1;
                    Row.Insert();
                    Fetched.FindFirst();
                    RR.GetTable(Fetched);
                end;
            'gettable_modified':
                begin
                    Row.DeleteAll();
                    Row.K := 1;
                    Row.Insert();
                    Row.N := 3;
                    Row.Modify();
                    RR.GetTable(Row);
                end;
            'gettable_copy_of':
                begin
                    Row2.K := 4;
                    Row := Row2;
                    RR.GetTable(Row);
                end;
            'gettable_date_assigned':
                begin
                    Row.D := 20260115D;
                    RR.GetTable(Row);
                end;
            'gettable_after_close':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Close();
                    RR.GetTable(Row);
                end;
            'gettable_twice':
                begin
                    RR.GetTable(Row);
                    RR.GetTable(Row);
                end;
            'gettable_then_insert':
                begin
                    RR.GetTable(Row);
                    RR.Field(1).Value := 8;
                    RR.Insert();
                end;
            'gettable_variant_inserted':
                begin
                    Row.K := 9;
                    Row.Insert();
                    V := Row;
                    RR.GetTable(V);
                end;
            'field_index':
                begin
                    RR.Open(Database::IntoDateRow);
                    FieldNo := 0;
                    FR := RR.FieldIndex(2);
                end;
            // Methods that do not pass RecordRef's own entry: a KeyRef method, a Record method, Clear of the RecordRef.
            'keyref_between':
                begin
                    RR2.Open(Database::IntoDateRow);
                    KR := RR2.KeyIndex(1);
                    RR.Open(Database::IntoDateRow);
                    FieldNo := 0;
                    FR := RR.Field(2);
                    if KR.FieldCount() = 0 then;
                end;
            'record_method_between':
                begin
                    RR.Open(Database::IntoDateRow);
                    FieldNo := 0;
                    FR := RR.Field(2);
                    if Row2.IsEmpty() then;
                end;
            'clear_between':
                begin
                    RR.Open(Database::IntoDateRow);
                    FieldNo := 0;
                    FR := RR.Field(2);
                    Clear(RR);
                end;
            'fieldref_copy':
                begin
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(2);
                    FieldNo := 0;
                    FR := Other;
                end;
            'fieldref_in_variant':
                begin
                    RR.Open(Database::IntoDateRow);
                    V := RR.Field(2);
                    FieldNo := 0;
                    FR := V;
                end;
            'blob_table':
                RR.Open(Database::IntoDateBlobRow);
            'text_table':
                RR.Open(Database::IntoDateTextRow);
            'date_key':
                begin
                    RR.Open(Database::DateKeyRow);
                    FieldNo := 1;
                end;
            'set_load_fields':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.SetLoadFields(7);
                end;
        end;
        if FieldNo <> 0 then
            FR := RR.Field(FieldNo);
        ClearLastError();
        if Typed then
            Ok := TryInt(FR, Call, X)
        else begin
            XV := X;
            Ok := TryVariant(FR, Call, XV);
        end;
        T := Outcome(Ok);
        Clean.DeleteAll();
        exit(T + ' | after ' + Format(FR.Value, 0, 9));
    end;
    // The typed Integer 1 written twice: the second write is after a failed one, which no cell measured.
    procedure SecondWrite(): Text
    var RR: RecordRef; FR: FieldRef; Ok: Boolean;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        Ok := TryInt(FR, 'assign', 1);
        FR.Value := 1;
    end;
    // GetTable of a Variant parameter that holds a never-used Record, the Field and the write in that same routine.
    procedure VariantParam(): Text
    var Row: Record IntoDateRow;
    begin
        exit(GetTableVariantHere(Row));
    end;
    local procedure GetTableVariantHere(V: Variant): Text
    var RR: RecordRef; FR: FieldRef; Ok: Boolean;
    begin
        RR.GetTable(V);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        exit(Outcome(Ok));
    end;
    // GetTable of a `var` parameter, the Field and the write in that same routine.
    procedure FromParam(): Text
    var Row: Record IntoDateRow;
    begin
        GetTableHere(Row);
    end;
    local procedure GetTableHere(var Row: Record IntoDateRow)
    var RR: RecordRef; FR: FieldRef; Ok: Boolean;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        Ok := TryInt(FR, 'assign', 1);
        if not Ok then Error(GetLastErrorText());
    end;
    // A FieldRef handed to a procedure by value.
    procedure ByValueRef(): Text
    var RR: RecordRef; B: Codeunit ByValue;
    begin
        RR.Open(Database::IntoDateRow);
        B.Write(RR);
    end;
    // `Shape` written into the Date field of a fresh RecordRef.Open: a value whose static type is no Integer.
    procedure Written(Shape: Text): Text
    var RR: RecordRef; RR2: RecordRef; FR: FieldRef; FR2: FieldRef;
    begin
        RR2.Open(Database::IntoDateRow);
        FR2 := RR2.Field(7);
        FR2.Value := 1;
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        case Shape of
            'fieldref_value': FR.Value := FR2.Value;
            'fieldref_value_call': FR.Value(FR2.Value);
            'fieldref_value_parens': FR.Value := (FR2.Value);
            'fieldref': FR.Value := FR2;
            'fieldref_call': FR.Value(FR2);
            'validate_fieldref': FR.Validate(FR2);
            'validate_fieldref_value': FR.Validate(FR2.Value);
        end;
    end;
    // A Variant written into the key field and the Date field converts as on main; then the typed Integer 1 into the Date field
    // of a RecordRef opened anew.
    procedure VariantThenTyped(): Text
    var RR: RecordRef; RR2: RecordRef; FR: FieldRef; V: Variant; T: Text;
    begin
        RR.Open(Database::IntoDateRow);
        V := 42;
        RR.Field(1).Value := V;
        FR := RR.Field(2);
        V := 20260115D;
        FR.Value(V);
        T := Format(RR.Field(1).Value) + ' ' + Format(FR.Value, 0, 9);
        RR2.Open(Database::IntoDateRow);
        FR := RR2.Field(2);
        ClearLastError();
        exit(T + ' ' + Outcome(TryInt(FR, 'assign', 1)));
    end;
    [TryFunction]
    local procedure TryByValue(FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
    local procedure WriteVar(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
    [TryFunction]
    local procedure TryDeep(var FR: FieldRef; X: Integer)
    begin
        WriteVar(FR, X);
    end;
    // A used TryFunction that calls a used TryFunction: two traps.
    [TryFunction]
    local procedure TryOuter(var FR: FieldRef; X: Integer)
    var Ok: Boolean;
    begin
        Ok := TryInt(FR, 'assign', X);
        if not Ok then Error(GetLastErrorText());
    end;
    // Receivers in a used TryFunction: an array element and a field call (no cell writes through them), and a FieldRef
    // out of a Variant (which the write cannot tell from a cell's).
    [TryFunction]
    local procedure TryReceiver(var RR: RecordRef; Kind: Text; X: Integer)
    var FRs: array[2] of FieldRef; V: Variant; FR: FieldRef;
    begin
        case Kind of
            'array':
                begin
                    FRs[1] := RR.Field(2);
                    FRs[1].Value := X;
                end;
            'field_call':
                RR.Field(2).Value := X;
            'variant':
                begin
                    V := RR.Field(2);
                    FR := V;
                    FR.Value := X;
                end;
        end;
    end;
    [TryFunction]
    local procedure TryGlobalVar(var FR: FieldRef; X: Integer)
    begin
        GFR.Value := X;
    end;
    [TryFunction]
    local procedure TryLocalCopy(var FR: FieldRef; X: Integer)
    var L: FieldRef;
    begin
        L := FR;
        L.Value := X;
    end;
    [TryFunction]
    local procedure TryGlobalsFirst(var FR: FieldRef; X: Integer)
    begin
        GI := X + 1;
        if GI > 0 then
            FR.Value := X;
    end;
    [TryFunction]
    local procedure TryTwoParams(var A: FieldRef; var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
    [TryFunction]
    local procedure TryLiteral(var FR: FieldRef; Call: Text)
    begin
        case Call of
            'value': FR.Value(1);
            'assign': FR.Value := 1;
        end;
    end;
    [TryFunction]
    local procedure TryVarInteger(var FR: FieldRef; var X: Integer)
    begin
        FR.Value := X;
    end;
    [TryFunction]
    local procedure TryGlobalInteger(var FR: FieldRef)
    begin
        FR.Value := GI;
    end;
    [TryFunction]
    local procedure TryGlobal(X: Integer)
    begin
        GFR.Value := X;
    end;
    [TryFunction]
    local procedure TryFromSource(var FR: FieldRef; Call: Text)
    begin
        case Call of
            'value': FR.Value(GSrc.Value);
            'assign': FR.Value := GSrc.Value;
            'fieldref': FR.Value := GSrc;
            'validate': FR.Validate(GSrc);
        end;
    end;
    local procedure FieldOf(var RR: RecordRef): FieldRef
    begin
        exit(RR.Field(2));
    end;
    local procedure OpenedField(var RR: RecordRef): FieldRef
    begin
        RR.Open(Database::IntoDateRow);
        exit(RR.Field(2));
    end;
    // The Integer 1 into the Date field of a fresh `RecordRef.Open`, reaching the write by `Shape`: the cells write in a
    // [TryFunction] the frame that opened and called `RR.Field` passed the FieldRef to by `var`; no other way is measured.
    procedure Reached(Shape: Text): Text
    var RR: RecordRef; FR: FieldRef; Other: FieldRef; I: Integer; J: Integer; Ok: Boolean; T: Text; Row: Record IntoDateRow;
        V: Variant;
    begin
        I := 1;
        case Shape of
            'same_frame':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    FR.Value := I;
                end;
            'by_value_fieldref':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryByValue(FR, I);
                end;
            'not_try':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    WriteVar(FR, I);
                end;
            'two_deep':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryDeep(FR, I);
                end;
            'global_fieldref':
                begin
                    RR.Open(Database::IntoDateRow);
                    GFR := RR.Field(2);
                    ClearLastError();
                    Ok := TryGlobal(I);
                end;
            'global_in_var_try':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    GFR := FR;
                    ClearLastError();
                    Ok := TryGlobalVar(FR, I);
                end;
            'local_copy_in_try':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryLocalCopy(FR, I);
                end;
            'field_in_callee':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := FieldOf(RR);
                    ClearLastError();
                    Ok := TryInt(FR, 'assign', I);
                end;
            'open_in_callee':
                begin
                    FR := OpenedField(RR);
                    ClearLastError();
                    Ok := TryInt(FR, 'assign', I);
                end;
            'source_value', 'source_value_call', 'source_fieldref', 'source_validate':
                begin
                    GSrcRR.Open(Database::IntoDateRow);
                    GSrc := GSrcRR.Field(7);
                    GSrc.Value := 1;
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    case Shape of
                        'source_value': Ok := TryFromSource(FR, 'assign');
                        'source_value_call': Ok := TryFromSource(FR, 'value');
                        'source_fieldref': Ok := TryFromSource(FR, 'fieldref');
                        'source_validate': Ok := TryFromSource(FR, 'validate');
                    end;
                end;
            // A Variant filled with an Option field's member constant: no cell measures what BC's Variant holds there.
            'variant_option_member':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    V := Row.O::B;
                    ClearLastError();
                    Ok := TryVariant(FR, 'assign', V);
                end;
            'run_lone', 'run_try':
                begin
                    ClearLastError();
                    if Shape = 'run_lone' then
                        Ok := Codeunit.Run(Codeunit::RunLone)
                    else
                        Ok := Codeunit.Run(Codeunit::RunTry);
                end;
            'nested_tries':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryOuter(FR, I);
                end;
            'try_array_fieldref', 'try_field_call', 'try_fieldref_in_variant':
                begin
                    RR.Open(Database::IntoDateRow);
                    ClearLastError();
                    case Shape of
                        'try_array_fieldref': Ok := TryReceiver(RR, 'array', I);
                        'try_field_call': Ok := TryReceiver(RR, 'field_call', I);
                        'try_fieldref_in_variant': Ok := TryReceiver(RR, 'variant', I);
                    end;
                end;
            'second_try':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryInt(FR, 'assign', I);
                    ClearLastError();
                    Ok := TryInt(FR, 'value', I);
                end;
            // A literal, a `var` parameter or a global as the written operand; a global RecordRef; the used TryFunction run
            // inside an asserterror.
            'try_literal_value', 'try_literal_assign', 'try_var_integer', 'try_global_integer', 'try_in_asserterror':
                begin
                    GI := 1;
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    case Shape of
                        'try_literal_value': Ok := TryLiteral(FR, 'value');
                        'try_literal_assign': Ok := TryLiteral(FR, 'assign');
                        'try_var_integer': Ok := TryVarInteger(FR, I);
                        'try_global_integer': Ok := TryGlobalInteger(FR);
                        'try_in_asserterror':
                            asserterror begin
                                Ok := TryInt(FR, 'assign', I);
                                Error('outer');
                            end;
                    end;
                end;
            'global_recordref', 'gettable_global_recordref':
                begin
                    if Shape = 'global_recordref' then
                        GRR.Open(Database::IntoDateRow)
                    else
                        GRR.GetTable(Row);
                    FR := GRR.Field(2);
                    ClearLastError();
                    Ok := TryInt(FR, 'assign', I);
                end;
            // Statements that change no record, session or error state: an assignment of a global and an `if` in the
            // TryFunction, a TryFunction with another `var` parameter, an argument expression with no call, the global
            // FieldRef handed by `var`, the samefield state written through the first handle.
            'try_globals_first':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryGlobalsFirst(FR, I);
                end;
            'try_two_params':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryTwoParams(Other, FR, I);
                end;
            'arg_expression':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryInt(FR, 'assign', I + 0);
                end;
            'handle_to_global':
                begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    GFR := FR;
                    ClearLastError();
                    Ok := TryInt(GFR, 'assign', I);
                end;
            'first_handle':
                begin
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(2);
                    Other.Value := 20260115D;
                    FR := RR.Field(7);
                    ClearLastError();
                    Ok := TryInt(Other, 'assign', I);
                end;
            // Each pass opens the RecordRef again, as corpus PR 1629's loop does (FvcTemporalIntoNumberPlaces.al:707-723).
            'loop_reopen':
                for J := 1 to 2 do begin
                    RR.Open(Database::IntoDateRow);
                    FR := RR.Field(2);
                    ClearLastError();
                    Ok := TryInt(FR, 'assign', I);
                    T := T + GetLastErrorText();
                    RR.Close();
                end;
            // The second pass writes after the first pass's failed write on the same RecordRef: no cell has it.
            'loop_no_reopen':
                begin
                    RR.Open(Database::IntoDateRow);
                    for J := 1 to 2 do begin
                        FR := RR.Field(2);
                        ClearLastError();
                        Ok := TryInt(FR, 'assign', I);
                        T := T + GetLastErrorText();
                    end;
                end;
        end;
        if Shape = 'loop_reopen' then
            exit(T);
        if Ok then;
        exit(GetLastErrorText());
    end;
    local procedure Noop()
    begin
    end;
    [TryFunction]
    local procedure TryCallFirst(var FR: FieldRef; X: Integer)
    begin
        Noop();
        FR.Value := X;
    end;
    // The cells' steps (`RR.Field`, `ClearLastError`, the used TryFunction) with `Shape` between `RR.Field` and
    // `ClearLastError`, or the TryFunction called another way, on a RecordRef `RecordRef.Open` (`ViaGetTable` false) or
    // `RecordRef.GetTable` of a local Record nothing used built.
    procedure Between(Shape: Text; ViaGetTable: Boolean): Text
    var Row: Record IntoDateRow; Row2: Record IntoDateRow; Clean: Record IntoDateRow; RR: RecordRef; FR: FieldRef;
        H: Codeunit Helper; Ok: Boolean; T: Text;
    begin
        Clean.DeleteAll();
        if Shape = 'inserted_then_commit' then begin
            Row.DeleteAll();
            Row.K := 1;
            Row.Insert();
        end;
        if ViaGetTable then
            RR.GetTable(Row)
        else
            RR.Open(Database::IntoDateRow);
        if Shape = 'inserted_then_commit' then
            Commit();
        if Shape = 'row_assigned' then
            Row.N := 5;
        FR := RR.Field(2);
        case Shape of
            'commit':
                Commit();
            'other_codeunit_call':
                H.Noop();
            'asserterror':
                asserterror Error('x');
            'rollback':
                asserterror begin
                    Row2.K := 9;
                    Row2.Insert();
                    Error('x');
                end;
            'global_language':
                begin
                    GlobalLanguage(1031);
                    GlobalLanguage(1033);
                end;
        end;
        ClearLastError();
        case Shape of
            'call_in_try':
                Ok := TryCallFirst(FR, 1);
            'try_unused':
                asserterror TryInt(FR, 'assign', 1);
            'try_other_codeunit':
                Ok := H.TryW(FR, 1);
            else
                Ok := TryInt(FR, 'assign', 1);
        end;
        T := Outcome(Ok);
        Clean.DeleteAll();
        exit(T);
    end;
    // The issue's statements: the asserterror write in the frame that opened and called `RR.Field`.
    procedure IssueRepro(Call: Text): Text
    var RR: RecordRef; FR: FieldRef; I: Integer;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        I := 1;
        case Call of
            'value': asserterror FR.Value(I);
            'assign': asserterror FR.Value := I;
        end;
        exit(GetLastErrorText());
    end;
    procedure InTrigger()
    var Row: Record TriggerRow;
    begin
        Row.K := 1;
        Row.Insert(true);
    end;
    [TryFunction]
    local procedure TryW(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
    // A step of the steps probe between the Open and the write, in its shape, then the typed Integer 1 by `Ok := TryW(FR, X)`.
    procedure Step(Step: Text): Text
    var RR: RecordRef; RR2: RecordRef; FR: FieldRef; X: Integer; Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::IntoDateRow);
        if Step = 'reopen' then begin
            RR.Close();
            RR.Open(Database::IntoDateRow);
        end;
        FR := RR.Field(2);
        case Step of
            'commit':
                Commit();
            'second_recordref':
                RR2.Open(Database::IntoDateRow);
            'date_first':
                FR.Value := 20260115D;
            'noop_call':
                Noop();
            'rolled_back_error':
                asserterror Error('x');
        end;
        Ok := TryW(FR, X);
        exit(Outcome(Ok) + ' | after ' + Format(FR.Value, 0, 9));
    end;
    procedure German(): Text
    var RR: RecordRef; FR: FieldRef; I: Integer;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        I := 1;
        GlobalLanguage(1031);
        FR.Value := I;
    end;
}
"#;

fn date_error(text: &str) -> String {
    format!(
        "E: The format of the Date '{text}' does not match your device's date settings.\\\\Make sure that the day, month, and \
         year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the \
         format 'yyyy-mm-dd'. | Evaluate:Conversion"
    )
}

/// The date-format text of `text` alone (`GetLastErrorText`).
fn date_text(text: &str) -> String {
    date_error(text)
        .strip_prefix("E: ")
        .and_then(|t| t.strip_suffix(" | Evaluate:Conversion"))
        .unwrap()
        .to_string()
}

fn cell_args(field: i32, call: &str, x: i32, typed: bool) -> Vec<Value> {
    vec![
        Value::Integer(field),
        Value::Text(call.into()),
        Value::Integer(x),
        Value::Boolean(typed),
    ]
}

/// The record states of corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:70-115), 1629's Close and Open again
/// (FvcTemporalIntoNumberPlaces.al:707-723), and five RecordRef states of corpus PR 2084
/// (FvcIntegerIntoDateRecordStates.al:172-212 at e8d2b4d5): a stored row read by FindFirst or by Get(RecordId), Init,
/// the key written through a FieldRef then Insert, a stored row with a date fetched and handed to GetTable.
const MEASURED_STATES: [&str; 15] = [
    "control",
    "gettable_new",
    "gettable_var",
    "gettable_init",
    "gettable_set",
    "inserted",
    "fetched",
    "otherfield",
    "samefield",
    "reopen",
    "rr_findfirst",
    "rr_get_recordid",
    "rr_init",
    "rr_insert",
    "gettable_stored_date",
];

/// Record kinds and fields the gate reads: a temporary record (corpus PR 2084 measured a temporary RecordRef by
/// `Open(Table, true)`, but the write cannot tell it from a temporary Record handed to GetTable, which no cell measured).
/// Each keeps main's refusal.
const REFUSED_STATES: [&str; 2] = ["temporary", "gettable_temporary"];

/// Record states and steps no cell measured, on a non-temporary record of the session's company: the gate reads none of them, so each is served by the facts at the write (the entry's list of them).
const SERVED_STATES: [&str; 42] = [
    "date_key",
    "open_company",
    "reopen_otherfield",
    "first_variable",
    "first_boolean",
    "first_biginteger",
    "first_variant",
    "first_value_call",
    "first_eight",
    "first_date_variant",
    "first_other_date",
    "gettable_variant_global",
    "rr_setrange",
    "rr_reset",
    "settable_after",
    "two_fields",
    "validate_other",
    "key_written",
    "set_load_fields",
    "duplicate",
    "rr_copy",
    "gettable_variant_ref",
    "field_index",
    "blob_table",
    "text_table",
    "gettable_global",
    "gettable_var_param",
    "gettable_filtered",
    "gettable_findfirst",
    "gettable_modified",
    "gettable_copy_of",
    "gettable_date_assigned",
    "gettable_twice",
    "gettable_after_close",
    "gettable_then_insert",
    "gettable_variant_inserted",
    "keyref_between",
    "record_method_between",
    "clear_between",
    "rr_assign",
    "fieldref_copy",
    "fieldref_in_variant",
];

fn key_position(table: i32, route: &str, field: i32, current: i32) -> Result<Value, al_builtins::native::Signal> {
    let args = vec![
        Value::Integer(table),
        Value::Text(route.into()),
        Value::Integer(field),
        Value::Integer(current),
    ];
    al_testkit::run_with(SRC, "C", "KeyPosition", args).map(|r| r.0)
}

/// Outside the primary key no key is a fact of the rule: main serves them all. In the primary key the shapes corpus PR 2220
/// measured are served ([`PRIMARY_KEYS`] has those of corpus PRs 2259 and 2273, `fieldref_integer_into_primary_key_date.rs` the record states and routes).
#[test]
fn a_date_field_is_served_in_every_measured_key_position_and_with_every_current_key() {
    const ROW: i32 = 50731;
    let mut wrong = Vec::new();
    for (table, route, field, current) in [
        // No key; alone in a plain secondary key, by the three routes (2219).
        (ROW, "field", 3, 0),
        (ROW, "field", 2, 0),
        (ROW, "keyindex", 2, 0),
        (ROW, "keyref", 2, 0),
        // First and second of two, in two keys, Enabled = false, SumIndexFields, an extension's key; its own key current (2220).
        (ROW, "field", 5, 0),
        (ROW, "field", 6, 0),
        (ROW, "field", 7, 0),
        (ROW, "field", 8, 0),
        (ROW, "field", 9, 0),
        (ROW, "field", 10, 0),
        (ROW, "field", 2, 2),
        // The primary key, alone and second of two (2220).
        (50719, "field", 1, 0),
        (50733, "field", 2, 0),
        // First, second and third of three; Unique, IncludedFields, MaintainSqlIndex, MaintainSiftIndex, ObsoleteState =
        // Pending, SumIndexFields with MaintainSiftIndex, SqlIndex; first in a primary key of two, alone in a primary key that is not clustered (2220).
        (ROW, "field", 11, 0),
        (ROW, "field", 12, 0),
        (ROW, "field", 13, 0),
        (ROW, "field", 14, 0),
        (ROW, "field", 15, 0),
        (ROW, "field", 16, 0),
        (ROW, "field", 17, 0),
        (ROW, "field", 18, 0),
        (ROW, "field", 19, 0),
        (ROW, "field", 20, 0),
        (50734, "field", 1, 0),
        (50735, "field", 1, 0),
        // No cell, served as on main: a current key without the field for a field in a secondary key, and in no key.
        (ROW, "field", 2, 3),
        (ROW, "field", 3, 2),
    ] {
        wrong.extend(
            served_1(|| key_position(table, route, field, current))
                .map(|w| format!("{table} {route} {field} {current}: {w}")),
        );
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// Runs `KeyPosition` on a table of its own: the Date field `D` (number 1) in the keys `keys`.
fn date_keys(keys: &str) -> Result<Value, al_builtins::native::Signal> {
    let table = format!(
        "table 50737 KeyRow {{ fields {{ field(1; D; Date) {{ }} field(2; A; Integer) {{ }} field(3; B; Integer) {{ }} \
         field(4; C; Integer) {{ }} field(5; E; Integer) {{ }} field(6; F; Decimal) {{ }} field(7; G; BigInteger) {{ }} \
         field(8; H; Code[20]) {{ }} field(9; I; Decimal) {{ }} field(10; J; Duration) {{ }} }} keys {{ {keys} }} }}"
    );
    let args = vec![
        Value::Integer(50737),
        Value::Text("field".into()),
        Value::Integer(1),
        Value::Integer(0),
    ];
    al_testkit::run_with(&format!("{SRC}\n{table}"), "C", "KeyPosition", args).map(|r| r.0)
}

/// The primary keys of corpus PR 2259 (FvcIntegerIntoDateMoreKeyShapes.al, the tables :108-277 at 902c51a2, and the one of
/// FvcIntegerIntoPrimaryKeyDateRoutes.al with two secondary keys) and of corpus PR 2273 (FvcIntegerIntoPkDateKeyProperties.al, the
/// tables :69-257 at 46a8f720, and the one of FvcIntegerIntoPkDateStoredRows.al beside a key).
const PRIMARY_KEYS: [&str; 22] = [
    "key(PK; D) { Clustered = true; } key(S; A) { }",
    "key(PK; A, D) { Clustered = true; } key(S; D) { } key(T; B) { }",
    "key(PK; D, A, B) { Clustered = true; }",
    "key(PK; A, D, B) { Clustered = true; }",
    "key(PK; A, B, D) { Clustered = true; }",
    "key(PK; A, B, D, C) { Clustered = true; }",
    "key(PK; D, A) { Clustered = true; } key(S; D) { }",
    "key(PK; D, A) { Clustered = true; } key(S; B, D) { }",
    "key(PK; A, D) { Clustered = false; } key(S; B) { Clustered = true; }",
    "key(PK; D) { Clustered = true; SumIndexFields = F; }",
    "key(PK; D) { Clustered = true; MaintainSiftIndex = false; }",
    "key(PK; D) { }",
    "key(PK; A, D) { }",
    "key(PK; D) { Clustered = false; } key(S; B, C) { Clustered = true; }",
    "key(PK; A, D) { Clustered = false; } key(S; B, C) { Clustered = true; }",
    "key(PK; D) { Clustered = false; } key(S; B) { Clustered = true; SumIndexFields = F; }",
    "key(PK; A, D) { Clustered = false; } key(S; B) { Clustered = true; SumIndexFields = F; }",
    "key(PK; D) { Clustered = true; SumIndexFields = A; }",
    "key(PK; D) { Clustered = true; SumIndexFields = A, B; }",
    "key(PK; D) { Clustered = true; SumIndexFields = A, B, C; }",
    "key(PK; D) { Clustered = true; SumIndexFields = G; }",
    "key(PK; D) { Clustered = true; SumIndexFields = J; }",
];

/// Primary keys no cell has: each keeps main's refusal.
const UNMEASURED_PRIMARY_KEYS: [&str; 53] = [
    // Another place or length.
    "key(PK; D, A, B, C) { Clustered = true; }",
    "key(PK; A, D, B, C) { Clustered = true; }",
    "key(PK; A, B, C, D) { Clustered = true; }",
    "key(PK; A, B, D, C, E) { Clustered = true; }",
    // Other secondary keys that hold the field.
    "key(PK; D) { Clustered = true; } key(S; D) { }",
    "key(PK; D, A) { Clustered = true; } key(S; D, B) { }",
    "key(PK; D, A) { Clustered = true; } key(S; B, D, C) { }",
    "key(PK; A, D) { Clustered = true; } key(S; B, D) { }",
    "key(PK; D, A) { Clustered = true; } key(S; D) { } key(T; B, D) { }",
    "key(PK; D, A) { Clustered = true; } key(S; D) { Enabled = false; }",
    "key(PK; D, A, B) { Clustered = true; } key(S; D) { }",
    "key(PK; D, A) { Clustered = true; } key(S; A, D) { }",
    // Properties of the primary key: none written, another one, two, one on a key of two fields, not clustered otherwise.
    "key(PK; D) { Clustered = true; Unique = true; }",
    "key(PK; D) { Clustered = true; MaintainSqlIndex = false; }",
    "key(PK; D) { Clustered = true; MaintainSiftIndex = true; }",
    "key(PK; D) { Clustered = true; SumIndexFields = F; MaintainSiftIndex = false; }",
    "key(PK; D, A) { Clustered = true; SumIndexFields = F; }",
    "key(PK; D, A) { Clustered = true; MaintainSiftIndex = false; }",
    "key(PK; D) { Clustered = false; }",
    "key(PK; D, A) { Clustered = false; } key(S; B) { Clustered = true; }",
    "key(PK; D) { Clustered = false; SumIndexFields = F; } key(S; B) { Clustered = true; }",
    "key(PK; A, D) { Clustered = false; } key(S; D) { Clustered = true; }",
    // Not clustered, the clustered key another one than the cells' or beside a third key.
    "key(PK; D) { Clustered = false; } key(S; B) { Clustered = true; Unique = true; }",
    "key(PK; D) { Clustered = false; } key(S; F) { Clustered = true; }",
    "key(PK; D) { Clustered = false; } key(S; G) { Clustered = true; }",
    "key(PK; A, D) { Clustered = false; } key(S; A) { Clustered = true; }",
    "key(PK; D) { Clustered = false; } key(S; B) { Clustered = true; } key(T; C) { }",
    "key(PK; A, D) { Clustered = false; } key(S; B, C, E) { Clustered = true; }",
    "key(PK; A, D) { Clustered = false; } key(S; B, C) { Clustered = true; SumIndexFields = F; }",
    "key(PK; A, D) { Clustered = false; } key(S; B) { Clustered = true; SumIndexFields = C; }",
    "key(PK; D) { Clustered = false; } key(S; B) { Clustered = true; SumIndexFields = F, I; }",
    "key(PK; D) { Clustered = false; } key(S; B, F) { Clustered = true; }",
    // No property written, in another place or beside a secondary key.
    "key(PK; D, A) { }",
    "key(PK; A, D, B) { }",
    "key(PK; D) { } key(S; A) { }",
    "key(PK; D) { } key(S; A) { Clustered = true; }",
    // SumIndexFields of two fields that are no Integers, of mixed types, of four fields.
    "key(PK; D) { Clustered = true; SumIndexFields = A, F; }",
    "key(PK; D) { Clustered = true; SumIndexFields = G, A; }",
    "key(PK; D) { Clustered = true; SumIndexFields = A, B, C, E; }",
    "key(PK; D) { Clustered = true; SumIndexFields = F, I; }",
    "key(PK; D) { Clustered = true; SumIndexFields = F, I, A; }",
    // Another field of the primary key, or of the secondary key that holds the Date, than an Integer.
    "key(PK; H, D) { Clustered = true; }",
    "key(PK; D, F) { Clustered = true; }",
    "key(PK; A, H, D) { Clustered = true; }",
    "key(PK; D, A) { Clustered = true; } key(S; H, D) { }",
    "key(PK; H, D) { Clustered = false; } key(S; A) { Clustered = true; }",
    // A secondary key that does not hold the Date, where the cells have none, or another one than the cells'.
    "key(PK; D, A) { Clustered = true; } key(S; D) { } key(T; B) { }",
    "key(PK; D) { Clustered = true; SumIndexFields = F; } key(S; A) { }",
    "key(PK; A, D) { Clustered = true; } key(T; B) { }",
    "key(PK; A, D) { Clustered = true; } key(S; D) { } key(T; B, C) { }",
    "key(PK; A, D) { Clustered = true; } key(S; D) { } key(T; H) { }",
    "key(PK; A, D) { Clustered = true; } key(S; D) { } key(T; B) { Unique = true; }",
    "key(PK; A, D) { Clustered = true; } key(S; D) { } key(T; B) { } key(U; C) { }",
];

#[test]
fn a_date_field_of_the_primary_key_is_served_in_the_measured_shapes_only() {
    let mut wrong = Vec::new();
    for keys in PRIMARY_KEYS {
        wrong.extend(served_1(|| date_keys(keys)).map(|w| format!("served: {keys}: {w}")));
    }
    for keys in UNMEASURED_PRIMARY_KEYS {
        wrong.extend(refused(|| date_keys(keys)).map(|w| format!("refused: {keys}: {w}")));
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// A field of secondary keys only is served as on main, also in the shapes no cell has (a clustered key of two fields, two
/// properties, the third of four).
#[test]
fn a_date_field_of_secondary_keys_keeps_mains_answer() {
    for keys in [
        "key(PK; A) { Clustered = false; } key(S; D) { Clustered = true; }",
        "key(PK; A) { Clustered = false; } key(S; D, B) { Clustered = true; }",
        "key(PK; A) { Clustered = true; } key(S; D) { Unique = true; IncludedFields = B; }",
        "key(PK; A) { Clustered = true; } key(S; B, C, D, E) { }",
        "key(PK; A) { } key(S; D) { } key(T; B, D) { Enabled = false; }",
    ] {
        assert_eq!(served_1(|| date_keys(keys)), None, "{keys}");
    }
}

/// An extension's key on a field of the primary key, which no cell has, and the primary key the compiler adds to a table without a
/// keys section: main's refusal.
#[test]
fn a_date_field_of_the_primary_key_with_a_key_of_an_extension_or_without_a_keys_section_is_refused() {
    let row = "table 50737 KeyRow { fields { field(1; D; Date) { } field(2; A; Integer) { } }";
    for table in [
        format!(
            "{row} keys {{ key(PK; D, A) {{ Clustered = true; }} }} }} tableextension 50738 KeyExt extends KeyRow {{ keys {{ key(S; D) {{ }} }} }}"
        ),
        // The clustered key beside a primary key that is not clustered, in an extension.
        format!(
            "{row} keys {{ key(PK; D) {{ Clustered = false; }} }} }} tableextension 50738 KeyExt extends KeyRow {{ keys {{ key(S; A) {{ Clustered = true; }} }} }}"
        ),
        format!("{row} }}"),
    ] {
        let args = vec![
            Value::Integer(50737),
            Value::Text("field".into()),
            Value::Integer(1),
            Value::Integer(0),
        ];
        let run = || al_testkit::run_with(&format!("{SRC}\n{table}"), "C", "KeyPosition", args).map(|r| r.0);
        assert_eq!(refused(run), None, "{table}");
    }
}

/// The steps between the Open and the write that corpus PR 2021 measures (FvcIntegerIntoDateSteps.al:65-430 at
/// 9cc33b52, run 47785122705): a Commit, a Close and an Open again, a second RecordRef opened on the same table, the
/// Date field written first through the same FieldRef, a call of a local procedure that does nothing, an error an
/// asserterror rolled back.
const STEPS: [&str; 6] = [
    "commit",
    "reopen",
    "second_recordref",
    "date_first",
    "noop_call",
    "rolled_back_error",
];

fn state_args(state: &str, call: &str, x: i32, typed: bool) -> Vec<Value> {
    vec![
        Value::Text(state.into()),
        Value::Text(call.into()),
        Value::Integer(x),
        Value::Boolean(typed),
    ]
}

fn rec_state(state: &str, call: &str, x: i32, typed: bool) -> Result<Value, al_builtins::native::Signal> {
    al_testkit::run_with(SRC, "C", "RecState", state_args(state, call, x, typed)).map(|r| r.0)
}

/// The field's value after the failed call: blank, or the date written or stored first.
fn after(state: &str) -> &'static str {
    if matches!(state, "samefield" | "date_first" | "gettable_stored_date") {
        "2026-01-15"
    } else {
        ""
    }
}

/// Runs `routine` of codeunit C on a target of BC `version`.
fn on_version(version: &str, routine: &str, args: Vec<Value>) -> Result<Value, al_builtins::native::Signal> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(version).unwrap());
    let apps = vec![al_sema::workspace::AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec![],
        files: vec![("f.al".into(), SRC.into())],
    }];
    let (ws, l) = al_sema::lower::compile_for(apps, &Default::default(), &target);
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .unwrap();
    let engine = al_vm::Engine::with_target(l.program, blocked, Some(target));
    let mut s = al_vm::Session::new(engine);
    let inst = s.instance(oi);
    s.call(oi, ri, inst, args).map(|(v, _)| v)
}

/// Runs `run` and checks that it gave the date-format error of the Integer 1 (as the routine's text or as the error it
/// raised) through the entry: `None`, or what it gave instead.
fn served_1(run: impl FnOnce() -> Result<Value, al_builtins::native::Signal>) -> Option<String> {
    clear_hits();
    let r = run();
    let hits = take_hits();
    let text = match &r {
        Ok(Value::Text(s)) => s.to_string(),
        Err(al_builtins::native::Signal::Error(e)) => e.message.to_string(),
        other => return Some(format!("{other:?}")),
    };
    let flagged = hits.contains(&Assumption::FieldRefValueIntegerIntoDate);
    ((text.contains(&date_text("1")), flagged) != (true, true)).then(|| format!("{text} {hits:?}"))
}

/// Runs `run` and checks that it refused the conversion into the Date field, as main does: `None`, or what it gave instead.
fn refused(run: impl FnOnce() -> Result<Value, al_builtins::native::Signal>) -> Option<String> {
    match run() {
        Err(al_builtins::native::Signal::Unsupported(why)) if why.contains("to Date") => None,
        other => Some(format!("{other:?}")),
    }
}

/// FvcIntegerIntoDateRecordStates.al:152-374 (the Integer 1 typed in nine states) and FvcTemporalIntoNumberPlaces.al:832-938
/// (0, 1 and 31, typed and in a Variant, in a used TryFunction): the date-format error of the text and the field unchanged,
/// flagged. The record state is no fact, so every value of the used-TryFunction frame is served in every measured state.
#[test]
fn a_used_try_serves_0_1_and_31_typed_and_refuses_them_in_a_variant_in_every_measured_record_state() {
    for state in MEASURED_STATES {
        for x in [0, 1, 31] {
            for call in ["value", "assign"] {
                assert_eq!(
                    refused(|| rec_state(state, call, x, false)),
                    None,
                    "{state} {x} {call} in a Variant"
                );
                {
                    let typed = true;
                    clear_hits();
                    assert_eq!(
                        al_testkit::text(rec_state(state, call, x, typed)),
                        format!("{} | after {}", date_error(&x.to_string()), after(state)),
                        "{state} {x} {call} typed={typed}"
                    );
                    assert_eq!(
                        take_hits(),
                        vec![Assumption::FieldRefValueIntegerIntoDate],
                        "{state} {x} {call} typed={typed}"
                    );
                }
            }
        }
    }
}

/// FvcTemporalIntoNumberPlaces.al:832-856, :860-884, :888-915, :919-938: 0, 1 and 31, as an Integer and in a Variant, on a
/// RecordRef `RecordRef.Open` built, flagged.
#[test]
fn an_integer_of_0_1_or_31_on_a_fresh_open_raises_the_date_format_error_typed_and_refuses_in_a_variant() {
    for x in [0, 1, 31] {
        for call in ["value", "assign"] {
            let variant = || al_testkit::run_with(SRC, "C", "Cell", cell_args(2, call, x, false)).map(|r| r.0);
            assert_eq!(refused(variant), None, "{x} {call} in a Variant");
            {
                let typed = true;
                clear_hits();
                let got =
                    al_testkit::text(al_testkit::run_with(SRC, "C", "Cell", cell_args(2, call, x, typed)).map(|r| r.0));
                assert_eq!(got, date_error(&x.to_string()), "{x} {call} typed={typed}");
                assert_eq!(
                    take_hits(),
                    vec![Assumption::FieldRefValueIntegerIntoDate],
                    "{x} {call} typed={typed}"
                );
            }
        }
    }
}

/// FvcIntegerIntoDateAssertError.al:68-92, :135-159, :202-226, :269-293 (the BC 28.5 and 29.0 readings): `asserterror
/// FR.Value(X)` and `asserterror FR.Value := X`, X 0, 1 or 31 as an Integer or in a Variant: the date-format error, code
/// Evaluate:Conversion, the field blank, flagged.
#[test]
fn the_issues_asserterror_write_raises_the_date_format_error_typed_and_refuses_in_a_variant() {
    for x in [0, 1, 31] {
        for call in ["value", "assign"] {
            let args = vec![Value::Text(call.into()), Value::Integer(x), Value::Boolean(false)];
            let variant = || al_testkit::run_with(SRC, "AssertT", "Cell", args).map(|r| r.0);
            assert_eq!(refused(variant), None, "{x} {call} in a Variant");
            {
                let typed = true;
                clear_hits();
                let args = vec![Value::Text(call.into()), Value::Integer(x), Value::Boolean(typed)];
                assert_eq!(
                    al_testkit::text(al_testkit::run_with(SRC, "AssertT", "Cell", args).map(|r| r.0)),
                    format!("{} | Evaluate:Conversion | after ", date_text(&x.to_string())),
                    "{x} {call} typed={typed}"
                );
                assert_eq!(
                    take_hits(),
                    vec![Assumption::FieldRefValueIntegerIntoDate],
                    "{x} {call} typed={typed}"
                );
            }
        }
    }
}

/// The steps between the Open and the write that corpus PR 2021 measures, each with the typed Integer 1 in a used
/// TryFunction and under asserterror by `:= X` and by `Value(X)` (FvcIntegerIntoDateSteps.al:432-607 at 9cc33b52): served by the facts at the write, flagged, the field unchanged.
#[test]
fn a_step_between_the_open_and_the_write_is_served_in_both_frames() {
    for step in STEPS {
        clear_hits();
        assert_eq!(
            al_testkit::text(al_testkit::run_with(SRC, "C", "Step", vec![Value::Text(step.into())]).map(|r| r.0)),
            format!("{} | after {}", date_error("1"), after(step)),
            "try {step}"
        );
        assert_eq!(
            take_hits(),
            vec![Assumption::FieldRefValueIntegerIntoDate],
            "try {step}"
        );
        for call in ["assign", "value"] {
            let args = vec![Value::Text(step.into()), Value::Text(call.into())];
            let got = al_testkit::run_with(SRC, "AssertT", "Step", args).map(|r| r.0);
            assert_eq!(
                al_testkit::text(got),
                format!("{} | after {}", date_text("1"), after(step)),
                "asserterror {call} {step}"
            );
            assert!(
                take_hits().contains(&Assumption::FieldRefValueIntegerIntoDate),
                "asserterror {call} {step}"
            );
        }
    }
}

/// Record states, steps, frames and handles the gate does not read: each is served by the facts at the write, flagged.
#[test]
fn a_shape_the_gate_does_not_read_is_served_by_the_facts_at_the_write() {
    let mut wrong = Vec::new();
    for state in SERVED_STATES {
        for call in ["value", "assign"] {
            wrong.extend(served_1(|| rec_state(state, call, 1, true)).map(|w| format!("{state} {call}: {w}")));
        }
    }
    for via_gettable in [false, true] {
        for shape in [
            "commit",
            "other_codeunit_call",
            "asserterror",
            "rollback",
            "global_language",
            "call_in_try",
            "try_other_codeunit",
            "row_assigned",
        ] {
            let args = vec![Value::Text(shape.into()), Value::Boolean(via_gettable)];
            wrong.extend(
                served_1(|| al_testkit::run_with(SRC, "C", "Between", args).map(|r| r.0))
                    .map(|w| format!("between {shape} gettable={via_gettable}: {w}")),
            );
        }
    }
    let args = vec![Value::Text("inserted_then_commit".into()), Value::Boolean(true)];
    wrong.extend(
        served_1(|| al_testkit::run_with(SRC, "C", "Between", args).map(|r| r.0))
            .map(|w| format!("inserted_then_commit: {w}")),
    );
    // Served though no cell has it, since the write cannot tell it from a cell: a FieldRef taken out of a Variant (the
    // same FieldRef value).
    for shape in [
        "try_fieldref_in_variant",
        "local_copy_in_try",
        "field_in_callee",
        "open_in_callee",
        "second_try",
        "loop_no_reopen",
        "loop_reopen",
        "global_recordref",
        "gettable_global_recordref",
        "try_globals_first",
        "try_two_params",
        "arg_expression",
        "handle_to_global",
        "first_handle",
    ] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            served_1(|| al_testkit::run_with(SRC, "C", "Reached", args).map(|r| r.0))
                .map(|w| format!("reached {shape}: {w}")),
        );
    }
    for shape in [
        "callee_var_param",
        "clear_between",
        "gettable",
        "reopened",
        "test_method_as_helper",
        "global_recordref",
        "after_asserterror",
        "after_commit",
        "after_insert",
    ] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            served_1(|| al_testkit::run_with(SRC, "AssertT", "Shape", args).map(|r| r.0))
                .map(|w| format!("asserterror {shape}: {w}")),
        );
    }
    for call in ["value", "assign"] {
        let args = vec![Value::Text(call.into())];
        wrong.extend(
            served_1(|| al_testkit::run_with(SRC, "C", "IssueRepro", args).map(|r| r.0))
                .map(|w| format!("IssueRepro {call}: {w}")),
        );
    }
    for routine in ["FromParam", "VariantParam", "InTrigger"] {
        wrong.extend(served_1(|| al_testkit::run_in(SRC, "C", routine)).map(|w| format!("{routine}: {w}")));
    }
    assert!(wrong.is_empty(), "not served: {wrong:#?}");
}

/// A write the gate does not own keeps main's refusal: a receiver no cell writes through (a global FieldRef, a by-value
/// FieldRef parameter, an array element, `RR.Field(2)`, a call whose own write runs one call below the asserterror),
/// and more than one trap running (a used TryFunction called from a used TryFunction, a lone asserterror inside an
/// asserterror block, a lone asserterror inside a TryFunction whose result is not used).
#[test]
fn a_write_in_a_frame_or_through_a_receiver_no_cell_has_keeps_mains_refusal() {
    let mut wrong = Vec::new();
    for shape in [
        "by_value_fieldref",
        "global_fieldref",
        "global_in_var_try",
        "nested_tries",
        "run_lone",
        "run_try",
        "variant_option_member",
        "try_array_fieldref",
        "try_field_call",
    ] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            refused(|| al_testkit::run_with(SRC, "C", "Reached", args).map(|r| r.0))
                .map(|w| format!("reached {shape}: {w}")),
        );
    }
    for shape in [
        "global_fieldref",
        "receiver_call_writes",
        "receiver_index_call",
        "receiver_field_call",
        "nested_open_inside_outer",
        "lone_in_unused_try",
    ] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            refused(|| al_testkit::run_with(SRC, "AssertT", "Shape", args).map(|r| r.0))
                .map(|w| format!("asserterror {shape}: {w}")),
        );
    }
    assert!(wrong.is_empty(), "not refused: {wrong:#?}");
}

/// A temporary record and a Date field in the primary key keep main's refusal.
#[test]
fn a_record_kind_or_field_the_cells_do_not_have_keeps_mains_refusal() {
    let mut wrong = Vec::new();
    for state in REFUSED_STATES {
        for call in ["value", "assign"] {
            wrong.extend(refused(|| rec_state(state, call, 1, true)).map(|w| format!("{state} {call}: {w}")));
        }
    }
    assert!(wrong.is_empty(), "not refused: {wrong:#?}");
}

/// The write outside the two frames keeps main's refusal: in the frame that opened, in a callee that is no TryFunction, two
/// calls below the TryFunction, a TryFunction whose result is not used, a used TryFunction called inside an asserterror, a
/// procedure handed the RecordRef by value, and an asserterror whose body is a block or holds more than the write.
#[test]
fn a_write_outside_a_used_try_or_a_lone_asserterror_keeps_mains_refusal() {
    let mut wrong = Vec::new();
    for shape in ["same_frame", "not_try", "two_deep", "try_in_asserterror"] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            refused(|| al_testkit::run_with(SRC, "C", "Reached", args).map(|r| r.0))
                .map(|w| format!("reached {shape}: {w}")),
        );
    }
    for via_gettable in [false, true] {
        let args = vec![Value::Text("try_unused".into()), Value::Boolean(via_gettable)];
        wrong.extend(
            refused(|| al_testkit::run_with(SRC, "C", "Between", args).map(|r| r.0))
                .map(|w| format!("try_unused gettable={via_gettable}: {w}")),
        );
    }
    for routine in ["ByValueRef", "SecondWrite"] {
        wrong.extend(refused(|| al_testkit::run_in(SRC, "C", routine)).map(|w| format!("{routine}: {w}")));
    }
    for shape in ["plain", "block_before_open", "block_two_statements", "block_one_write"] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            refused(|| al_testkit::run_with(SRC, "AssertT", "Shape", args).map(|r| r.0))
                .map(|w| format!("asserterror {shape}: {w}")),
        );
    }
    assert!(wrong.is_empty(), "not refused: {wrong:#?}");
}

/// A written value that is no plain local variable or by-value parameter keeps `FieldRef.Value#1` and main's refusal: a
/// literal, an expression, a global, a `var` parameter, a field, a parenthesized name, a FieldRef's value or a FieldRef.
#[test]
fn a_written_value_that_is_no_plain_local_keeps_mains_refusal() {
    let mut wrong = Vec::new();
    for shape in [
        "source_value",
        "source_value_call",
        "source_fieldref",
        "source_validate",
        "try_literal_value",
        "try_literal_assign",
        "try_var_integer",
        "try_global_integer",
    ] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            refused(|| al_testkit::run_with(SRC, "C", "Reached", args).map(|r| r.0))
                .map(|w| format!("reached {shape}: {w}")),
        );
    }
    for shape in [
        "literal_value",
        "literal_assign",
        "expression",
        "global_integer",
        "record_field",
        "parens",
    ] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            refused(|| al_testkit::run_with(SRC, "AssertT", "Shape", args).map(|r| r.0))
                .map(|w| format!("asserterror {shape}: {w}")),
        );
    }
    for shape in [
        "fieldref_value",
        "fieldref_value_call",
        "fieldref_value_parens",
        "fieldref",
        "fieldref_call",
        "validate_fieldref",
        "validate_fieldref_value",
    ] {
        let args = vec![Value::Text(shape.into())];
        wrong.extend(
            refused(|| al_testkit::run_with(SRC, "C", "Written", args).map(|r| r.0))
                .map(|w| format!("written {shape}: {w}")),
        );
    }
    assert!(wrong.is_empty(), "not refused: {wrong:#?}");
}

/// Shapes no cell measured keep main's refusal: the Integers 2 and 30 (also under asserterror), a FlowFilter or FlowField
/// Date field, Validate, a BigInteger or a Decimal, an Integer into a Time or DateTime field, Record.Validate with a Variant,
/// another session language.
#[test]
fn an_unmeasured_value_field_or_session_keeps_mains_refusal() {
    for x in [2, 30] {
        let why = refusal(al_testkit::run_with(SRC, "C", "Cell", cell_args(2, "assign", x, true)).map(|r| r.0));
        assert!(
            why.contains(&format!("conversion of Integer {x} to Date")),
            "{x}: {why}"
        );
    }
    let why = refusal(al_testkit::run_with(SRC, "AssertT", "Shape", vec![Value::Text("two".into())]).map(|r| r.0));
    assert!(why.contains("conversion of Integer 2 to Date"), "asserterror 2: {why}");
    // The probe's Date field is a Normal one: a FlowFilter and a FlowField keep main's refusal.
    for field in [5, 6] {
        let why = refusal(al_testkit::run_with(SRC, "C", "Cell", cell_args(field, "assign", 1, true)).map(|r| r.0));
        assert!(why.contains("conversion of Integer 1 to Date"), "field {field}: {why}");
    }
    let why = refusal(al_testkit::run_with(SRC, "C", "Cell", cell_args(2, "validate", 1, true)).map(|r| r.0));
    assert!(why.contains("conversion of Integer 1 to Date"), "validate: {why}");
    for (field, ty) in [(3, "Time"), (4, "DateTime")] {
        let why = refusal(al_testkit::run_with(SRC, "C", "Cell", cell_args(field, "assign", 1, true)).map(|r| r.0));
        assert!(why.contains(&format!("conversion of Integer 1 to {ty}")), "{ty}: {why}");
    }
    for (kind, name) in [("biginteger", "BigInteger"), ("decimal", "Decimal")] {
        let why = refusal(al_testkit::run_with(SRC, "C", "Other", vec![Value::Text(kind.into())]).map(|r| r.0));
        assert!(
            why.contains(&format!("conversion of {name} 1 to Date")),
            "{kind}: {why}"
        );
    }
    let why = refusal(al_testkit::run_in(SRC, "C", "RecordValidateVariant"));
    assert!(
        why.contains("conversion of Integer 1 to Date"),
        "Record.Validate: {why}"
    );
    let why = refusal(al_testkit::run_in(SRC, "C", "German"));
    assert!(why.contains("conversion of Integer 1 to Date"), "German: {why}");
}

/// FvcIntegerIntoDateRecordStates.al:152-374 (the BC 27.5 readings): main's conversion error in every record state, the
/// field unchanged, unflagged.
#[test]
fn on_the_oldest_major_an_integer_1_into_a_date_field_keeps_mains_conversion_error_in_every_record_state() {
    for state in MEASURED_STATES {
        for call in ["value", "assign"] {
            clear_hits();
            assert_eq!(
                al_testkit::text(on_version("27.5", "RecState", state_args(state, call, 1, true))),
                format!(
                    "E: Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavInteger to System.DateTime. | Conversion | after {}",
                    after(state)
                ),
                "{state} {call}"
            );
            assert!(take_hits().is_empty(), "{state} {call}");
        }
    }
}

/// A value written as a Variant converts as on main (a Variant into an Integer and a Date field), and the typed Integer 1
/// written after it into a RecordRef opened anew is served: the written-type flag ends with its call.
#[test]
fn a_variant_write_keeps_mains_conversion_and_ends_before_the_next_write() {
    clear_hits();
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "VariantThenTyped")),
        format!("42 2026-01-15 {}", date_error("1"))
    );
    assert_eq!(take_hits(), vec![Assumption::FieldRefValueIntegerIntoDate]);
}

/// On a major the corpus does not cover no cell is measured: main's refusal.
#[test]
fn on_a_major_the_corpus_does_not_cover_an_integer_into_a_date_field_refuses() {
    let why = refusal(on_version("30.0", "Cell", cell_args(2, "assign", 1, true)));
    assert!(why.contains("conversion of Integer 1 to Date"), "{why}");
}
