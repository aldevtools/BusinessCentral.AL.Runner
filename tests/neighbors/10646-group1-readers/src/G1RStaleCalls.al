// A copy that still holds the old filter of group 1 after the holder took it back, in the calls no corpus cell has (review
// round 3 of runner PR 11262): they run. Rows 1 and 5 match the old filter too, so that each check holds whether the call
// reads the old filter or the emptied set: which of the two Business Central reads is not measured.
codeunit 97968 "G1R Stale Calls"
{
    Subtype = Test;

    local procedure Stale(var Holder: Record "G1R Row")
    var
        Setter: Record "G1R Row";
        I: Integer;
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Flag);
        Setter.FilterGroup(0);
        Setter.DeleteAll();
        for I := 1 to 5 do begin
            Setter.Init();
            Setter.Id := I;
            Setter.Tag := I;
            Setter.Flag := I mod 2 = 0;
            Setter.Insert();
        end;
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Holder := Setter;
        Setter.SetRange(Flag);
        Holder.FilterGroup(0);
    end;

    local procedure CheckId(Holder: Record "G1R Row"; Want: Integer)
    begin
        if Holder.Id <> Want then
            Error('got row %1, want row %2', Holder.Id, Want);
    end;

    [Test]
    procedure Stale_SetCurrentKey_FindFirst()
    var
        Holder: Record "G1R Row";
    begin
        Stale(Holder);
        Holder.SetCurrentKey(Tag);
        Holder.FindFirst();
        CheckId(Holder, 1);
    end;

    [Test]
    procedure Stale_Descending_FindFirst()
    var
        Holder: Record "G1R Row";
    begin
        Stale(Holder);
        Holder.Ascending(false);
        Holder.FindFirst();
        CheckId(Holder, 5);
    end;

    [Test]
    procedure Stale_FindMinus()
    var
        Holder: Record "G1R Row";
    begin
        Stale(Holder);
        Holder.Find('-');
        CheckId(Holder, 1);
    end;

    [Test]
    procedure Stale_FindSetForUpdate()
    var
        Holder: Record "G1R Row";
    begin
        Stale(Holder);
        Holder.FindSet(true);
        CheckId(Holder, 1);
    end;

    [Test]
    procedure Stale_TestField_CalcFields_GetView()
    var
        Holder: Record "G1R Row";
    begin
        Stale(Holder);
        Holder.Get(1);
        Holder.TestField(Tag, 1);
        if Holder.GetView() = '' then
            Error('no view');
    end;

    [Test]
    procedure Stale_Mark_MarkedOnly_FindFirst()
    var
        Holder: Record "G1R Row";
    begin
        Stale(Holder);
        Holder.Get(5);
        Holder.Mark(true);
        Holder.MarkedOnly(true);
        Holder.FindFirst();
        CheckId(Holder, 5);
    end;

    [Test]
    procedure Stale_SetRangeOfTextFieldInGroup1()
    var
        Holder: Record "G1R Row";
    begin
        Stale(Holder);
        Holder.FilterGroup(1);
        Holder.SetRange(Txt, '');
        Holder.FilterGroup(0);
        Holder.FindFirst();
        CheckId(Holder, 1);
        Holder.FilterGroup(1);
        Holder.SetRange(Txt);
        Holder.SetRange(Flag);
    end;

    [Test]
    procedure Stale_Temporary_InsertModifyFindLast()
    var
        Holder: Record "G1R Row";
        Tmp: Record "G1R Row" temporary;
    begin
        Stale(Holder);
        Tmp.CopyFilters(Holder);
        Tmp.Id := 7;
        Tmp.Insert();
        Tmp.Tag := 7;
        Tmp.Modify();
        Tmp.FindLast();
        CheckId(Tmp, 7);
    end;

    [Test]
    procedure Stale_RecordRef_Number()
    var
        Holder: Record "G1R Row";
        Ref: RecordRef;
    begin
        Stale(Holder);
        Ref.GetTable(Holder);
        if Ref.Number() <> Database::"G1R Row" then
            Error('got %1', Ref.Number());
    end;
}
