codeunit 50100 "NCF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Rows: 1 C1 kind 1, 2 C1 kind 2, 3 C2 kind 3, 4 C3 kind 4; amounts 10, 20, 30, 40. Links: C1 weight 5, C2 weight 9.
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
        Link.Load := 5;
        Link.Insert();
        Link.Id := 2;
        Link.Contact := 'C2';
        Link.Load := 9;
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

    local procedure Rows(var Q: Query "NCF Decimal Table Filter") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Sum FlowField") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Inner Join") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + '/' + Format(Q.LinkId) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Flow Without") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF One Field Twice") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    local procedure Rows(var Q: Query "NCF Left Join") Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + '/' + Format(Q.LinkId) + ' ';
        Q.Close();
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
    procedure Kept_CountFlowField()
    var
        Q: Query "NCF FlowField";
    begin
        Seed();
        Q.SetFilter(Links, '0');
        Q.SetRange(Links);
        Same('1 2 3 ', Rows(Q));
    end;

    [Test]
    procedure Kept_LeftJoin_StaticFilterApplies()
    var
        Q: Query "NCF Left Join";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2|C3');
        Same('3/2 ', Rows(Q));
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
    procedure Assumed_ColumnAndElementOverOneField()
    var
        Q: Query "NCF One Field Twice";
    begin
        Seed();
        Q.SetRange(Kind, 1);
        Q.SetRange(Kind);
        Same('3 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_RangeFromTo()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Contact, 'C1', 'C2');
        Q.SetRange(Contact);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_LeftJoinChild_ZeroAcceptedAfterRemoval()
    var
        Q: Query "NCF Left Join";
    begin
        Seed();
        Q.SetRange(Contact);
        Q.SetRange(Weight);
        Q.SetFilter(Weight, '<1');
        Same('4/0 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_LeftJoinChild_ReplacedByAFilterThatAcceptsZero()
    var
        Q: Query "NCF Left Join";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2|C3');
        Q.SetFilter(Weight, '>=0');
        Same('1/1 2/1 3/2 4/0 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_CountAlone_GetFilter()
    var
        Q: Query "NCF Count";
    begin
        Seed();
        Q.SetRange(Qty);
        Same('', Q.GetFilter(Qty));
    end;

    [Test]
    procedure Assumed_IntegerColumn_BlankAfterRemoval()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(IdF, 1, 9);
        Q.SetFilter(Kind, '4');
        Q.SetRange(Kind);
        Q.SetFilter(Kind, '');
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_LeftJoinChild_SetRangeTwice()
    var
        Q: Query "NCF Left Join";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2|C3');
        Q.SetRange(Weight);
        Q.SetRange(Weight);
        Same('1/1 2/1 3/2 4/0 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_SetRangeTwice()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Q.SetRange(Contact);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_SetFilterThenBlankThenSetRange()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetFilter(Contact, '');
        Q.SetRange(Contact);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_SetRangeAlone()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Contact);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_BlankAlone()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, '');
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_SetFilterThenBlank()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetFilter(Contact, '');
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_Decimal()
    var
        Q: Query "NCF Decimal Filter";
    begin
        Seed();
        Q.SetFilter(Amount, '>0');
        Q.SetRange(Amount);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_Text()
    var
        Q: Query "NCF Text Const";
    begin
        Seed();
        Q.SetFilter(Descr, 'two');
        Q.SetRange(Descr);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_Sum()
    var
        Q: Query "NCF Sum";
    begin
        Seed();
        Q.SetFilter(Total, '>0');
        Q.SetRange(Total);
        Same('C1 C2 C3 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_Sum_GetFilter()
    var
        Q: Query "NCF Sum";
    begin
        Seed();
        Q.SetFilter(Total, '>0');
        Q.SetRange(Total);
        Same('', Q.GetFilter(Total));
    end;

    [Test]
    procedure Assumed_DecimalWithTableFilter()
    var
        Q: Query "NCF Decimal Table Filter";
    begin
        Seed();
        Q.SetRange(Amount);
        Same('2 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_SumFlowField()
    var
        Q: Query "NCF Sum FlowField";
    begin
        Seed();
        Q.SetRange(Weight);
        Same('1 2 3 4 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_ElementBlank()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetFilter(IdF, '');
        Same('2 3 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_InnerJoinChild()
    var
        Q: Query "NCF Inner Join";
    begin
        Seed();
        Q.SetRange(Weight);
        Same('1/1 2/1 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_InnerJoinParent()
    var
        Q: Query "NCF Inner Join";
    begin
        Seed();
        Q.SetFilter(Contact, '');
        Same('3/2 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_LeftJoinChild_ParentsWithoutAChildReturn()
    var
        Q: Query "NCF Left Join";
    begin
        Seed();
        Q.SetRange(Contact, 'C3');
        Q.SetRange(Weight);
        Same('4/0 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_LeftJoinChild_FilterAgain()
    var
        Q: Query "NCF Left Join";
    begin
        Seed();
        Q.SetRange(Weight);
        Q.SetRange(Contact);
        Q.SetFilter(Weight, '>1');
        Same('1/1 2/1 3/2 ', Rows(Q));
    end;

    [Test]
    procedure Assumed_Holder_1_RemovesAndOpens()
    var
        Holder: Codeunit "NCF Holder";
    begin
        Seed();
        Same('1 2 3 4 ', Holder.RemoveOpenAndRead());
    end;

    [Test]
    procedure Assumed_Holder_2_ALaterTestReads()
    var
        Holder: Codeunit "NCF Holder";
    begin
        Seed();
        Same('1 2 3 4 ', Holder.OpenAndRead());
    end;

    [Test]
    procedure Kept_Holder_3_ClearedThenRead()
    var
        Holder: Codeunit "NCF Holder";
    begin
        Seed();
        Holder.Reset();
        Same('1 2 ', Holder.OpenAndRead());
    end;

    [Test]
    procedure Kept_FlowFieldWithoutColumnFilter_Rows()
    var
        Q: Query "NCF Flow Without";
    begin
        Seed();
        Q.SetRange(Weight, 9);
        Same('3 ', Rows(Q));
    end;

    [Test]
    procedure Kept_CountFlowFieldWithoutColumnFilter_GetFilters()
    var
        Q: Query "NCF Count Flow Without";
    begin
        Seed();
        Q.SetRange(Links, 1);
        Same('Links: 1', Q.GetFilters());
    end;

    [Test]
    procedure Assumed_Holder_4_OpensARestoredJoin()
    var
        Holder: Codeunit "NCF Join Holder";
    begin
        Seed();
        Same('1', Holder.OpenAndReadOne());
    end;

    [Test]
    procedure Assumed_Holder_5_ALaterTestReadsOn()
    var
        Holder: Codeunit "NCF Join Holder";
    begin
        Same('2 3 4 ', Holder.ReadOn());
    end;

    [Test]
    procedure Removed_ColumnAndElement()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetFilter(Kind, '4');
        Q.SetRange(IdF, 1);
        Q.SetRange(Kind);
        Q.SetRange(IdF);
        Same('1 2 3 4 ', Rows(Q));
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
        Q.SetRange(Id, 1);
        Q.SetRange(Contact, 'C2');
        Q.SetFilter(Contact, 'C1|C2');
        Same('C1|C2', Q.GetFilter(Contact));
        Same('Id: 1, Contact: C1|C2', Q.GetFilters());
    end;

    [Test]
    procedure Getter_RemovedCode()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Id, 1);
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetRange(Contact);
        Same('', Q.GetFilter(Contact));
        Same('Id: 1', Q.GetFilters());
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
    procedure Removed_TwoElements()
    var
        Q: Query "NCF Two Elements";
    begin
        Seed();
        Q.SetRange(GrpF);
        Q.Open();
        Q.Read();
        Same('1', Format(Q.Id));
        Q.Read();
        Same('2', Format(Q.Id));
        if Q.Read() then
            Error('a third row');
    end;

    [Test]
    procedure AssumedGetter_PlaceholderFilterRemoved()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Id, 1);
        Q.SetFilter(Contact, '%1|%2', 'C1', 'C2');
        Q.SetRange(Contact);
        Same('', Q.GetFilter(Contact));
        Same('Id: 1', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_RangeOnACodeColumn()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Contact, 'C1', 'C2');
        Same('C1..C2', Q.GetFilter(Contact));
        Same('Contact: C1..C2', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_RangeOnAnIntegerColumn()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(Kind, 1, 9);
        Same('1..9', Q.GetFilter(Kind));
        Same('Id: 2, Kind: 1..9', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_RangeOnAFilterElement()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(IdF, 1, 9);
        Same('1..9', Q.GetFilter(IdF));
        Same('Id: 1..9, Kind: >1&<4', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_ValueOnAnIntegerColumn()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(Kind, 4);
        Same('4', Q.GetFilter(Kind));
    end;

    [Test]
    procedure AssumedGetter_RangeOnACountColumn()
    var
        Q: Query "NCF Count";
    begin
        Seed();
        Q.SetRange(Qty, 1, 3);
        Same('1..3', Q.GetFilter(Qty));
        Same('Qty: 1..3', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_CodeColumnFilteredAlone()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Same('C1|C2', Q.GetFilter(Contact));
    end;

    [Test]
    procedure AssumedGetter_FirstColumnSetTwice()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Id, 1);
        Q.SetRange(Id, 2);
        Q.SetFilter(Contact, 'C1|C2');
        Same('Id: 2, Contact: C1|C2', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_TwoElements()
    var
        Q: Query "NCF Two Elements";
    begin
        Seed();
        Q.SetRange(Id, 1);
        Q.SetRange(GrpF, 1);
        Same('Contact: C1, Id: 1, Grp: 1', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_ElementSetAfterTheFirstColumn()
    var
        Q: Query "NCF Integer Filter Group";
    begin
        Seed();
        Q.SetRange(Id, 2);
        Q.SetRange(GrpF, 1);
        Same('Id: 2, Grp: 1, Kind: >1&<4', Q.GetFilters());
        Q.SetRange(Id, 3);
        Same('Grp: 1, Id: 3, Kind: >1&<4', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_LaterRuntimeFilter()
    var
        Q: Query "NCF Later Column";
    begin
        Seed();
        Q.SetRange(Kind, 1);
        Same('Contact: C1, Kind: 1', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_FlowFieldWithoutColumnFilter()
    var
        Q: Query "NCF Flow Without";
    begin
        Seed();
        Q.SetRange(Weight, 9);
        Same('Load: 9', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_FlowFieldReplaced()
    var
        Q: Query "NCF Sum FlowField";
    begin
        Seed();
        Q.SetRange(Weight, 9);
        Same('Load: 9', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_ColumnAndElementOverOneField()
    var
        Q: Query "NCF One Field Twice";
    begin
        Seed();
        Same('Kind: 3, Kind: >1', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_JoinColumnBetween()
    var
        Q: Query "NCF Inner Join";
    begin
        Seed();
        Q.SetRange(LinkId, 1);
        Q.SetRange(Weight);
        Same('Contact: C1, Id: 1', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_JoinThreeFilters()
    var
        Q: Query "NCF Inner Join";
    begin
        Seed();
        Q.SetRange(Id, 1);
        Same('Id: 1, Contact: C1, Load: >5', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_ElementThenColumnSet()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(IdF, 3);
        Q.SetFilter(Kind, '4');
        Same('Id: 3, Kind: 4', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_ColumnSetTwice()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetFilter(Kind, '4');
        Q.SetFilter(Kind, '3');
        Same('Id: 2, Kind: 3', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_HeldQuery()
    var
        Holder: Codeunit "NCF Holder";
    begin
        Holder.Remove();
        Same('', Holder.Filter());
    end;

    [Test]
    procedure AssumedGetter_FlowFieldNamedByTheSummedField()
    var
        Q: Query "NCF Sum FlowField";
    begin
        Seed();
        Same('Load: >5', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_AfterSetRangeAlone()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetRange(Contact);
        Same('', Q.GetFilter(Contact));
    end;

    [Test]
    procedure AssumedGetter_AfterFilterThenBlank()
    var
        Q: Query "NCF Code Const";
    begin
        Seed();
        Q.SetFilter(Contact, 'C1|C2');
        Q.SetFilter(Contact, '');
        Same('', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_ElementAlone()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(Kind, 2);
        Q.SetRange(Kind);
        Same('Id: 2', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_ElementSetColumnStatic()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(IdF, 3);
        Same('Id: 3, Kind: >1&<4', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_Decimal()
    var
        Q: Query "NCF Decimal Filter";
    begin
        Seed();
        Same('Amount: >15', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_Text()
    var
        Q: Query "NCF Text Const";
    begin
        Seed();
        Same('one', Q.GetFilter(Descr));
    end;

    [Test]
    procedure AssumedGetter_LeftJoin()
    var
        Q: Query "NCF Left Join";
    begin
        Seed();
        Same('Contact: C1, Load: >5', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_JoinChildRemoved()
    var
        Q: Query "NCF Inner Join";
    begin
        Seed();
        Q.SetRange(Id, 1);
        Q.SetRange(Weight);
        Same('Id: 1, Contact: C1', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_FirstColumnThenElement()
    var
        Q: Query "NCF Integer Filter Group";
    begin
        Seed();
        Q.SetRange(Kind);
        Q.SetRange(Id, 2);
        Same('Grp: 0, Id: 2', Q.GetFilters());
    end;

    [Test]
    procedure AssumedGetter_ElementRemoved()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(Id, 2);
        Q.SetRange(IdF);
        Same('Id: 2, Kind: >1&<4', Q.GetFilters());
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

    local procedure RemoveContact(var Q: Query "NCF Code Const")
    begin
        Q.SetFilter(Contact, 'C3');
        Q.SetRange(Contact);
    end;

    [Test]
    procedure RefusedGetter_PlainColumnOverTheElementsField_ColumnFilterRemoved()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(Kind);
        Q.SetRange(Id, 2);
        Same('Id: 2, Id: 2', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_PlainColumnOverTheElementsField()
    var
        Q: Query "NCF Integer Filter";
    begin
        Seed();
        Q.SetRange(Id, 2);
        Same('Id: 2, Id: 2, Kind: >1&<4', Q.GetFilters());
    end;

    [Test]
    procedure RefusedGetter_ColumnFilterOnTheFirstColumnBesideAnElement()
    var
        Q: Query "NCF First Column";
    begin
        Seed();
        Same('Kind: >1&<4, Grp: 0', Q.GetFilters());
    end;
}

codeunit 50102 "NCF Holder"
{
    SingleInstance = true;

    var
        Q: Query "NCF Code Const";

    procedure Remove()
    begin
        Q.SetRange(Contact);
    end;

    procedure RemoveOpenAndRead(): Text
    begin
        Remove();
        exit(OpenAndRead());
    end;

    procedure OpenAndRead() Result: Text
    begin
        Q.Open();
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
    end;

    procedure Filter(): Text
    begin
        exit(Q.GetFilter(Contact));
    end;

    procedure Reset()
    begin
        Clear(Q);
    end;
}

codeunit 50103 "NCF Join Holder"
{
    SingleInstance = true;

    var
        Q: Query "NCF Left Join";

    procedure OpenAndReadOne(): Text
    begin
        Q.SetFilter(Contact, 'C1|C2|C3');
        Q.SetFilter(Weight, '>=0');
        Q.Open();
        Q.Read();
        exit(Format(Q.Id));
    end;

    procedure ReadOn() Result: Text
    begin
        while Q.Read() do
            Result += Format(Q.Id) + ' ';
        Q.Close();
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
