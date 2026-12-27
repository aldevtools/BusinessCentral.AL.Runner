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
    }
    keys { key(PK; Id) { } }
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

    [Test]
    procedure CodeLookup_ModifyOfLinkField_NotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.FindFirst();
        L."Setup Code" := 'S2';
        L.Modify();
    end;

    [Test]
    procedure CodeLookup_DeleteOnTheKey_StaysNotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.FindFirst();
        L.Delete();
    end;

    // 'A_1' is before 'AB' as a Code key and after it as plain text: no cell says which order a lookup takes.
    [Test]
    procedure CodeLookup_PunctuationOrdersDiffer_NotRun()
    var
        L: Record "LKN Line";
        S: Record "LKN Setup";
    begin
        Initialize();
        S.Get('S1');
        S.Name := 'A_1';
        S.Modify();
        L.SetCurrentKey(Name);
        Ids(L);
    end;
}
