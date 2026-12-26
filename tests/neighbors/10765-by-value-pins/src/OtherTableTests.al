// The tests of OtherTable.al.
codeunit 50710 "BP Tests"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_Filter()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;

    [Test]
    procedure OtherTable_SecondParameter()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Second(1, Entry));
    end;

    [Test]
    procedure OtherTable_KeyDescendingGroup2()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.SetCurrentKey(Kind);
        Entry.Ascending(false);
        Entry.FilterGroup(2);
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;

    [Test]
    procedure OtherTable_FlowFilterGroup2()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.FilterGroup(2);
        Entry.SetRange("Kind Filter", 'B');
        Entry.FilterGroup(0);
        Entry.Expect(Buffer.Describe(Entry));
    end;

    [Test]
    procedure OtherTable_NoFilter()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.Get(1);
        Entry.Expect(Buffer.Describe(Entry));
    end;

    [Test]
    procedure ThirdTable_Procedure()
    var
        Entry: Record "BP Entry";
        Holder: Record "BP Holder";
    begin
        Entry.Seed();
        Holder.Check();
    end;

    [Test]
    procedure ThirdTable_OnInsert()
    var
        Entry: Record "BP Entry";
        Holder: Record "BP Holder";
    begin
        Entry.Seed();
        Holder.Insert(true);
    end;

    [Test]
    procedure ThirdTable_OnValidate()
    var
        Entry: Record "BP Entry";
        Holder: Record "BP Holder";
    begin
        Entry.Seed();
        Holder.Validate(Mode, 1);
    end;

    [Test]
    procedure ThirdTable_OnModify()
    var
        Entry: Record "BP Entry";
        Holder: Record "BP Holder";
    begin
        Entry.Seed();
        Holder.Insert();
        Holder.Modify(true);
    end;

    [Test]
    procedure ThirdTable_OnDelete()
    var
        Entry: Record "BP Entry";
        Holder: Record "BP Holder";
    begin
        Entry.Seed();
        Holder.Insert();
        Holder.Delete(true);
    end;

    [Test]
    procedure Publisher_CalledDirectly()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.SetRange(Kind, 'B');
        Buffer.OnThing(Entry);
    end;

    [Test]
    procedure OwnTable_Filter()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        Entry.Expect(Entry.OwnCaller(1));
    end;

    [Test]
    procedure OwnTable_FlowFilterGroup2()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        Entry.Expect(Entry.OwnCaller(2));
    end;

    [Test]
    procedure OwnTable_KeyDescendingInGroup2()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        Entry.Expect(Entry.OwnCaller(3));
    end;

    [Test]
    procedure OwnTable_SecondParameter()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        Entry.Expect(Entry.OwnCaller(7));
    end;

    [Test]
    procedure OtherTable_ReadIsolationNoFilter()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.ReadIsolation := IsolationLevel::UpdLock;
        Entry.Expect(Buffer.Describe(Entry));
    end;

    [Test]
    procedure OtherTable_ReadIsolationPrimaryKey()
    var
        Entry: Record "BP Entry";
        Caller: Codeunit "BP Caller";
    begin
        Entry.Seed();
        Entry.Expect(Caller.Isolated(IsolationLevel::UpdLock, 1));
    end;
}

codeunit 50711 "BP N1"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_ReadIsolationFromTest()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.ReadIsolation := IsolationLevel::UpdLock;
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;
}

codeunit 50712 "BP N2"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_ReadIsolationDeclaredKey()
    var
        Entry: Record "BP Entry";
        Caller: Codeunit "BP Caller";
    begin
        Entry.Seed();
        Entry.Expect(Caller.Isolated(IsolationLevel::UpdLock, 2));
    end;
}

codeunit 50713 "BP N3"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_CalleeObsolete()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.DescribeObsolete(Entry));
    end;
}

codeunit 50714 "BP N4"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_CalleeTryUsed()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.SetRange(Kind, 'B');
        if not Buffer.TryDescribe(Entry) then
            Error(GetLastErrorText());
    end;
}

codeunit 50715 "BP N5"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_CalleeTryStatement()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.Seed();
        Entry.SetRange(Kind, 'B');
        Buffer.TryDescribe(Entry);
    end;
}

codeunit 50716 "BP N6"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_CallerTryUsed()
    var
        Entry: Record "BP Entry";
        Caller: Codeunit "BP Caller";
    begin
        Entry.Seed();
        if not Caller.TryCaller() then
            Error(GetLastErrorText());
    end;
}

codeunit 50717 "BP N7"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_CallerTryStatement()
    var
        Entry: Record "BP Entry";
        Caller: Codeunit "BP Caller";
    begin
        Entry.Seed();
        Caller.TryCaller();
    end;
}

codeunit 50718 "BP N8"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_VirtualTable()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
        Numbers: Record Integer;
    begin
        Entry.Seed();
        Numbers.SetRange(Number, 1, 3);
        if Buffer.Numbers(Numbers) <> '' then
            Error('filters');
    end;
}

codeunit 50719 "BP N9"
{
    Subtype = Test;

    [Test]
    procedure ThirdTable_OnRename()
    var
        Entry: Record "BP Entry";
        Holder: Record "BP Holder";
    begin
        Entry.Seed();
        Holder.Insert();
        Holder.Rename(2);
    end;
}

codeunit 50720 "BP N10"
{
    Subtype = Test;

    [Test]
    procedure ThirdTable_ProcedureObsolete()
    var
        Entry: Record "BP Entry";
        Holder: Record "BP Holder";
    begin
        Entry.Seed();
        Holder.CheckObsolete();
    end;
}

codeunit 50721 "BP N11"
{
    Subtype = Test;

    [Test]
    procedure OwnTable_MarksMarkedOnlyOff()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        Entry.Expect(Entry.OwnCaller(4));
    end;
}

codeunit 50722 "BP N12"
{
    Subtype = Test;

    [Test]
    procedure OwnTable_CalleeObsolete()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        Entry.Expect(Entry.OwnCaller(5));
    end;
}

codeunit 50723 "BP N13"
{
    Subtype = Test;

    [Test]
    procedure OwnTable_CalleeTry()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        if Entry.OwnCaller(6) <> 'ok' then
            Error(GetLastErrorText());
    end;
}

codeunit 50724 "BP N14"
{
    Subtype = Test;

    [Test]
    procedure OwnTable_CallerTry()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        if not Entry.OwnTryCaller() then
            Error(GetLastErrorText());
    end;
}

codeunit 50725 "BP N16"
{
    Subtype = Test;

    [Test]
    procedure OwnTable_CallerObsolete()
    var
        Entry: Record "BP Entry";
    begin
        Entry.Seed();
        Entry.Expect(Entry.OwnObsoleteCaller());
    end;
}
