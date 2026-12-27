table 75990 "LKN Setup"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Kind; Option) { OptionMembers = A,B; }
        field(3; Ref; Guid) { }
        field(4; At; Time) { }
        field(5; Name; Code[20]) { }
        field(6; Amount; Integer) { }
        field(7; Stamp; DateTime) { }
        field(8; Label; Text[20]) { }
    }
    keys { key(PK; "Code") { } }
}

table 75991 "LKN Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Setup Code"; Code[10]) { }
        field(3; Note; Integer) { }
        field(10; Kind; Option) { OptionMembers = A,B; FieldClass = FlowField; CalcFormula = lookup("LKN Setup".Kind where("Code" = field("Setup Code"))); }
        field(11; Ref; Guid) { FieldClass = FlowField; CalcFormula = lookup("LKN Setup".Ref where("Code" = field("Setup Code"))); }
        field(12; At; Time) { FieldClass = FlowField; CalcFormula = lookup("LKN Setup".At where("Code" = field("Setup Code"))); }
        field(13; Name; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("LKN Setup".Name where("Code" = field("Setup Code"))); }
        field(14; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("LKN Setup".Amount where("Code" = field("Setup Code"))); }
        field(15; Stamp; DateTime) { FieldClass = FlowField; CalcFormula = lookup("LKN Setup".Stamp where("Code" = field("Setup Code"))); }
        field(16; Label; Text[20]) { FieldClass = FlowField; CalcFormula = lookup("LKN Setup".Label where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        case Note of
            10:
                Delete();
            11:
                Reset();
            12:
                DeleteAll();
        end;
    end;
}

codeunit 75992 "LKN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        L: Record "LKN Line";
        S: Record "LKN Setup";
        I: Integer;
    begin
        S.DeleteAll();
        L.DeleteAll();
        AddSetup('S1', 'A2');
        AddSetup('S2', 'AB');
        for I := 1 to 3 do begin
            L.Id := I;
            L."Setup Code" := 'S' + Format(I);
            L.Insert();
        end;
        Commit();
    end;

    local procedure AddSetup(SetupCode: Code[10]; Name: Code[20])
    var
        S: Record "LKN Setup";
    begin
        S."Code" := SetupCode;
        S.Name := Name;
        S.Amount := 5;
        S.Insert();
    end;

    local procedure Ids(var L: Record "LKN Line") Result: Text
    begin
        if L.FindSet() then
            repeat
                Result += Format(L.Id);
            until L.Next() = 0;
    end;

    // The rows that run come first: a test after a refused one is flagged for that alone.
    // Letters and digits sort alike both ways.
    [Test]
    procedure CodeLookup_LettersAndDigits_Runs()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        if Ids(L) <> '312' then
            Error('order %1', Ids(L));
    end;

    [Test]
    procedure CodeLookup_RecordRef_ReadsTheSameRows()
    var
        L: Record "LKN Line";
        Ref: RecordRef;
        Result: Text;
    begin
        Initialize();
        L.SetCurrentKey(Name);
        Ref.GetTable(L);
        if Ref.FindSet() then
            repeat
                Result += Format(Ref.Field(1).Value());
            until Ref.Next() = 0;
        if Result <> Ids(L) then
            Error('ref %1 record %2', Result, Ids(L));
    end;

    [Test]
    procedure CodeLookup_ModifyOfLinkField_KeepsTheValueRead()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.FindFirst();
        L."Setup Code" := 'S2';
        L.Modify();
    end;

    // 'A_1' is before 'AB' as a Code key and after it as plain text.
    [Test]
    procedure CodeLookup_Punctuation_CodeKeyOrder()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        Rename('S1', 'A_1');
        L.SetCurrentKey(Name);
        if Ids(L) <> '312' then
            Error('order %1', Ids(L));
    end;

    // The same in a Text lookup first in the key, a key main serves.
    [Test]
    procedure TextLookupFirst_Punctuation_CodeKeyOrder()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        Relabel('S1', 'A_1');
        Relabel('S2', 'AB');
        L.SetCurrentKey(Label);
        if Ids(L) <> '312' then
            Error('order %1', Ids(L));
    end;

    // A stored Code field before the lookup orders like a stored key.
    [Test]
    procedure StoredCodeBeforeLookup_Punctuation()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.Get(1);
        L."Setup Code" := 'A_1';
        L.Modify();
        L.Get(2);
        L."Setup Code" := 'AB';
        L.Modify();
        L.SetCurrentKey("Setup Code", Name);
        if Ids(L) <> '123' then
            Error('order %1', Ids(L));
    end;

    [Test]
    procedure CodeLookup_SetAscendingFalse()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.SetAscending(Name, false);
        if Ids(L) <> '213' then
            Error('order %1', Ids(L));
    end;

    [Test]
    procedure CodeLookup_RecordRefCopy_KeepsTheKey()
    var
        L: Record "LKN Line";
        Ref: RecordRef;
        Ref2: RecordRef;
        Result: Text;
    begin
        Initialize();
        L.SetCurrentKey(Name);
        Ref.GetTable(L);
        Ref2.Open(Database::"LKN Line");
        Ref2.Copy(Ref);
        if Ref2.FindSet() then
            repeat
                Result += Format(Ref2.Field(1).Value());
            until Ref2.Next() = 0;
        if Result <> '312' then
            Error('order %1', Result);
    end;

    [Test]
    procedure CodeLookup_DeleteInOnModify_Errors()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.FindFirst();
        L.Note := 10;
        asserterror L.Modify(true);
    end;

    [Test]
    procedure CodeLookup_ResetInOnModify_Runs()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.FindFirst();
        L.Note := 11;
        L.Modify(true);
        if L.CurrentKey() <> 'Id' then
            Error('key %1', L.CurrentKey());
    end;

    [Test]
    procedure DateTimeLookup_ValidateOfTheLookup_Errors()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Stamp);
        L.FindFirst();
        asserterror L.Validate(Stamp, CurrentDateTime());
    end;

    [Test]
    procedure CodeLookup_OneValueFilter_Runs()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.SetRange(Name, 'A2');
        if Ids(L) <> '1' then
            Error('rows %1', Ids(L));
    end;

    [Test]
    procedure CodeLookup_RangeFilter_PrimaryKey_Runs()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetFilter(Name, 'A1..A9');
        if Ids(L) <> '1' then
            Error('rows %1', Ids(L));
    end;

    [Test]
    procedure TextLookup_RangeFilter_Runs()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        Relabel('S1', 'B1');
        L.SetCurrentKey(Label);
        L.SetFilter(Label, 'B0..B9');
        if Ids(L) <> '1' then
            Error('rows %1', Ids(L));
    end;

    // From here on every test is one the head refuses.
    [Test]
    procedure CodeLookup_RangeFilter_NotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        Rename('S1', 'Ä1');
        L.SetCurrentKey(Name);
        L.SetFilter(Name, 'A1..A9');
        Ids(L);
    end;

    // The range is on a Code lookup outside the key.
    [Test]
    procedure RangeOnACodeLookupBesideTheKey_NotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        Rename('S1', 'Ä1');
        L.SetCurrentKey(Stamp);
        L.SetFilter(Name, '>A1');
        Ids(L);
    end;

    [Test]
    procedure CodeLookup_DeleteAllInOnModify_ModifyThenDoesNotExist()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.FindFirst();
        L.Note := 12;
        L.Modify(true);
    end;

    [Test]
    procedure CodeLookup_DeleteWithTriggerOnTheKey_StaysNotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.FindFirst();
        L.Delete(true);
    end;

    [Test]
    procedure OptionLookup_StaysNotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Kind);
        Ids(L);
    end;

    [Test]
    procedure GuidLookup_StaysNotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Ref);
        Ids(L);
    end;

    [Test]
    procedure TimeLookup_StaysNotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(At);
        Ids(L);
    end;

    [Test]
    procedure SumAfterStoredField_StaysNotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Note, Total);
        Ids(L);
    end;

    [Test]
    procedure SumFirst_Modify_StaysNotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Total);
        L.FindFirst();
        L.Note := 1;
        L.Modify();
    end;

    [Test]
    procedure SumFirst_Copy_StaysNotRun()
    var
        L: Record "LKN Line";
        C: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Total);
        C.Copy(L);
    end;

    [Test]
    procedure TemporaryCodeLookup_StaysNotRun()
    var
        L: Record "LKN Line" temporary;
    begin
        L.Id := 1;
        L.Insert();
        L.SetCurrentKey(Note, Name);
        Ids(L);
    end;

    local procedure Rename(SetupCode: Code[10]; Name: Code[20])
    var
        S: Record "LKN Setup";
    begin
        S.Get(SetupCode);
        S.Name := Name;
        S.Modify();
    end;

    local procedure Relabel(SetupCode: Code[10]; Label: Text[20])
    var
        S: Record "LKN Setup";
    begin
        S.Get(SetupCode);
        S.Label := Label;
        S.Modify();
    end;
}
