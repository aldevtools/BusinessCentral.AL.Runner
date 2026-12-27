// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-setcurrentkey-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own tables 71582 and 71583, test codeunit 71584
// local object: the CalcFormula definition is what the tests measure (a lookup of a Code[20] field, linked by three fields).
// Probe (al-runner issues 10555 and 6924): SetCurrentKey on a Lookup FlowField of type Code[20] together with a filter on the SAME field. The
//   shape of a partner suite: SetCurrentKey("Group Code"), SetRange("Group Code", x), then Count(), or a FindSet() loop that validates a field and modifies each row, then FindFirst().
// Area: the key ("Group Code") alone, before the primary key field and before a stored field; ascending and descending; without a calculation and with
//   SetAutoCalcFields; eight filters on the lookup field (none, one value, blank, a range, two values, not a value, a wildcard, no match). Per cell: Count, IsEmpty,
//   FindFirst, FindLast, the FindSet order with the value that the row read holds, and Next(-1) from the last row.
//   Then the loop with a write, per read method (FindSet, FindSet(true), FindFirst, Find('-')), and the same key and filter on a copy and on a RecordRef.
//   Seed: ten lines with the values 10, 9, G10, G2 and blank. Two lines are blank: one source row has a blank value, one line has no source row. The ids run against
//   the value order. As Code text 10 comes before 9 and G10 before G2.
//   Record methods on the looping record (SetCurrentKey_CodeLookup_RecordMethods_*), al-runner issue 6924: the OnValidate of a standard table calls FieldCaption and TestField
//   on such a record. The corpus CI measured these six tests on 27.5, 28.5 and 29.0 too (same values).
// Existing pins: KeyLookupFlowFieldFirst.al has a filter on a Boolean lookup in the key; KeyLookupFlowFieldMixed.al has Integer and DateTime lookups with filters on other fields.
// Not measured: a loop that changes the looked up value of a row (it then moves or leaves the filter), a temporary record, a lookup of a Code field in a table extension.
// BC versions: measured by the corpus CI on 27.5, 28.5 and 29.0 (same values on all three)

table 71582 "REC CKF Source"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc. Type"; Option) { OptionMembers = Quote,"Order"; }
        field(2; "Doc. No."; Code[20]) { }
        field(3; "Line No."; Integer) { }
        field(10; "Group Code"; Code[20]) { }
    }

    keys { key(PK; "Doc. Type", "Doc. No.", "Line No.") { Clustered = true; } }
}

table 71583 "REC CKF Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Source Type"; Option) { OptionMembers = Quote,"Order"; }
        field(3; "Source No."; Code[20]) { }
        field(4; "Source Line No."; Integer) { }
        field(5; Seq; Integer) { }
        field(6; Written; Integer) { }
        field(7; Qty; Integer)
        {
            trigger OnValidate()
            begin
                Note := FieldCaption(Qty) + '/' + Rec.FieldCaption("Group Code") + '/' + TableCaption();
                TestField(Seq);
                Rec.TestField("Group Code", 'G2');
                Written := Qty;
            end;
        }
        field(8; Note; Text[100]) { }
        field(10; "Group Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC CKF Source"."Group Code" where("Doc. Type" = field("Source Type"), "Doc. No." = field("Source No."), "Line No." = field("Source Line No.")));
            Editable = false;
        }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 71584 "REC CKF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        S: Record "REC CKF Source";
        L: Record "REC CKF Line";
    begin
        S.DeleteAll();
        L.DeleteAll();
        AddLine(1, 10, 5); AddSource(10, 'G2');
        AddLine(2, 20, 3); AddSource(20, '10');
        AddLine(3, 30, 1); AddSource(30, 'G2');
        AddLine(4, 40, 2); AddSource(40, '');
        AddLine(5, 50, 4); AddSource(50, 'G10');
        AddLine(6, 60, 2); AddSource(60, '9');
        AddLine(7, 70, 3); AddSource(70, 'G2');
        AddLine(8, 80, 1);
        AddLine(9, 90, 2); AddSource(90, 'G10');
        AddLine(10, 100, 1); AddSource(100, '10');
    end;

    local procedure AddSource(LineNo: Integer; GroupCode: Code[20])
    var
        S: Record "REC CKF Source";
    begin
        S."Doc. Type" := S."Doc. Type"::"Order";
        S."Doc. No." := 'D1';
        S."Line No." := LineNo;
        S."Group Code" := GroupCode;
        S.Insert();
    end;

    local procedure AddLine(Id: Integer; SourceLineNo: Integer; Seq: Integer)
    var
        L: Record "REC CKF Line";
    begin
        L.Id := Id;
        L."Source Type" := L."Source Type"::"Order";
        L."Source No." := 'D1';
        L."Source Line No." := SourceLineNo;
        L.Seq := Seq;
        L.Insert();
    end;

    local procedure FilterName(FilterNo: Integer): Text
    begin
        case FilterNo of
            0:
                exit('no filter');
            1:
                exit('one value');
            2:
                exit('blank');
            3:
                exit('a range');
            4:
                exit('two values');
            5:
                exit('not a value');
            6:
                exit('a wildcard');
            7:
                exit('no match');
        end;
    end;

    local procedure SetGroupFilter(var L: Record "REC CKF Line"; FilterNo: Integer)
    begin
        L.SetRange("Group Code");
        case FilterNo of
            1:
                L.SetRange("Group Code", 'G2');
            2:
                L.SetRange("Group Code", '');
            3:
                L.SetRange("Group Code", '10', 'G10');
            4:
                L.SetFilter("Group Code", '%1|%2', '9', 'G10');
            5:
                L.SetFilter("Group Code", '<>%1', 'G2');
            6:
                L.SetFilter("Group Code", 'G*');
            7:
                L.SetRange("Group Code", 'ZZ');
        end;
    end;

    local procedure RowText(var L: Record "REC CKF Line"): Text
    begin
        exit(Format(L.Id) + ':' + L."Group Code");
    end;

    local procedure Rows(var L: Record "REC CKF Line") Result: Text
    begin
        Result := 'n=' + Format(L.Count()) + ' empty=' + Format(L.IsEmpty(), 0, 9);
        if L.FindFirst() then
            Result += ' first=' + RowText(L)
        else
            Result += ' first=none';
        if L.FindLast() then
            Result += ' last=' + RowText(L)
        else
            Result += ' last=none';
        Result += ' fwd=';
        if L.FindSet() then
            repeat
                Result += RowText(L) + ' ';
            until L.Next() = 0;
        Result += 'back=';
        if L.FindLast() then begin
            Result += Format(L.Id);
            while L.Next(-1) <> 0 do
                Result += ' ' + Format(L.Id);
        end;
    end;

    local procedure FilterCells(var Observer: Codeunit "Probe Observer"; KeyNo: Integer; Descending: Boolean; AutoCalc: Boolean)
    var
        L: Record "REC CKF Line";
        Answer: Boolean;
        FilterNo: Integer;
    begin
        case KeyNo of
            1:
                Answer := L.SetCurrentKey("Group Code");
            2:
                Answer := L.SetCurrentKey("Group Code", Id);
            3:
                Answer := L.SetCurrentKey("Group Code", Seq);
        end;
        Observer.Observe('SetCurrentKey', Format(Answer, 0, 9));
        Observer.Observe('CurrentKey', L.CurrentKey());
        if Descending then
            L.Ascending(false);
        if AutoCalc then
            L.SetAutoCalcFields("Group Code");
        for FilterNo := 0 to 7 do begin
            SetGroupFilter(L, FilterNo);
            Observer.Observe(FilterName(FilterNo), Rows(L));
        end;
    end;

    local procedure StartRead(var L: Record "REC CKF Line"; ReadNo: Integer): Boolean
    begin
        case ReadNo of
            1:
                exit(L.FindSet());
            2:
                exit(L.FindSet(true));
            3:
                exit(L.FindFirst());
            4:
                exit(L.Find('-'));
        end;
    end;

    local procedure LoopCells(var Observer: Codeunit "Probe Observer"; ReadNo: Integer)
    begin
        LoopCell(Observer, ReadNo, 1, false);
        LoopCell(Observer, ReadNo, 4, false);
        LoopCell(Observer, ReadNo, 1, true);
        LoopCell(Observer, ReadNo, 4, true);
    end;

    local procedure LoopCell(var Observer: Codeunit "Probe Observer"; ReadNo: Integer; FilterNo: Integer; Descending: Boolean)
    var
        Prefix: Text;
    begin
        Prefix := FilterName(FilterNo) + ', asc, ';
        if Descending then
            Prefix := FilterName(FilterNo) + ', desc, ';
        Observer.Observe(Prefix + 'no write', Loop(ReadNo, FilterNo, Descending, 0));
        Observer.Observe(Prefix + 'Modify(false)', Loop(ReadNo, FilterNo, Descending, 1));
        Observer.Observe(Prefix + 'Modify(true)', Loop(ReadNo, FilterNo, Descending, 2));
        Observer.Observe(Prefix + 'Validate and Modify(true)', Loop(ReadNo, FilterNo, Descending, 3));
    end;

    local procedure Loop(ReadNo: Integer; FilterNo: Integer; Descending: Boolean; WriteNo: Integer) Result: Text
    var
        L: Record "REC CKF Line";
        W: Record "REC CKF Line";
        Reads: Integer;
    begin
        W.ModifyAll(Written, 0);
        L.SetCurrentKey("Group Code");
        L.Ascending(not Descending);
        SetGroupFilter(L, FilterNo);
        Result := 'read=';
        if StartRead(L, ReadNo) then
            repeat
                Reads += 1;
                Result += RowText(L) + ' ';
                if WriteNo > 0 then begin
                    if WriteNo = 3 then
                        L.Validate(Written, 1)
                    else
                        L.Written := 1;
                    L.Modify(WriteNo >= 2);
                end;
            until (L.Next() = 0) or (Reads > 20);
        L.FindFirst();
        W.SetRange(Written, 1);
        Result += 'again=' + Format(L.Id) + ' written=' + Format(W.Count());
    end;

    local procedure RouteCells(var Observer: Codeunit "Probe Observer")
    var
        L: Record "REC CKF Line";
        CopyOfL: Record "REC CKF Line";
        Ref: RecordRef;
        FilterNo: Integer;
        Result: Text;
    begin
        L.SetCurrentKey("Group Code");
        for FilterNo := 1 to 7 do begin
            SetGroupFilter(L, FilterNo);
            CopyOfL.Copy(L);
            Result := 'n=' + Format(CopyOfL.Count()) + ' ';
            if CopyOfL.FindSet() then
                repeat
                    Result += Format(CopyOfL.Id) + ' ';
                until CopyOfL.Next() = 0;
            Observer.Observe('Copy, ' + FilterName(FilterNo), Result);
            Ref.GetTable(L);
            Result := 'n=' + Format(Ref.Count()) + ' ';
            if Ref.FindSet() then
                repeat
                    Result += Format(Ref.Field(1).Value()) + ' ';
                until Ref.Next() = 0;
            Observer.Observe('RecordRef, ' + FilterName(FilterNo), Result);
        end;
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCode_Ascending_NoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code) and no Ascending call, a filter on the lookup field chooses the rows, and they come in order of the looked up Code value, then of the rest of the key; the row read holds the value without CalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 1, false, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code');
        Observer.Expect('no filter', 'n=10 empty=false first=4: last=7:G2 fwd=4: 8: 2:10 10:10 6:9 5:G10 9:G10 1:G2 3:G2 7:G2 back=7 3 1 9 5 6 10 2 8 4');
        Observer.Expect('one value', 'n=3 empty=false first=1:G2 last=7:G2 fwd=1:G2 3:G2 7:G2 back=7 3 1');
        Observer.Expect('blank', 'n=2 empty=false first=4: last=8: fwd=4: 8: back=8 4');
        Observer.Expect('a range', 'n=5 empty=false first=2:10 last=9:G10 fwd=2:10 10:10 6:9 5:G10 9:G10 back=9 5 6 10 2');
        Observer.Expect('two values', 'n=3 empty=false first=6:9 last=9:G10 fwd=6:9 5:G10 9:G10 back=9 5 6');
        Observer.Expect('not a value', 'n=7 empty=false first=4: last=9:G10 fwd=4: 8: 2:10 10:10 6:9 5:G10 9:G10 back=9 5 6 10 2 8 4');
        Observer.Expect('a wildcard', 'n=5 empty=false first=5:G10 last=7:G2 fwd=5:G10 9:G10 1:G2 3:G2 7:G2 back=7 3 1 9 5');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCode_Ascending_AutoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code) and no Ascending call, a filter on the lookup field chooses the rows, and they come in order of the looked up Code value, then of the rest of the key; the row read holds the value with SetAutoCalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 1, false, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code');
        Observer.Expect('no filter', 'n=10 empty=false first=4: last=7:G2 fwd=4: 8: 2:10 10:10 6:9 5:G10 9:G10 1:G2 3:G2 7:G2 back=7 3 1 9 5 6 10 2 8 4');
        Observer.Expect('one value', 'n=3 empty=false first=1:G2 last=7:G2 fwd=1:G2 3:G2 7:G2 back=7 3 1');
        Observer.Expect('blank', 'n=2 empty=false first=4: last=8: fwd=4: 8: back=8 4');
        Observer.Expect('a range', 'n=5 empty=false first=2:10 last=9:G10 fwd=2:10 10:10 6:9 5:G10 9:G10 back=9 5 6 10 2');
        Observer.Expect('two values', 'n=3 empty=false first=6:9 last=9:G10 fwd=6:9 5:G10 9:G10 back=9 5 6');
        Observer.Expect('not a value', 'n=7 empty=false first=4: last=9:G10 fwd=4: 8: 2:10 10:10 6:9 5:G10 9:G10 back=9 5 6 10 2 8 4');
        Observer.Expect('a wildcard', 'n=5 empty=false first=5:G10 last=7:G2 fwd=5:G10 9:G10 1:G2 3:G2 7:G2 back=7 3 1 9 5');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCode_Descending_NoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code) and Ascending(false), a filter on the lookup field chooses the rows, and they come in reverse order of the looked up Code value, then of the rest of the key; the row read holds the value without CalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 1, true, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code');
        Observer.Expect('no filter', 'n=10 empty=false first=7:G2 last=4: fwd=7:G2 3:G2 1:G2 9:G10 5:G10 6:9 10:10 2:10 8: 4: back=4 8 2 10 6 5 9 1 3 7');
        Observer.Expect('one value', 'n=3 empty=false first=7:G2 last=1:G2 fwd=7:G2 3:G2 1:G2 back=1 3 7');
        Observer.Expect('blank', 'n=2 empty=false first=8: last=4: fwd=8: 4: back=4 8');
        Observer.Expect('a range', 'n=5 empty=false first=9:G10 last=2:10 fwd=9:G10 5:G10 6:9 10:10 2:10 back=2 10 6 5 9');
        Observer.Expect('two values', 'n=3 empty=false first=9:G10 last=6:9 fwd=9:G10 5:G10 6:9 back=6 5 9');
        Observer.Expect('not a value', 'n=7 empty=false first=9:G10 last=4: fwd=9:G10 5:G10 6:9 10:10 2:10 8: 4: back=4 8 2 10 6 5 9');
        Observer.Expect('a wildcard', 'n=5 empty=false first=7:G2 last=5:G10 fwd=7:G2 3:G2 1:G2 9:G10 5:G10 back=5 9 1 3 7');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCode_Descending_AutoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code) and Ascending(false), a filter on the lookup field chooses the rows, and they come in reverse order of the looked up Code value, then of the rest of the key; the row read holds the value with SetAutoCalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 1, true, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code');
        Observer.Expect('no filter', 'n=10 empty=false first=7:G2 last=4: fwd=7:G2 3:G2 1:G2 9:G10 5:G10 6:9 10:10 2:10 8: 4: back=4 8 2 10 6 5 9 1 3 7');
        Observer.Expect('one value', 'n=3 empty=false first=7:G2 last=1:G2 fwd=7:G2 3:G2 1:G2 back=1 3 7');
        Observer.Expect('blank', 'n=2 empty=false first=8: last=4: fwd=8: 4: back=4 8');
        Observer.Expect('a range', 'n=5 empty=false first=9:G10 last=2:10 fwd=9:G10 5:G10 6:9 10:10 2:10 back=2 10 6 5 9');
        Observer.Expect('two values', 'n=3 empty=false first=9:G10 last=6:9 fwd=9:G10 5:G10 6:9 back=6 5 9');
        Observer.Expect('not a value', 'n=7 empty=false first=9:G10 last=4: fwd=9:G10 5:G10 6:9 10:10 2:10 8: 4: back=4 8 2 10 6 5 9');
        Observer.Expect('a wildcard', 'n=5 empty=false first=7:G2 last=5:G10 fwd=7:G2 3:G2 1:G2 9:G10 5:G10 back=5 9 1 3 7');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCodeId_Ascending_NoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code,Id) and no Ascending call, a filter on the lookup field chooses the rows, and they come in order of the looked up Code value, then of the rest of the key; the row read holds the value without CalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 2, false, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code,Id');
        Observer.Expect('no filter', 'n=10 empty=false first=4: last=7:G2 fwd=4: 8: 2:10 10:10 6:9 5:G10 9:G10 1:G2 3:G2 7:G2 back=7 3 1 9 5 6 10 2 8 4');
        Observer.Expect('one value', 'n=3 empty=false first=1:G2 last=7:G2 fwd=1:G2 3:G2 7:G2 back=7 3 1');
        Observer.Expect('blank', 'n=2 empty=false first=4: last=8: fwd=4: 8: back=8 4');
        Observer.Expect('a range', 'n=5 empty=false first=2:10 last=9:G10 fwd=2:10 10:10 6:9 5:G10 9:G10 back=9 5 6 10 2');
        Observer.Expect('two values', 'n=3 empty=false first=6:9 last=9:G10 fwd=6:9 5:G10 9:G10 back=9 5 6');
        Observer.Expect('not a value', 'n=7 empty=false first=4: last=9:G10 fwd=4: 8: 2:10 10:10 6:9 5:G10 9:G10 back=9 5 6 10 2 8 4');
        Observer.Expect('a wildcard', 'n=5 empty=false first=5:G10 last=7:G2 fwd=5:G10 9:G10 1:G2 3:G2 7:G2 back=7 3 1 9 5');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCodeId_Ascending_AutoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code,Id) and no Ascending call, a filter on the lookup field chooses the rows, and they come in order of the looked up Code value, then of the rest of the key; the row read holds the value with SetAutoCalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 2, false, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code,Id');
        Observer.Expect('no filter', 'n=10 empty=false first=4: last=7:G2 fwd=4: 8: 2:10 10:10 6:9 5:G10 9:G10 1:G2 3:G2 7:G2 back=7 3 1 9 5 6 10 2 8 4');
        Observer.Expect('one value', 'n=3 empty=false first=1:G2 last=7:G2 fwd=1:G2 3:G2 7:G2 back=7 3 1');
        Observer.Expect('blank', 'n=2 empty=false first=4: last=8: fwd=4: 8: back=8 4');
        Observer.Expect('a range', 'n=5 empty=false first=2:10 last=9:G10 fwd=2:10 10:10 6:9 5:G10 9:G10 back=9 5 6 10 2');
        Observer.Expect('two values', 'n=3 empty=false first=6:9 last=9:G10 fwd=6:9 5:G10 9:G10 back=9 5 6');
        Observer.Expect('not a value', 'n=7 empty=false first=4: last=9:G10 fwd=4: 8: 2:10 10:10 6:9 5:G10 9:G10 back=9 5 6 10 2 8 4');
        Observer.Expect('a wildcard', 'n=5 empty=false first=5:G10 last=7:G2 fwd=5:G10 9:G10 1:G2 3:G2 7:G2 back=7 3 1 9 5');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCodeId_Descending_NoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code,Id) and Ascending(false), a filter on the lookup field chooses the rows, and they come in reverse order of the looked up Code value, then of the rest of the key; the row read holds the value without CalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 2, true, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code,Id');
        Observer.Expect('no filter', 'n=10 empty=false first=7:G2 last=4: fwd=7:G2 3:G2 1:G2 9:G10 5:G10 6:9 10:10 2:10 8: 4: back=4 8 2 10 6 5 9 1 3 7');
        Observer.Expect('one value', 'n=3 empty=false first=7:G2 last=1:G2 fwd=7:G2 3:G2 1:G2 back=1 3 7');
        Observer.Expect('blank', 'n=2 empty=false first=8: last=4: fwd=8: 4: back=4 8');
        Observer.Expect('a range', 'n=5 empty=false first=9:G10 last=2:10 fwd=9:G10 5:G10 6:9 10:10 2:10 back=2 10 6 5 9');
        Observer.Expect('two values', 'n=3 empty=false first=9:G10 last=6:9 fwd=9:G10 5:G10 6:9 back=6 5 9');
        Observer.Expect('not a value', 'n=7 empty=false first=9:G10 last=4: fwd=9:G10 5:G10 6:9 10:10 2:10 8: 4: back=4 8 2 10 6 5 9');
        Observer.Expect('a wildcard', 'n=5 empty=false first=7:G2 last=5:G10 fwd=7:G2 3:G2 1:G2 9:G10 5:G10 back=5 9 1 3 7');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCodeId_Descending_AutoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code,Id) and Ascending(false), a filter on the lookup field chooses the rows, and they come in reverse order of the looked up Code value, then of the rest of the key; the row read holds the value with SetAutoCalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 2, true, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code,Id');
        Observer.Expect('no filter', 'n=10 empty=false first=7:G2 last=4: fwd=7:G2 3:G2 1:G2 9:G10 5:G10 6:9 10:10 2:10 8: 4: back=4 8 2 10 6 5 9 1 3 7');
        Observer.Expect('one value', 'n=3 empty=false first=7:G2 last=1:G2 fwd=7:G2 3:G2 1:G2 back=1 3 7');
        Observer.Expect('blank', 'n=2 empty=false first=8: last=4: fwd=8: 4: back=4 8');
        Observer.Expect('a range', 'n=5 empty=false first=9:G10 last=2:10 fwd=9:G10 5:G10 6:9 10:10 2:10 back=2 10 6 5 9');
        Observer.Expect('two values', 'n=3 empty=false first=9:G10 last=6:9 fwd=9:G10 5:G10 6:9 back=6 5 9');
        Observer.Expect('not a value', 'n=7 empty=false first=9:G10 last=4: fwd=9:G10 5:G10 6:9 10:10 2:10 8: 4: back=4 8 2 10 6 5 9');
        Observer.Expect('a wildcard', 'n=5 empty=false first=7:G2 last=5:G10 fwd=7:G2 3:G2 1:G2 9:G10 5:G10 back=5 9 1 3 7');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCodeSeq_Ascending_NoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code,Seq) and no Ascending call, a filter on the lookup field chooses the rows, and they come in order of the looked up Code value, then of the rest of the key; the row read holds the value without CalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 3, false, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code,Seq');
        Observer.Expect('no filter', 'n=10 empty=false first=8: last=1:G2 fwd=8: 4: 10:10 2:10 6:9 9:G10 5:G10 3:G2 7:G2 1:G2 back=1 7 3 5 9 6 2 10 4 8');
        Observer.Expect('one value', 'n=3 empty=false first=3:G2 last=1:G2 fwd=3:G2 7:G2 1:G2 back=1 7 3');
        Observer.Expect('blank', 'n=2 empty=false first=8: last=4: fwd=8: 4: back=4 8');
        Observer.Expect('a range', 'n=5 empty=false first=10:10 last=5:G10 fwd=10:10 2:10 6:9 9:G10 5:G10 back=5 9 6 2 10');
        Observer.Expect('two values', 'n=3 empty=false first=6:9 last=5:G10 fwd=6:9 9:G10 5:G10 back=5 9 6');
        Observer.Expect('not a value', 'n=7 empty=false first=8: last=5:G10 fwd=8: 4: 10:10 2:10 6:9 9:G10 5:G10 back=5 9 6 2 10 4 8');
        Observer.Expect('a wildcard', 'n=5 empty=false first=9:G10 last=1:G2 fwd=9:G10 5:G10 3:G2 7:G2 1:G2 back=1 7 3 5 9');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCodeSeq_Ascending_AutoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code,Seq) and no Ascending call, a filter on the lookup field chooses the rows, and they come in order of the looked up Code value, then of the rest of the key; the row read holds the value with SetAutoCalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 3, false, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code,Seq');
        Observer.Expect('no filter', 'n=10 empty=false first=8: last=1:G2 fwd=8: 4: 10:10 2:10 6:9 9:G10 5:G10 3:G2 7:G2 1:G2 back=1 7 3 5 9 6 2 10 4 8');
        Observer.Expect('one value', 'n=3 empty=false first=3:G2 last=1:G2 fwd=3:G2 7:G2 1:G2 back=1 7 3');
        Observer.Expect('blank', 'n=2 empty=false first=8: last=4: fwd=8: 4: back=4 8');
        Observer.Expect('a range', 'n=5 empty=false first=10:10 last=5:G10 fwd=10:10 2:10 6:9 9:G10 5:G10 back=5 9 6 2 10');
        Observer.Expect('two values', 'n=3 empty=false first=6:9 last=5:G10 fwd=6:9 9:G10 5:G10 back=5 9 6');
        Observer.Expect('not a value', 'n=7 empty=false first=8: last=5:G10 fwd=8: 4: 10:10 2:10 6:9 9:G10 5:G10 back=5 9 6 2 10 4 8');
        Observer.Expect('a wildcard', 'n=5 empty=false first=9:G10 last=1:G2 fwd=9:G10 5:G10 3:G2 7:G2 1:G2 back=1 7 3 5 9');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCodeSeq_Descending_NoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code,Seq) and Ascending(false), a filter on the lookup field chooses the rows, and they come in reverse order of the looked up Code value, then of the rest of the key; the row read holds the value without CalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 3, true, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code,Seq');
        Observer.Expect('no filter', 'n=10 empty=false first=1:G2 last=8: fwd=1:G2 7:G2 3:G2 5:G10 9:G10 6:9 2:10 10:10 4: 8: back=8 4 10 2 6 9 5 3 7 1');
        Observer.Expect('one value', 'n=3 empty=false first=1:G2 last=3:G2 fwd=1:G2 7:G2 3:G2 back=3 7 1');
        Observer.Expect('blank', 'n=2 empty=false first=4: last=8: fwd=4: 8: back=8 4');
        Observer.Expect('a range', 'n=5 empty=false first=5:G10 last=10:10 fwd=5:G10 9:G10 6:9 2:10 10:10 back=10 2 6 9 5');
        Observer.Expect('two values', 'n=3 empty=false first=5:G10 last=6:9 fwd=5:G10 9:G10 6:9 back=6 9 5');
        Observer.Expect('not a value', 'n=7 empty=false first=5:G10 last=8: fwd=5:G10 9:G10 6:9 2:10 10:10 4: 8: back=8 4 10 2 6 9 5');
        Observer.Expect('a wildcard', 'n=5 empty=false first=1:G2 last=9:G10 fwd=1:G2 7:G2 3:G2 5:G10 9:G10 back=9 5 3 7 1');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_GroupCodeSeq_Descending_AutoCalc_FilteredRowsInValueOrder()
    // CLAIM: with the key (Group Code,Seq) and Ascending(false), a filter on the lookup field chooses the rows, and they come in reverse order of the looked up Code value, then of the rest of the key; the row read holds the value with SetAutoCalcFields.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FilterCells(Observer, 3, true, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Group Code,Seq');
        Observer.Expect('no filter', 'n=10 empty=false first=1:G2 last=8: fwd=1:G2 7:G2 3:G2 5:G10 9:G10 6:9 2:10 10:10 4: 8: back=8 4 10 2 6 9 5 3 7 1');
        Observer.Expect('one value', 'n=3 empty=false first=1:G2 last=3:G2 fwd=1:G2 7:G2 3:G2 back=3 7 1');
        Observer.Expect('blank', 'n=2 empty=false first=4: last=8: fwd=4: 8: back=8 4');
        Observer.Expect('a range', 'n=5 empty=false first=5:G10 last=10:10 fwd=5:G10 9:G10 6:9 2:10 10:10 back=10 2 6 9 5');
        Observer.Expect('two values', 'n=3 empty=false first=5:G10 last=6:9 fwd=5:G10 9:G10 6:9 back=6 9 5');
        Observer.Expect('not a value', 'n=7 empty=false first=5:G10 last=8: fwd=5:G10 9:G10 6:9 2:10 10:10 4: 8: back=8 4 10 2 6 9 5');
        Observer.Expect('a wildcard', 'n=5 empty=false first=1:G2 last=9:G10 fwd=1:G2 7:G2 3:G2 5:G10 9:G10 back=9 5 3 7 1');
        Observer.Expect('no match', 'n=0 empty=true first=none last=none fwd=back=');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_LoopWithWrite_FindSet_ReadsEveryRowOnce()
    // CLAIM: a loop that starts with FindSet() and writes a field outside the key on each row still reads every row of the filter once, in key order; FindFirst after the loop gives the first row again.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        LoopCells(Observer, 1);
        Observer.Expect('one value, asc, no write', 'read=1:G2 3:G2 7:G2 again=1 written=0');
        Observer.Expect('one value, asc, Modify(false)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('one value, asc, Modify(true)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('one value, asc, Validate and Modify(true)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('two values, asc, no write', 'read=6:9 5:G10 9:G10 again=6 written=0');
        Observer.Expect('two values, asc, Modify(false)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('two values, asc, Modify(true)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('two values, asc, Validate and Modify(true)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('one value, desc, no write', 'read=7:G2 3:G2 1:G2 again=7 written=0');
        Observer.Expect('one value, desc, Modify(false)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('one value, desc, Modify(true)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('one value, desc, Validate and Modify(true)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('two values, desc, no write', 'read=9:G10 5:G10 6:9 again=9 written=0');
        Observer.Expect('two values, desc, Modify(false)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Expect('two values, desc, Modify(true)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Expect('two values, desc, Validate and Modify(true)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_LoopWithWrite_FindSetForUpdate_ReadsEveryRowOnce()
    // CLAIM: a loop that starts with FindSet(true) and writes a field outside the key on each row still reads every row of the filter once, in key order; FindFirst after the loop gives the first row again.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        LoopCells(Observer, 2);
        Observer.Expect('one value, asc, no write', 'read=1:G2 3:G2 7:G2 again=1 written=0');
        Observer.Expect('one value, asc, Modify(false)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('one value, asc, Modify(true)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('one value, asc, Validate and Modify(true)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('two values, asc, no write', 'read=6:9 5:G10 9:G10 again=6 written=0');
        Observer.Expect('two values, asc, Modify(false)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('two values, asc, Modify(true)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('two values, asc, Validate and Modify(true)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('one value, desc, no write', 'read=7:G2 3:G2 1:G2 again=7 written=0');
        Observer.Expect('one value, desc, Modify(false)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('one value, desc, Modify(true)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('one value, desc, Validate and Modify(true)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('two values, desc, no write', 'read=9:G10 5:G10 6:9 again=9 written=0');
        Observer.Expect('two values, desc, Modify(false)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Expect('two values, desc, Modify(true)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Expect('two values, desc, Validate and Modify(true)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_LoopWithWrite_FindFirst_ReadsEveryRowOnce()
    // CLAIM: a loop that starts with FindFirst() and writes a field outside the key on each row still reads every row of the filter once, in key order; FindFirst after the loop gives the first row again.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        LoopCells(Observer, 3);
        Observer.Expect('one value, asc, no write', 'read=1:G2 3:G2 7:G2 again=1 written=0');
        Observer.Expect('one value, asc, Modify(false)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('one value, asc, Modify(true)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('one value, asc, Validate and Modify(true)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('two values, asc, no write', 'read=6:9 5:G10 9:G10 again=6 written=0');
        Observer.Expect('two values, asc, Modify(false)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('two values, asc, Modify(true)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('two values, asc, Validate and Modify(true)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('one value, desc, no write', 'read=7:G2 3:G2 1:G2 again=7 written=0');
        Observer.Expect('one value, desc, Modify(false)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('one value, desc, Modify(true)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('one value, desc, Validate and Modify(true)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('two values, desc, no write', 'read=9:G10 5:G10 6:9 again=9 written=0');
        Observer.Expect('two values, desc, Modify(false)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Expect('two values, desc, Modify(true)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Expect('two values, desc, Validate and Modify(true)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_LoopWithWrite_FindDash_ReadsEveryRowOnce()
    // CLAIM: a loop that starts with Find('-') and writes a field outside the key on each row still reads every row of the filter once, in key order; FindFirst after the loop gives the first row again.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        LoopCells(Observer, 4);
        Observer.Expect('one value, asc, no write', 'read=1:G2 3:G2 7:G2 again=1 written=0');
        Observer.Expect('one value, asc, Modify(false)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('one value, asc, Modify(true)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('one value, asc, Validate and Modify(true)', 'read=1:G2 3:G2 7:G2 again=1 written=3');
        Observer.Expect('two values, asc, no write', 'read=6:9 5:G10 9:G10 again=6 written=0');
        Observer.Expect('two values, asc, Modify(false)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('two values, asc, Modify(true)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('two values, asc, Validate and Modify(true)', 'read=6:9 5:G10 9:G10 again=6 written=3');
        Observer.Expect('one value, desc, no write', 'read=7:G2 3:G2 1:G2 again=7 written=0');
        Observer.Expect('one value, desc, Modify(false)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('one value, desc, Modify(true)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('one value, desc, Validate and Modify(true)', 'read=7:G2 3:G2 1:G2 again=7 written=3');
        Observer.Expect('two values, desc, no write', 'read=9:G10 5:G10 6:9 again=9 written=0');
        Observer.Expect('two values, desc, Modify(false)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Expect('two values, desc, Modify(true)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Expect('two values, desc, Validate and Modify(true)', 'read=9:G10 5:G10 6:9 again=9 written=3');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_CopyAndRecordRef_KeepKeyAndFilter()
    // CLAIM: a copy of the record and a RecordRef of it (GetTable) keep the key and the filter: same count, same rows, same order.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        RouteCells(Observer);
        Observer.Expect('Copy, one value', 'n=3 1 3 7 ');
        Observer.Expect('RecordRef, one value', 'n=3 1 3 7 ');
        Observer.Expect('Copy, blank', 'n=2 4 8 ');
        Observer.Expect('RecordRef, blank', 'n=2 4 8 ');
        Observer.Expect('Copy, a range', 'n=5 2 10 6 5 9 ');
        Observer.Expect('RecordRef, a range', 'n=5 2 10 6 5 9 ');
        Observer.Expect('Copy, two values', 'n=3 6 5 9 ');
        Observer.Expect('RecordRef, two values', 'n=3 6 5 9 ');
        Observer.Expect('Copy, not a value', 'n=7 4 8 2 10 6 5 9 ');
        Observer.Expect('RecordRef, not a value', 'n=7 4 8 2 10 6 5 9 ');
        Observer.Expect('Copy, a wildcard', 'n=5 5 9 1 3 7 ');
        Observer.Expect('RecordRef, a wildcard', 'n=5 5 9 1 3 7 ');
        Observer.Expect('Copy, no match', 'n=0 ');
        Observer.Expect('RecordRef, no match', 'n=0 ');
        Observer.Verify();
    end;

    local procedure ReadG2(var L: Record "REC CKF Line")
    begin
        L.SetCurrentKey("Group Code");
        L.SetRange("Group Code", 'G2');
        L.FindSet();
    end;

    local procedure IdsFrom(var L: Record "REC CKF Line") Result: Text
    var
        Steps: Integer;
    begin
        repeat
            Steps += 1;
            Result += RowText(L) + ' ';
        until (L.Next() = 0) or (Steps > 20);
    end;

    local procedure AllRows() Result: Text
    var
        L: Record "REC CKF Line";
    begin
        L.SetAutoCalcFields("Group Code");
        if L.FindSet() then
            repeat
                Result += RowText(L) + '/' + Format(L.Written) + ' ';
            until L.Next() = 0;
    end;

    [TryFunction]
    local procedure TryTestField(var L: Record "REC CKF Line"; CaseNo: Integer)
    begin
        case CaseNo of
            1:
                L.TestField(Written);
            2:
                L.TestField(Seq, 99);
            3:
                L.TestField("Group Code");
            4:
                L.TestField("Group Code", '10');
        end;
    end;

    local procedure TestFieldAnswer(var L: Record "REC CKF Line"; CaseNo: Integer): Text
    begin
        ClearLastError();
        if TryTestField(L, CaseNo) then
            exit('passes');
        exit(GetLastErrorText());
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_RecordMethods_Names_LoopGoesOn()
    // CLAIM: FieldCaption, FieldName, FieldNo, TableCaption and TableName answer in a loop over a key with a Code lookup, for a stored field and for the lookup, and the loop still reads every row.
    var
        L: Record "REC CKF Line";
        Observer: Codeunit "Probe Observer";
        Names: Text;
        Read: Text;
    begin
        Initialize();
        ReadG2(L);
        repeat
            Read += RowText(L) + ' ';
            Names := L.FieldCaption(Seq) + '|' + L.FieldName(Seq) + '|' + Format(L.FieldNo(Seq)) + '|' + L.FieldCaption("Group Code") + '|' + L.FieldName("Group Code") + '|' + Format(L.FieldNo("Group Code")) + '|' + L.TableCaption() + '|' + L.TableName();
        until L.Next() = 0;
        Observer.Observe('read', Read);
        Observer.Observe('names', Names);
        Observer.Expect('read', '1:G2 3:G2 7:G2 ');
        Observer.Expect('names', 'Seq|Seq|5|Group Code|Group Code|10|REC CKF Line|REC CKF Line');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_RecordMethods_TestField_ReadsTheRowInTheVariable()
    // CLAIM: TestField on a record with a Code lookup in its key reads the row in the variable: a stored field and the lookup itself (without CalcFields) pass or raise the usual error, and Next goes on.
    var
        L: Record "REC CKF Line";
        Observer: Codeunit "Probe Observer";
        Read: Text;
    begin
        Initialize();
        ReadG2(L);
        L.TestField(Seq);
        L.TestField(Seq, 5);
        Observer.Observe('stored field without a value', TestFieldAnswer(L, 1));
        Observer.Observe('stored field, other value', TestFieldAnswer(L, 2));
        Observer.Observe('lookup with a value', TestFieldAnswer(L, 3));
        Observer.Observe('lookup, other value', TestFieldAnswer(L, 4));
        Read := IdsFrom(L);
        Observer.Observe('read', Read);
        L.SetRange("Group Code", '');
        L.FindFirst();
        Observer.Observe('lookup without a value', TestFieldAnswer(L, 3));
        Observer.Expect('stored field without a value', 'Written must have a value in REC CKF Line: Id=1. It cannot be zero or empty.');
        Observer.Expect('stored field, other value', 'Seq must be equal to ''99''  in REC CKF Line: Id=1. Current value is ''5''.');
        Observer.Expect('lookup with a value', 'passes');
        Observer.Expect('lookup, other value', 'Group Code must be equal to ''10''  in REC CKF Line: Id=1. Current value is ''G2''.');
        Observer.Expect('read', '1:G2 3:G2 7:G2 ');
        Observer.Expect('lookup without a value', 'Group Code must have a value in REC CKF Line: Id=4. It cannot be zero or empty.');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_RecordMethods_OnValidateReadsNamesAndTestField_ReadsEveryRowOnce()
    // CLAIM: an OnValidate that calls FieldCaption, TableCaption and TestField on Rec runs in a loop over a key with a Code lookup; after Modify(true) every row is read once and written.
    var
        L: Record "REC CKF Line";
        Observer: Codeunit "Probe Observer";
        Read: Text;
    begin
        Initialize();
        ReadG2(L);
        repeat
            Read += RowText(L) + ' ';
            L.Validate(Qty, 4);
            L.Modify(true);
        until L.Next() = 0;
        L.FindFirst();
        Observer.Observe('read', Read);
        Observer.Observe('note', L.Note);
        Observer.Observe('again', RowText(L));
        Observer.Observe('table', AllRows());
        Observer.Expect('read', '1:G2 3:G2 7:G2 ');
        Observer.Expect('note', 'Qty/Group Code/REC CKF Line');
        Observer.Expect('again', '1:G2');
        Observer.Expect('table', '1:G2/4 2:10/0 3:G2/4 4:/0 5:G10/0 6:9/0 7:G2/4 8:/0 9:G10/0 10:10/0 ');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_RecordMethods_ViewAndPosition_AnswerFilterAndPrimaryKey()
    // CLAIM: GetRangeMin, GetRangeMax and FilterGroup answer the filter on the lookup, and GetPosition and RecordId name only the primary key field.
    var
        L: Record "REC CKF Line";
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        ReadG2(L);
        Observer.Observe('range', L.GetRangeMin("Group Code") + '..' + L.GetRangeMax("Group Code") + ' group ' + Format(L.FilterGroup()));
        Observer.Observe('position', L.GetPosition() + '|' + L.GetPosition(false) + '|' + Format(L.RecordId()));
        Observer.Observe('read', IdsFrom(L));
        Observer.Expect('range', 'G2..G2 group 0');
        Observer.Expect('position', 'Id=CONST(1)|Field1=0(1)|REC CKF Line: 1');
        Observer.Expect('read', '1:G2 3:G2 7:G2 ');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_RecordMethods_RowReads()
    // CLAIM: under a key with a Code lookup Get, GetBySystemId and Find('=') read the row and Next goes on from it in the order of the key; Get reads a row outside the filter too, and Find with '=>', '>' and '<' answers inside the filter.
    var
        L: Record "REC CKF Line";
        Other: Record "REC CKF Line";
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        ReadG2(L);
        Observer.Observe('Get inside the filter', Format(L.Get(3), 0, 9) + ' ' + IdsFrom(L));
        Observer.Observe('Get outside the filter', Format(L.Get(5), 0, 9) + ' ' + IdsFrom(L));
        Other.Get(3);
        Observer.Observe('GetBySystemId', Format(L.GetBySystemId(Other.SystemId), 0, 9) + ' ' + IdsFrom(L));
        L.Get(3);
        Observer.Observe('Find =', Format(L.Find(), 0, 9) + ' ' + IdsFrom(L));
        L.Get(5);
        Observer.Observe('Find => from a row before the filter', Format(L.Find('=>'), 0, 9) + ' ' + RowText(L));
        L.Get(3);
        Observer.Observe('Find >', Format(L.Find('>'), 0, 9) + ' ' + RowText(L));
        Observer.Observe('Find <', Format(L.Find('<'), 0, 9) + ' ' + RowText(L));
        L.SetPosition('Id=CONST(3)');
        Observer.Observe('SetPosition and Find =', Format(L.Find('='), 0, 9) + ' ' + IdsFrom(L));
        Observer.Expect('Get inside the filter', 'true 3:G2 7:G2 ');
        Observer.Expect('Get outside the filter', 'true 5:G10 1:G2 3:G2 7:G2 ');
        Observer.Expect('GetBySystemId', 'true 3:G2 7:G2 ');
        Observer.Expect('Find =', 'true 3:G2 7:G2 ');
        Observer.Expect('Find => from a row before the filter', 'true 1:G2');
        Observer.Expect('Find >', 'true 7:G2');
        Observer.Expect('Find <', 'true 3:G2');
        Observer.Expect('SetPosition and Find =', 'true 3:G2 7:G2 ');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_CodeLookup_RecordMethods_Writes()
    // CLAIM: under a key with a Code lookup and a filter on it CalcSums, MarkedOnly, ModifyAll and DeleteAll use the rows inside the filter, TransferFields blanks the lookup, a renamed row takes its new place in the key, and Next goes on after Delete.
    var
        L: Record "REC CKF Line";
        Source: Record "REC CKF Line";
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        ReadG2(L);
        L.CalcSums(Seq);
        Observer.Observe('CalcSums', Format(L.Seq));
        L.FindLast();
        L.Mark(true);
        L.MarkedOnly(true);
        Observer.Observe('MarkedOnly', Format(L.Count()) + ' ' + Format(L.FindFirst(), 0, 9) + ' ' + RowText(L));
        L.MarkedOnly(false);
        L.FindFirst();
        Source.Get(5);
        L.TransferFields(Source, false);
        Observer.Observe('TransferFields', RowText(L) + ' ' + Format(L.Seq));
        L.FindFirst();
        L.Rename(11);
        Observer.Observe('Rename', IdsFrom(L));
        L.ModifyAll(Written, 2);
        Observer.Observe('ModifyAll', AllRows());
        L.FindSet();
        L.Delete();
        Observer.Observe('Delete in the loop', IdsFrom(L) + '| ' + AllRows());
        L.DeleteAll();
        Observer.Observe('DeleteAll', Format(L.Count()) + ' | ' + AllRows());
        Observer.Expect('CalcSums', '9');
        Observer.Expect('MarkedOnly', '1 true 7:G2');
        Observer.Expect('TransferFields', '1: 4');
        Observer.Expect('Rename', '11:G2 ');
        Observer.Expect('ModifyAll', '2:10/0 3:G2/2 4:/0 5:G10/0 6:9/0 7:G2/2 8:/0 9:G10/0 10:10/0 11:G2/2 ');
        Observer.Expect('Delete in the loop', '3:G2 7:G2 11:G2 | 2:10/0 4:/0 5:G10/0 6:9/0 7:G2/2 8:/0 9:G10/0 10:10/0 11:G2/2 ');
        Observer.Expect('DeleteAll', '0 | 2:10/0 4:/0 5:G10/0 6:9/0 8:/0 9:G10/0 10:10/0 ');
        Observer.Verify();
    end;
}
