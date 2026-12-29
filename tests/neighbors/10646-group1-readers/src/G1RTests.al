// Neighbors of runner issue 10646: a filter in filter group 1 that a Record variable of a procedure that has returned set
// (SetRange(Flag, false), rows 1, 3 and 5 match), read by another variable. Each test takes the filter back first.
codeunit 97963 "G1R Tests"
{
    Subtype = Test;

    local procedure TakeBack()
    var
        Row: Record "G1R Row";
        Sub: Record "G1R Sub Row";
    begin
        Row.FilterGroup(1);
        Row.SetRange(Id);
        Row.SetRange(Tag);
        Row.SetRange(Flag);
        Row.SetRange(Name);
        Row.SetRange(Amt);
        Row.SetRange(Txt);
        Row.SetRange(Fl);
        Row.FilterGroup(0);
        Sub.FilterGroup(1);
        Sub.SetRange(Flag);
        Sub.FilterGroup(0);
    end;

    local procedure Seed()
    var
        Row: Record "G1R Row";
        I: Integer;
    begin
        TakeBack();
        Row.DeleteAll();
        for I := 1 to 5 do begin
            Row.Init();
            Row.Id := I;
            Row.Tag := I;
            Row.Flag := I mod 2 = 0;
            Row.Name := 'N' + Format(I);
            Row.Amt := I;
            Row.Txt := 'T' + Format(I);
            Row.Insert();
        end;
    end;

    local procedure SetFlag()
    var
        Setter: Record "G1R Row";
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        TakeBack();
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Reader_OwnSetFilterGroup0_Count()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.SetFilter(Tag, '1..3');
        Check(Format(Reader.Count()), '2');
    end;

    [Test]
    procedure Reader_OwnSetRangeOneValue_FindSet()
    var
        Reader: Record "G1R Row";
        Result: Text;
    begin
        Seed();
        SetFlag();
        Reader.SetRange(Tag, 3);
        if Reader.FindSet() then
            repeat
                Result += Format(Reader.Id);
            until Reader.Next() = 0;
        Check(Result, '3');
    end;

    [Test]
    procedure Reader_GetFilterInGroup0()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Check('[' + Reader.GetFilter(Flag) + ']', '[]');
    end;

    [Test]
    procedure Reader_OwnFilterThenResetThenCount()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.SetRange(Tag, 1, 3);
        Reader.Reset();
        Check(Format(Reader.Count()), '3');
    end;

    [Test]
    procedure Reader_NextTwoSteps()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.FindSet();
        Reader.Next(2);
        Check(Format(Reader.Id), '5');
    end;

    [Test]
    procedure Reader_FindSetForUpdate()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Check(Format(Reader.FindSet(true)), 'Yes');
    end;

    [Test]
    procedure Reader_FindMinus()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Check(Format(Reader.Find('-')), 'Yes');
    end;

    [Test]
    procedure Reader_ModifyAll()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.ModifyAll(Tag, 9);
        Check('done', 'done');
    end;

    [Test]
    procedure Reader_Rename()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.Get(1);
        Check(Format(Reader.Rename(11)), 'Yes');
    end;

    [Test]
    procedure Reader_DeleteOneRow()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.Get(2);
        Check(Format(Reader.Delete()), 'Yes');
    end;

    [Test]
    procedure Reader_DeleteAllRunTrigger()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.DeleteAll(true);
        Check('done', 'done');
    end;

    [Test]
    procedure Reader_InsertRunTrigger()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.Id := 9;
        Check(Format(Reader.Insert(true)), 'Yes');
    end;

    [Test]
    procedure Reader_SetCurrentKeyThenCount()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.SetCurrentKey(Tag);
        Check(Format(Reader.Count()), '3');
    end;

    [Test]
    procedure Reader_OwnFilterInGroup2ThenCount()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.FilterGroup(2);
        Reader.SetRange(Tag, 1, 3);
        Reader.FilterGroup(0);
        Check(Format(Reader.Count()), '2');
    end;

    [Test]
    procedure Reader_AddsSecondFilterInGroup1()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.FilterGroup(1);
        Reader.SetRange(Tag, 1, 3);
        Reader.FilterGroup(0);
        Check(Format(Reader.Count()), '2');
    end;

    [Test]
    procedure Reader_CountInGroup1()
    var
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Reader.FilterGroup(1);
        Check(Format(Reader.Count()), '3');
    end;

    [Test]
    procedure Setter_DecimalField_ReaderCount()
    var
        Setter: Record "G1R Dec Row";
        Reader: Record "G1R Dec Row";
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Amt, 2);
        Setter.FilterGroup(0);
        Check(Format(Reader.Count()), '0');
    end;

    [Test]
    procedure Setter_TextField_ReaderCount()
    var
        Setter: Record "G1R Txt Row";
        Reader: Record "G1R Txt Row";
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Txt, 'T2');
        Setter.FilterGroup(0);
        Check(Format(Reader.Count()), '0');
    end;

    [Test]
    procedure Setter_KeyField_ReaderFindFirst()
    var
        Setter: Record "G1R Key Row";
        Reader: Record "G1R Key Row";
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Id, 2, 3);
        Setter.FilterGroup(0);
        Check(Format(Reader.FindFirst()), 'No');
    end;

    [Test]
    procedure Setter_RecordRef_ReaderIsEmpty()
    var
        Reader: Record "G1R Ref Row";
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"G1R Ref Row");
        RecRef.FilterGroup(1);
        RecRef.Field(3).SetRange(false);
        RecRef.FilterGroup(0);
        Check(Format(Reader.IsEmpty()), 'Yes');
    end;

    [Test]
    procedure RecordRefReader_FindSet()
    var
        RecRef: RecordRef;
    begin
        Seed();
        SetFlag();
        RecRef.Open(Database::"G1R Row");
        Check(Format(RecRef.FindSet()), 'Yes');
    end;

    [Test]
    procedure TemporaryReader_FindFirst()
    var
        Row: Record "G1R Row";
        TempRow: Record "G1R Row" temporary;
    begin
        Seed();
        Row.FindSet();
        repeat
            TempRow := Row;
            TempRow.Insert();
        until Row.Next() = 0;
        SetFlag();
        Check(Format(TempRow.FindFirst()), 'Yes');
    end;

    [Test]
    procedure TemporaryReader_IsEmpty()
    var
        TempRow: Record "G1R Row" temporary;
    begin
        Seed();
        SetFlag();
        Check(Format(TempRow.IsEmpty()), 'Yes');
    end;

    [Test]
    procedure SubscribedTable_ReaderInsert()
    var
        Setter: Record "G1R Sub Row";
        Reader: Record "G1R Sub Row";
    begin
        TakeBack();
        Reader.DeleteAll();
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
        Reader.Id := 1;
        Check(Format(Reader.Insert()), 'Yes');
    end;

    [Test]
    procedure SubscribedTable_ReaderCount()
    var
        Setter: Record "G1R Sub Row";
        Reader: Record "G1R Sub Row";
    begin
        TakeBack();
        Setter.DeleteAll();
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
        Check(Format(Reader.Count()), '0');
    end;

    [Test]
    procedure SetterStillInScope_ReaderCount()
    var
        Setter: Record "G1R Row";
        Reader: Record "G1R Row";
    begin
        Seed();
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
        Check(Format(Reader.Count()) + ' ' + Format(Setter.Count()), '3 3');
    end;

    [Test]
    procedure TakeBackOfOtherField_LeavesFilter()
    var
        Other: Record "G1R Row";
        Reader: Record "G1R Row";
    begin
        Seed();
        SetFlag();
        Other.FilterGroup(1);
        Other.SetRange(Tag);
        Other.FilterGroup(0);
        Check(Format(Reader.Count()), '3');
    end;

    [Test]
    procedure StaleCopy_Copy_AfterTakeBack()
    var
        Setter: Record "G1R Row";
        Holder: Record "G1R Row";
        Count: Text;
    begin
        Seed();
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
        Holder.Copy(Setter);
        TakeBack();
        Count := Format(Holder.Count());
        Holder.FilterGroup(1);
        Check(Count + ' g1={' + Holder.GetFilters() + '}', '5 g1={}');
    end;

    [Test]
    procedure StaleCopy_Assign_AfterTakeBack()
    var
        Setter: Record "G1R Row";
        Holder: Record "G1R Row";
        Count: Text;
    begin
        Seed();
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
        Holder := Setter;
        TakeBack();
        Count := Format(Holder.Count());
        Holder.FilterGroup(1);
        Check(Count + ' g1={' + Holder.GetFilters() + '}', '5 g1={}');
    end;

    [Test]
    procedure StaleCopy_CopyFilters_AfterTakeBack()
    var
        Setter: Record "G1R Row";
        Holder: Record "G1R Row";
        Count: Text;
    begin
        Seed();
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
        Holder.CopyFilters(Setter);
        TakeBack();
        Count := Format(Holder.Count());
        Holder.FilterGroup(1);
        Check(Count + ' g1={' + Holder.GetFilters() + '}', '5 g1={}');
    end;

    [Test]
    procedure StaleCopy_SetTable_AfterTakeBack()
    var
        Setter: Record "G1R Row";
        Holder: Record "G1R Row";
        Ref: RecordRef;
        Count: Text;
    begin
        Seed();
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
        Ref.GetTable(Setter);
        Ref.SetTable(Holder);
        TakeBack();
        Count := Format(Holder.Count());
        Holder.FilterGroup(1);
        Check(Count + ' g1={' + Holder.GetFilters() + '}', '5 g1={}');
    end;

    [Test]
    procedure StaleCopy_Copy_ReadBeforeTakeBack()
    var
        Setter: Record "G1R Row";
        Holder: Record "G1R Row";
        Count: Text;
    begin
        Seed();
        Setter.FilterGroup(1);
        Setter.SetRange(Flag, false);
        Setter.FilterGroup(0);
        Holder.Copy(Setter);
        Count := Format(Holder.Count());
        Holder.FilterGroup(1);
        Check(Count + ' g1={' + Holder.GetFilters() + '}', '3 g1={Flag: No}');
    end;
}
