codeunit 50100 "NCF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Rows: 1 C1 kind 1, 2 C1 kind 2, 3 C2 kind 3, 4 C3 kind 4; amounts 10, 20, 30, 40. One link each for C1 and C2.
    local procedure Seed()
    var
        Row: Record "NCF Row";
        Link: Record "NCF Link";
    begin
        Row.DeleteAll();
        Link.DeleteAll();
        AddRow(1, 'C1', 'one');
        AddRow(2, 'C1', 'two');
        AddRow(3, 'C2', 'three');
        AddRow(4, 'C3', 'four');
        Link.Id := 1;
        Link.Contact := 'C1';
        Link.Insert();
        Link.Id := 2;
        Link.Contact := 'C2';
        Link.Insert();
    end;

    local procedure AddRow(Id: Integer; Contact: Code[10]; Descr: Text[20])
    var
        Row: Record "NCF Row";
    begin
        Row.Id := Id;
        Row.Contact := Contact;
        Row.Kind := Id;
        Row.Amount := Id * 10;
        Row.Descr := Descr;
        Row.Insert();
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Rows(var Q: Query "NCF Code Const") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Integer Filter") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Integer Const") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Code Filter") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Decimal Filter") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Text Const") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Table Filter Too") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF FlowField") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Trigger") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Two Columns") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Later Column") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Count") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Contact) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Sum") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Contact) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Plain In Group") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Contact) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Joined") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Count And Sum") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Contact) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Integer Filter Alone") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    [Test]
    procedure Kept_SetRangeAlone()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Contact);
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_SetFilterBlankAlone()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, '');
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_SetFilterThenBlank()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetFilter(Contact, '');
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_SetFilterThenBlankThenSetRange()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetFilter(Contact, '');
        Q.SetRange(Contact);
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_IntegerConst()
    var
        Q: Query "NCF Integer Const";
    begin
        Seed();
        Q.SetFilter(Kind, '1|2');
        Q.SetRange(Kind);
        Same('1 ', Rows(Q));
    end;

    [Test]
    procedure Kept_CodeFilter()
    var
        Q: Query "NCF Code Filter";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_DecimalFilter()
    var
        Q: Query "NCF Decimal Filter";
    begin
        Seed();
        Q.SetFilter(Amount, '>0');
        Q.SetRange(Amount);
        Same('2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Kept_TextConst()
    var
        Q: Query "NCF Text Const";
    begin
        Seed();
        Q.SetFilter(Descr, 'two');
        Q.SetRange(Descr);
        Same('1 ', Rows(Q));
    end;

    [Test]
    procedure Kept_WithDataItemTableFilter()
    var
        Q: Query "NCF Table Filter Too";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_FlowFieldColumn()
    var
        Q: Query "NCF FlowField";
    begin
        Seed();
        Q.SetFilter(Links, '0');
        Q.SetRange(Links);
        Same('1 2 3 ', Rows(Q));
    end;

    [Test]
    procedure Kept_SumColumn()
    var
        Q: Query "NCF Sum";
    begin
        Seed();
        Q.SetFilter(Total, '>0');
        Q.SetRange(Total);
        Same('C3 ', Rows(Q));
    end;

    [Test]
    procedure Kept_SumColumn_GetFilter()
    var
        Q: Query "NCF Sum";
    begin
        Seed();
        Q.SetFilter(Total, '>0');
        Q.SetRange(Total);
        Same('>35', Q.GetFilter(Total));
    end;

    [Test]
    procedure Kept_PlainColumnOfAGroupedQuery()
    var
        Q: Query "NCF Plain In Group";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Same('C1 ', Rows(Q));
    end;

    [Test]
    procedure Kept_JoinedQuery()
    var
        Q: Query "NCF Joined";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_RuntimeFilterReplaces()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Contact, 'C2');
        Same('3 ', Rows(Q));
    end;

    [Test]
    procedure Kept_ClearBringsTheColumnFilterBack()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Clear(Q);
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_FilterAgainAfterRemoval()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Q.SetRange(Contact, 'C3');
        Same('4 ', Rows(Q));
    end;

    [Test]
    procedure Kept_CountAlone_GetFilter()
    var
        Q: Query "NCF Count";
    begin
        Seed();
        Q.SetRange(Qty);
        Same('>1', Q.GetFilter(Qty));
    end;

    [Test]
    procedure Removed_AfterSetFilter()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Removed_AfterSetRangeValue()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Contact, 'C2');
        Q.SetRange(Contact);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Removed_ThenBlank()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Q.SetFilter(Contact, '');
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Kept_SetRangeTwice()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Q.SetRange(Contact);
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Removed_AfterReadAndClose()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Same('1 2 3 ', Rows(Q));
        Q.SetRange(Contact);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Removed_WhileOpen()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.Open();
        Q.Read();
        Q.SetRange(Contact);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Removed_InOnBeforeOpen()
    var
        Q: Query "NCF Trigger";
    begin
        Seed();
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Removed_ByACalledProcedure()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        RemoveContact(Q);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Removed_ReadBySaveAsCsv()
    var
        Q: Query "NCF Code Const";
        Blob: Codeunit "NCF Blob";
        OutStr: OutStream;
        InStr: InStream;
        Csv: Text;
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Blob.CreateOutStream(OutStr);
        Q.SaveAsCsv(OutStr);
        Blob.CreateInStream(InStr);
        InStr.Read(Csv);
        if not Csv.Contains('4,C3') then
            Error('the file lacks row 4: %1', Csv);
    end;

    [Test]
    procedure Removed_IntegerColumn()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(IdF, 1, 9);
        Same('2 3 ', Rows(Q));
        Q.SetFilter(Kind, '4');
        Q.SetRange(Kind);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Removed_FilterElement()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(IdF, 1);
        Q.SetRange(IdF);
        Same('2 3 ', Rows(Q));
    end;

    [Test]
    procedure Removed_CountColumn()
    var
        Q: Query "NCF Count";
    begin
        Seed();
        Q.SetFilter(Qty, '>5');
        Q.SetRange(Qty);
        Same('C1 C2 C3 ', Rows(Q));
    end;

    [Test]
    procedure Getter_FreshCode()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Same('C1', Q.GetFilter(Contact));
        Same('Contact: C1', Q.GetFilters());
    end;

    [Test]
    procedure Getter_ReplacedCode()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Same('C1|C2', Q.GetFilter(Contact));
        Same('Contact: C1|C2', Q.GetFilters());
    end;

    [Test]
    procedure Getter_RemovedCode()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Same('', Q.GetFilter(Contact));
        Same('', Q.GetFilters());
    end;

    [Test]
    procedure Getter_ElementAndColumn()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Same('Id: 2, Kind: >1&<4', Q.GetFilters());
    end;

    [Test]
    procedure Getter_RemovedCount()
    var
        Q: Query "NCF Count";
    begin
        Seed();
        Q.SetFilter(Qty, '>5');
        Q.SetRange(Qty);
        Same('', Q.GetFilter(Qty));
        Same('', Q.GetFilters());
    end;

    [Test]
    procedure Kept_CountNextToSum()
    var
        Q: Query "NCF Count And Sum";
    begin
        Seed();
        Q.SetFilter(Qty, '>0');
        Q.SetRange(Qty);
        Same('C1 ', Rows(Q));
    end;

    [Test]
    procedure Kept_TwoStaticColumns()
    var
        Q: Query "NCF Two Columns";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Same('1 2 ', Rows(Q));
    end;

    [Test]
    procedure Kept_IntegerFilterWithoutTheElement()
    var
        Q: Query "NCF Integer Filter Alone";
    begin
        Seed();
        Q.SetFilter(Kind, '4');
        Q.SetRange(Kind);
        Same('2 3 ', Rows(Q));
    end;

    [Test]
    procedure Getter_ColumnThenElementSet()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetFilter(Kind, '4');
        Same('Id: 2, Kind: 4', Q.GetFilters());
        Q.SetRange(IdF, 3);
        Same('Id: 3, Kind: 4', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_AfterSetRangeAlone()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Contact);
        Same('C1', Q.GetFilter(Contact));
    end;

    [Test]
    procedure RefusedGetter_AfterFilterThenBlank()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetFilter(Contact, '');
        Same('', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_IntegerConst()
    var
        Q: Query "NCF Integer Const";
    begin
        Seed();
        Same('1', Q.GetFilter(Kind));
    end;

    [Test]
    procedure RefusedGetter_TwoColumns()
    var
        Q: Query "NCF Two Columns";
    begin
        Seed();
        Same('Contact: C1, Kind: <4', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_LaterRuntimeFilter()
    var
        Q: Query "NCF Later Column";
    begin
        Seed();
        Q.SetRange(Kind, 1);
        Same('Contact: C1, Kind: 1', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_ElementWithAnotherFilter()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(Id, 2);
        Same('', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_ElementAlone()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(Kind, 2);
        Q.SetRange(Kind);
        Same('Id: 2', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_ElementSetColumnStatic()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(IdF, 3);
        Same('Id: 3, Kind: >1&<4', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_ElementThenColumnSet()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(IdF, 3);
        Q.SetFilter(Kind, '4');
        Same('Id: 3, Kind: 4', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_ColumnSetTwice()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetFilter(Kind, '4');
        Q.SetFilter(Kind, '3');
        Same('Id: 2, Kind: 3', Q.GetFilters());
    end;

    local procedure RemoveContact(var Q: Query "NCF Code Const")
    begin
        Q.SetFilter(Contact, 'C3');
        Q.SetRange(Contact);
    end;
}

codeunit 50101 "NCF Blob"
{
    var
        Holder: Record "NCF Blob Row" temporary;

    procedure CreateOutStream(var OutStr: OutStream)
    begin
        Holder.Content.CreateOutStream(OutStr);
    end;

    procedure CreateInStream(var InStr: InStream)
    begin
        Holder.Content.CreateInStream(InStr);
    end;
}

table 50102 "NCF Blob Row"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Content; Blob) { }
    }
    keys { key(PK; Id) { } }
}
