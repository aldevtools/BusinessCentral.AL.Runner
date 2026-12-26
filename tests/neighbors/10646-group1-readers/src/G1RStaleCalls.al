// A copy that still holds the old filter of group 1 (rows 2 and 4 of 1 to 5) after the filter was taken back: it has no group 1
// filter in any call, so a loop visits every row (corpus PR 2583, RECFG1StaleLoop.Codeunit.al; review round 4 of runner PR 11262).
// The copy is made with SetTable, GetTable or a by-value parameter: ":=" copies no filter, and Copy and CopyFilters under the live
// set leave the runner's copy without it.
codeunit 97968 "G1R Stale Calls"
{
    Subtype = Test;

    local procedure Seed(var Setter: Record "G1R Row")
    var
        I: Integer;
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Flag);
        Setter.FilterGroup(0);
        Setter.DeleteAll();
        for I := 1 to 5 do begin
            Setter.Init();
            Setter.Id := I;
            Setter.Tag := 6 - I;
            Setter.Flag := I mod 2 = 0;
            Setter.Insert();
        end;
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, true);
    end;

    local procedure Stale(var Copy: Record "G1R Row")
    var
        Setter: Record "G1R Row";
    begin
        Seed(Setter);
        CopyWithFilters(Copy, Setter);
        Setter.SetRange(Flag);
        Copy.FilterGroup(0);
    end;

    local procedure CopyWithFilters(var Copy: Record "G1R Row"; var From: Record "G1R Row")
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(From);
        Ref.SetTable(Copy);
    end;

    local procedure StaleAfterSecondVariable(var Copy: Record "G1R Row")
    var
        Setter, Second : Record "G1R Row";
    begin
        Seed(Setter);
        Second.FilterGroup(1);
        Second.SetRange(Tag, 1, 4);
        Second.SetRange(Tag);
        CopyWithFilters(Copy, Setter);
        Second.SetRange(Flag);
        Copy.FilterGroup(0);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Stale_FindSetForUpdate_ModifyInLoop()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        if Copy.FindSet(true) then
            repeat
                Seen += Format(Copy.Id) + ' ';
                Copy.Name := 'M';
                Copy.Modify();
            until Copy.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_FindMinus_ModifyInLoop()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        if Copy.Find('-') then
            repeat
                Seen += Format(Copy.Id) + ' ';
                Copy.Name := 'M';
                Copy.Modify();
            until Copy.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_FindMinus_GetFiltersInLoop()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        if Copy.Find('-') then
            repeat
                Seen += Format(Copy.Id) + ' ';
                if Copy.GetFilters() <> '' then
                    Error('filters %1', Copy.GetFilters());
            until Copy.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_FindSetForUpdate_GetFiltersBefore()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        if Copy.GetFilters() <> '' then
            Error('filters %1', Copy.GetFilters());
        if Copy.FindSet(true) then
            repeat
                Seen += Format(Copy.Id) + ' ';
            until Copy.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_FindSetForUpdate_SetRangeInLoop()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        if Copy.FindSet(true) then
            repeat
                Seen += Format(Copy.Id) + ' ';
                Copy.SetRange(Tag, 0, 99);
            until Copy.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_FindPlus_ModifyInLoop()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        if Copy.Find('+') then
            repeat
                Seen += Format(Copy.Id) + ' ';
                Copy.Name := 'M';
                Copy.Modify();
            until Copy.Next(-1) = 0;
        Check(Seen, '5 4 3 2 1 ');
    end;

    [Test]
    procedure Stale_NextTwo()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        if Copy.FindSet() then
            repeat
                Seen += Format(Copy.Id) + ' ';
            until Copy.Next(2) = 0;
        Check(Seen, '1 3 5 ');
    end;

    [Test]
    procedure Stale_SetCurrentKey_ModifyInLoop()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        Copy.SetCurrentKey(Tag);
        if Copy.FindSet() then
            repeat
                Seen += Format(Copy.Id) + ' ';
                Copy.Name := 'M';
                Copy.Modify();
            until Copy.Next() = 0;
        Check(Seen, '5 4 3 2 1 ');
    end;

    [Test]
    procedure Stale_Descending_ModifyInLoop()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        Copy.Ascending(false);
        if Copy.FindSet() then
            repeat
                Seen += Format(Copy.Id) + ' ';
                Copy.Name := 'M';
                Copy.Modify();
            until Copy.Next() = 0;
        Check(Seen, '5 4 3 2 1 ');
    end;

    [Test]
    procedure Stale_MarkedOnly_ModifyInLoop()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        Copy.Get(1);
        Copy.Mark(true);
        Copy.Get(2);
        Copy.Mark(true);
        Copy.MarkedOnly(true);
        if Copy.FindSet() then
            repeat
                Seen += Format(Copy.Id) + ' ';
                Copy.Name := 'M';
                Copy.Modify();
            until Copy.Next() = 0;
        Check(Seen, '1 2 ');
    end;

    [Test]
    procedure Stale_SecondVariableTookBack_FindMinus()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        StaleAfterSecondVariable(Copy);
        if Copy.Find('-') then
            repeat
                Seen += Format(Copy.Id) + ' ';
                Copy.Name := 'M';
                Copy.Modify();
            until Copy.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_SetRangeOfTextFieldInGroup1()
    var
        Copy: Record "G1R Row";
        Seen: Text;
    begin
        Stale(Copy);
        Copy.FilterGroup(1);
        Copy.SetRange(Txt, '');
        Seen := Copy.GetFilters() + '/';
        Copy.FilterGroup(0);
        Seen += Format(Copy.Count());
        Copy.FilterGroup(1);
        Copy.SetRange(Txt);
        Check(Seen, 'Txt: ''''/5');
    end;

    [Test]
    procedure Stale_Temporary_FindMinus()
    var
        Copy: Record "G1R Row";
        Tmp: Record "G1R Row" temporary;
        I: Integer;
        Seen: Text;
    begin
        Stale(Copy);
        for I := 1 to 5 do begin
            Tmp.Id := I;
            Tmp.Flag := I mod 2 = 0;
            Tmp.Insert();
        end;
        Tmp.CopyFilters(Copy);
        if Tmp.Find('-') then
            repeat
                Seen += Format(Tmp.Id) + ' ';
            until Tmp.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_RecordRef_FindMinus()
    var
        Copy: Record "G1R Row";
        Ref: RecordRef;
        Seen: Text;
    begin
        Stale(Copy);
        Ref.GetTable(Copy);
        if Ref.Find('-') then
            repeat
                Seen += Format(Ref.Field(1).Value()) + ' ';
            until Ref.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_ByValue_FindSetForUpdate_ModifyInLoop()
    var
        Setter: Record "G1R Row";
    begin
        Seed(Setter);
        Setter.FilterGroup(0);
        Check(LoopByValue(Setter, Setter, true), '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_ByValue_FindMinus()
    var
        Setter: Record "G1R Row";
    begin
        Seed(Setter);
        Setter.FilterGroup(0);
        Check(LoopByValue(Setter, Setter, false), '1 2 3 4 5 ');
    end;

    local procedure LoopByValue(Own: Record "G1R Row"; var Setter: Record "G1R Row"; Write: Boolean) Seen: Text
    var
        Found: Boolean;
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Flag);
        if Write then
            Found := Own.FindSet(true)
        else
            Found := Own.Find('-');
        if Found then
            repeat
                Seen += Format(Own.Id) + ' ';
                if Write then begin
                    Own.Name := 'M';
                    Own.Modify();
                end;
            until Own.Next() = 0;
    end;

    [Test]
    procedure Stale_RecordRefMadeBefore_FindSetForUpdate()
    var
        Setter: Record "G1R Row";
        Ref: RecordRef;
        Seen: Text;
    begin
        Seed(Setter);
        Ref.GetTable(Setter);
        Setter.SetRange(Flag);
        Ref.FilterGroup(0);
        if Ref.FindSet(true) then
            repeat
                Seen += Format(Ref.Field(1).Value()) + ' ';
            until Ref.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;

    [Test]
    procedure Stale_SameFilterOnSecondVariable_FindMinus()
    var
        Setter, Second : Record "G1R Row";
        Seen: Text;
    begin
        Seed(Setter);
        Second.FilterGroup(1);
        Second.SetRange(Flag, true);
        Second.FilterGroup(0);
        Setter.SetRange(Flag);
        if Second.Find('-') then
            repeat
                Seen += Format(Second.Id) + ' ';
            until Second.Next() = 0;
        Check(Seen, '1 2 3 4 5 ');
    end;
}
