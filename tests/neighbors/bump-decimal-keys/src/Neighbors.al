// Neighbors of the Decimal primary and unique key cut (assumption decimal-column-cuts-twenty-places). Every expected value is a value the
// DecimalKeyCut cells produced on BC 27.5, 28.5 and 29.0 (corpus pull request 2401, merged, tests/al-language/record/DecimalKeyCutPk.al
// and DecimalKeyCutUq.al; the test name is in the comment of each test). Rows: lo, hit and hi lie one unit of the 20th decimal apart;
// L20, L21 and L28 are lookup values of 20, 21 and 28 decimals that cut to hit.
table 97980 "NB DKY Pk"
{
    fields { field(1; Dc; Decimal) { } field(2; Info; Text[30]) { } }
    keys { key(PK; Dc) { Clustered = true; } }
}
table 97981 "NB DKY Uq"
{
    fields { field(1; Id; Integer) { } field(2; Dc; Decimal) { } field(3; Info; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } key(UniqueDc; Dc) { Unique = true; } }
}

table 97984 "NB DKY Plain"
{
    fields { field(1; Id; Integer) { } field(2; Amt; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } key(ByAmt; Amt) { } }
}

codeunit 97982 "NB DKY Tests"
{
    Subtype = Test;

    local procedure Hit(): Decimal begin exit(0.00000000001234567891); end;
    local procedure L21(): Decimal begin exit(0.000000000012345678919); end;
    local procedure L28(): Decimal begin exit(0.0000000000123456789199999999); end;

    local procedure SeedPk()
    var R: Record "NB DKY Pk";
    begin
        R.DeleteAll();
        R.Dc := Hit() - 0.00000000000000000001; R.Info := 'lo'; R.Insert();
        R.Dc := Hit(); R.Info := 'hit'; R.Insert();
        R.Dc := Hit() + 0.00000000000000000001; R.Info := 'hi'; R.Insert();
    end;

    local procedure SeedUq()
    var R: Record "NB DKY Uq";
    begin
        R.DeleteAll();
        R.Id := 1; R.Dc := Hit() - 0.00000000000000000001; R.Info := 'lo'; if not R.Insert() then Error('seed');
        R.Id := 2; R.Dc := Hit(); R.Info := 'hit'; if not R.Insert() then Error('seed');
        R.Id := 3; R.Dc := Hit() + 0.00000000000000000001; R.Info := 'hi'; if not R.Insert() then Error('seed');
    end;

    local procedure Is(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then Error('expected %1 but was %2', Expected, Actual);
    end;

    // Pk_S20_L28: find_eq Yes|hit
    [Test]
    procedure Pk_FindEqual_L28()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.Dc := L28();
        Is('Yes|hit', Format(R.Find('=')) + '|' + R.Info);
    end;

    // Pk_S20_L21: find_ge Yes|hi, find_le Yes|lo
    [Test]
    procedure Pk_FindGreaterEqualLessEqual_L21()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.Dc := L21();
        Is('Yes|hi', Format(R.Find('>=')) + '|' + R.Info);
        Clear(R);
        R.Dc := L21();
        Is('Yes|lo', Format(R.Find('<=')) + '|' + R.Info);
    end;

    // Pk_S20_L28: modify_blind ok (row hit is modified), delete_blind ok
    [Test]
    procedure Pk_ModifyBlind_L28()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.Dc := L28();
        R.Info := 'blind';
        R.Modify();
        R.Get(Hit());
        Is('blind', R.Info);
    end;

    [Test]
    procedure Pk_DeleteBlind_L28()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.Dc := L28();
        R.Delete();
        R.Reset();
        Is('2', Format(R.Count()));
        Is('No', Format(R.Get(Hit())));
    end;

    // Pk_S20_L28: range 1|No|untouched (Count 1, FindFirst finds nothing), range_isempty No, deleteall_range ok
    [Test]
    procedure Pk_SetRange_L28_CountAndFindFirst()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.SetRange(Dc, L28());
        Is('1', Format(R.Count()));
        Is('No', Format(R.FindFirst()));
        Is('No', Format(R.IsEmpty()));
    end;

    [Test]
    procedure Pk_DeleteAllRange_L28()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.SetRange(Dc, L28());
        R.DeleteAll();
        R.Reset();
        Is('2', Format(R.Count()));
    end;

    // Pk_S20_L28: filter_lt 1|Yes|lo, filter_ge 2|Yes|hit
    [Test]
    procedure Pk_FilterLessThanAndGreaterEqual_L28()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.SetFilter(Dc, '<%1', L28());
        Is('1', Format(R.Count()));
        R.FindFirst();
        Is('lo', R.Info);
        R.SetFilter(Dc, '>=%1', L28());
        Is('2', Format(R.Count()));
        R.FindFirst();
        Is('hit', R.Info);
    end;

    // Pk_S20_L21: rename_hit ok (the cut makes the new key the key the row has)
    [Test]
    procedure Pk_RenameToSameCutKey_L21()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.Get(Hit());
        R.Rename(L21());
        Is('3', Format(R.Count()));
    end;

    // RefPk_S28_L28 and RefPk_S28_L21 (DecimalKeyCutRefTmp.al): a RecordRef finds the row as a Record does: find_eq Yes|hit
    [Test]
    procedure Pk_RecordRef_FindEqual_L28()
    var Ref: RecordRef;
    begin
        SeedPk();
        Ref.Open(Database::"NB DKY Pk");
        Ref.Field(1).Value := L28();
        Is('Yes|hit', Format(Ref.Find('=')) + '|' + Format(Ref.Field(2).Value));
    end;

    // RefPk_S28_L28: range 1|No|untouched through FieldRef.SetRange and the RecordRef reads (Count 1, FindFirst finds nothing)
    [Test]
    procedure Pk_RecordRef_SetRange_L28_CountAndFindFirst()
    var Ref: RecordRef; F: FieldRef;
    begin
        SeedPk();
        Ref.Open(Database::"NB DKY Pk");
        F := Ref.Field(1);
        F.SetRange(L28());
        Is('1|No', Format(Ref.Count()) + '|' + Format(Ref.FindFirst()));
    end;

    // RefUq_S28_L28: find_eq No|untouched (the unique key compares uncut)
    [Test]
    procedure Uq_RecordRef_FindEqual_L28_NotFound()
    var Ref: RecordRef;
    begin
        SeedUq();
        Ref.Open(Database::"NB DKY Uq");
        Ref.CurrentKeyIndex(2);
        Ref.Field(1).Value := 2;
        Ref.Field(2).Value := L28();
        Is('No', Format(Ref.Find('=')));
    end;

    // TmpUq_S28_L21 (DecimalKeyCutRefTmp.al): a temporary table keeps 28 decimals, Find('=') of a value of 21 decimals finds nothing; L28 finds the row
    [Test]
    procedure Uq_Temporary_FindEqual_L21_NotFound_L28_Found()
    var R: Record "NB DKY Uq" temporary;
    begin
        R.Id := 2; R.Dc := L28(); R.Info := 'hit'; R.Insert();
        Clear(R);
        R.SetCurrentKey(Dc);
        R.Id := 2; R.Dc := L21();
        Is('No', Format(R.Find('=')));
        Clear(R);
        R.SetCurrentKey(Dc);
        R.Id := 2; R.Dc := L28();
        Is('Yes', Format(R.Find('=')));
    end;

    // TmpPk_S28_L21: a temporary table with the Decimal primary key: Get of 21 decimals finds nothing, of 28 finds the row
    [Test]
    procedure Pk_Temporary_Get_L21_NotFound_L28_Found()
    var R: Record "NB DKY Pk" temporary;
    begin
        R.Dc := L28(); R.Info := 'hit'; R.Insert();
        Is('No', Format(R.Get(L21())));
        Is('Yes', Format(R.Get(L28())));
    end;

    // Uq_S20_L28: find_eq No (the unique key compares uncut), L20: Yes
    [Test]
    procedure Uq_FindEqual_L28_NotFound_L20_Found()
    var R: Record "NB DKY Uq";
    begin
        SeedUq();
        R.SetCurrentKey(Dc);
        R.Id := 2; R.Dc := L28();
        Is('No', Format(R.Find('=')));
        Clear(R);
        R.SetCurrentKey(Dc);
        R.Id := 2; R.Dc := Hit();
        Is('Yes', Format(R.Find('=')));
    end;

    // Uq_S20_L28: range 1|Yes|hit, range_findlast Yes|hit, range_findset Yes|hit
    [Test]
    procedure Uq_SetRange_L28_FindsRow()
    var R: Record "NB DKY Uq";
    begin
        SeedUq();
        R.SetRange(Dc, L28());
        Is('1', Format(R.Count()));
        R.FindFirst(); Is('hit', R.Info);
        R.FindLast(); Is('hit', R.Info);
        R.FindSet(); Is('hit', R.Info);
    end;

    // Uq_S20_L28: filter_gt 1|Yes|hi, filter_ne 2|Yes|lo
    [Test]
    procedure Uq_FilterGreaterThanAndNotEqual_L28()
    var R: Record "NB DKY Uq";
    begin
        SeedUq();
        R.SetFilter(Dc, '>%1', L28());
        Is('1', Format(R.Count()));
        R.FindFirst(); Is('hi', R.Info);
        R.SetFilter(Dc, '<>%1', L28());
        Is('2', Format(R.Count()));
        R.FindFirst(); Is('lo', R.Info);
    end;

    // Uq_S20_L28: modify_dc_hit ok, deleteall_range ok
    [Test]
    procedure Uq_DeleteAllRange_L28()
    var R: Record "NB DKY Uq";
    begin
        SeedUq();
        R.SetRange(Dc, L28());
        R.DeleteAll();
        R.Reset();
        Is('2', Format(R.Count()));
    end;
}

// Other writers, filter forms and readers of the same columns: a database table stores and compares the value cut to 20 decimals (corpus PR 2547,
// merged: codeunits "Dec Key PK Tests", "Dec Key Unique Tests" and "Dec Key Plain Key Tests"), a temporary table keeps every decimal.
codeunit 97983 "NB DKY Main Tests"
{
    Subtype = Test;

    local procedure Hit(): Decimal begin exit(0.00000000001234567891); end;
    local procedure L21(): Decimal begin exit(0.000000000012345678919); end;
    local procedure L28(): Decimal begin exit(0.0000000000123456789199999999); end;

    local procedure SeedPk()
    var R: Record "NB DKY Pk";
    begin
        R.DeleteAll();
        R.Dc := Hit(); R.Info := 'hit'; R.Insert();
    end;

    local procedure SeedUq()
    var R: Record "NB DKY Uq";
    begin
        R.DeleteAll();
        R.Id := 2; R.Dc := Hit(); R.Info := 'hit'; if not R.Insert() then Error('seed');
    end;

    local procedure Is(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then Error('expected %1 but was %2', Expected, Actual);
    end;

    // A trigger-run Insert(true) of a key value of 28 decimals
    [Test]
    procedure Pk_InsertWithTrigger_L28()
    var R: Record "NB DKY Pk";
    begin
        R.DeleteAll();
        R.Dc := L28(); R.Info := 'new'; R.Insert(true);
        Is('Yes', Format(R.Get(Hit())));
    end;

    // A RecordRef write of a key value of 28 decimals, read back by Get
    [Test]
    procedure Pk_RecordRef_Insert_L28()
    var Ref: RecordRef; R: Record "NB DKY Pk";
    begin
        R.DeleteAll();
        Ref.Open(Database::"NB DKY Pk");
        Ref.Init();
        Ref.Field(1).Value := L28();
        Ref.Insert();
        Is('Yes', Format(R.Get(Hit())));
    end;

    // One long value on the whole primary key, read by FindSet and FindLast: no row (corpus PR 2547 "Dec Key PK Tests"/Read_SetRange_28Decimals)
    [Test]
    procedure Pk_SetRange_L28_FindSetAndFindLast()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.SetRange(Dc, L28());
        Is('No', Format(R.FindSet()));
        Is('No', Format(R.FindLast()));
    end;

    // An operator filter read by IsEmpty
    [Test]
    procedure Pk_FilterGreaterThan_IsEmpty()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.SetFilter(Dc, '>%1', L28());
        Is('Yes', Format(R.IsEmpty()));
    end;

    // The primary key shape read by FindSet after a filter operator
    [Test]
    procedure Pk_FilterGreaterThan_FindSet()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.SetFilter(Dc, '>%1', L28());
        Is('No', Format(R.FindSet()));
    end;

    // A less-than filter on the unique key read by FindLast
    [Test]
    procedure Uq_FilterLessThan_FindLast()
    var R: Record "NB DKY Uq";
    begin
        SeedUq();
        R.SetFilter(Dc, '<%1', L28());
        Is('No', Format(R.FindLast()));
    end;

    // SetRange with two different values on the primary key: both ends are compared cut (corpus PR 2547 "Dec Key PK Tests"/Read_RangeUpTo_28Decimals
    // and Read_RangeFrom_28Decimals)
    [Test]
    procedure Pk_SetRangeTwoValues_Count()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.SetRange(Dc, L21(), L28());
        Is('1', Format(R.Count()));
    end;

    // SetRange with the same value twice is the filter SetRange with one value sets (From and To default to the same value)
    [Test]
    procedure Pk_SetRangeTwoEqualValues_Count()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.SetRange(Dc, L28(), L28());
        Is('1', Format(R.Count()));
    end;

    // A filter in a filter group other than 0 (corpus PR 2547 "Dec Key PK Tests"/Read_FilterGroup2_28Decimals)
    [Test]
    procedure Pk_FilterGroupTwo_Count()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.FilterGroup(2);
        R.SetRange(Dc, L28());
        R.FilterGroup(0);
        Is('1', Format(R.Count()));
    end;

    // Modify with the trigger of a key value of 28 decimals
    [Test]
    procedure Pk_ModifyWithTrigger_L28()
    var R: Record "NB DKY Pk";
    begin
        SeedPk();
        R.Dc := L28();
        R.Info := 'trig';
        R.Modify(true);
    end;

    // A temporary table keeps 28 decimals: Get of 21 decimals finds nothing
    [Test]
    procedure Pk_Temporary_Get_L21_NotFound()
    var R: Record "NB DKY Pk" temporary;
    begin
        R.Dc := L28(); R.Info := 'hit'; R.Insert();
        Is('No', Format(R.Get(L21())));
    end;

    // A temporary table: Find('=') of a value that differs from a second row after the 20th decimal
    [Test]
    procedure Pk_Temporary_FindEqual_SecondRowDiffersAfterDecimal20()
    var R: Record "NB DKY Pk" temporary;
    begin
        R.Dc := L28(); R.Info := 'a'; R.Insert();
        R.Dc := Hit(); R.Info := 'b'; R.Insert();
        Clear(R);
        R.Dc := L28();
        Is('Yes|a', Format(R.Find('=')) + '|' + R.Info);
    end;

    // The plain shape (a secondary key with no property) read by FindSet
    [Test]
    procedure Plain_SetRange_L28_FindSet()
    var R: Record "NB DKY Plain";
    begin
        R.DeleteAll();
        R.Id := 1; R.Amt := 0.0000000000123456789199999999; R.Insert();
        R.SetRange(Amt, 0.0000000000123456789199999999);
        R.FindSet();
    end;

    // The plain shape through a FieldRef and the RecordRef Next
    [Test]
    procedure Plain_FieldRef_SetRange_L28_Next()
    var Ref: RecordRef; F: FieldRef;
    begin
        Ref.Open(Database::"NB DKY Plain");
        Ref.DeleteAll();
        Ref.Init();
        Ref.Field(1).Value := 1;
        Ref.Field(2).Value := 0.0000000000123456789199999999;
        Ref.Insert();
        F := Ref.Field(2);
        F.SetRange(0.0000000000123456789199999999);
        if Ref.FindFirst() then Ref.Next();
    end;
}

// A RecordRef insert into the plain shape (a secondary key with no property) of a value with more than 20 decimals.
codeunit 97985 "NB DKY Plain Tests"
{
    Subtype = Test;

    [Test]
    procedure Plain_RecordRef_Insert_L28()
    var Ref: RecordRef;
    begin
        Ref.Open(Database::"NB DKY Plain");
        Ref.Init();
        Ref.Field(1).Value := 1;
        Ref.Field(2).Value := 0.0000000000123456789199999999;
        Ref.Insert();
    end;
}
