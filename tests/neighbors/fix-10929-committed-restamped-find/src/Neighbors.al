// Neighbors of al-runner issue 10929: a find filtered or sorted on SystemRowVersion of a table that holds a restamped row
// (a row whose Insert was sent after a higher row version, so BC gives it a later row version than this runtime does) that an
// earlier transaction committed. Row R (Id 20) is inserted first, the other table is written, R is committed; row S (Id 10) is
// inserted and committed afterwards, so primary key order (10, 20) differs from row version order (20, 10). The bounds come from
// Database.LastUsedRowVersion(): Mark0 before R, Mark1 after R's commit, Mark2 after S's commit, Mark3 after a third row U (Id 5) is committed. The tests compare the runner's
// main and head binaries; they are not pins (corpus PR 2355 RowVersionCommittedRestampedFind.al measures the served shapes).
table 98300 "CR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Amount; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name, SystemRowVersion) { }
    }
}

table 98301 "CR Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; V; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// Codeunit.Run target: inserts R and writes the other table, then commits inside.
codeunit 98302 "CR Run Helper"
{
    trigger OnRun()
    var
        Row: Record "CR Row";
        Other: Record "CR Other";
    begin
        Row.Id := 20;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
    end;
}

codeunit 98303 "CR Scenario"
{
    procedure Clear()
    var
        Row: Record "CR Row";
        Other: Record "CR Other";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Commit();
    end;

    procedure InsertR()
    var
        Row: Record "CR Row";
        Other: Record "CR Other";
    begin
        Row.Id := 20;
        Row.Amount := 20;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
    end;

    procedure InsertS(Id: Integer)
    var
        Row: Record "CR Row";
    begin
        Row.Id := Id;
        Row.Amount := Id;
        Row.Insert();
        Commit();
    end;

    procedure Ids(var Row: Record "CR Row"): Text
    var
        Result: Text;
    begin
        if Row.FindSet() then
            repeat
                Result += Format(Row.Id) + ',';
            until Row.Next() = 0;
        exit('[' + Result + ']');
    end;

    procedure Check(Name: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', Name, Got, Want);
    end;
}

codeunit 98304 "CR Find Tests"
{
    Subtype = Test;

    var
        Scenario: Codeunit "CR Scenario";
        Mark0: BigInteger;
        Mark1: BigInteger;
        Mark2: BigInteger;
        Mark3: BigInteger;

    local procedure Setup()
    begin
        Scenario.Clear();
        Mark0 := LastUsedRowVersion();
        Scenario.InsertR();
        Commit();
        Mark1 := LastUsedRowVersion();
        Scenario.InsertS(10);
        Mark2 := LastUsedRowVersion();
        Scenario.InsertS(5);
        Mark3 := LastUsedRowVersion();
    end;

    // Served on the head, refused on main.

    [Test]
    procedure Above_Mark2_ReturnsLaterRowOnly()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.SetFilter(SystemRowVersion, '>%1', Mark2);
        Scenario.Check('>mark2', Scenario.Ids(Row), '[5,]');
    end;

    [Test]
    procedure Above_Mark2_CountFindFirstFindLastIsEmpty()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.SetFilter(SystemRowVersion, '>%1', Mark2);
        Scenario.Check('count', Format(Row.Count()), '1');
        Scenario.Check('findfirst', Format(Row.FindFirst()) + ' ' + Format(Row.Id), 'Yes 5');
        Scenario.Check('findlast', Format(Row.FindLast()) + ' ' + Format(Row.Id), 'Yes 5');
        Scenario.Check('isempty', Format(Row.IsEmpty()), 'No');
    end;

    [Test]
    procedure Windows_Around_R()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.SetFilter(SystemRowVersion, '>%1', Mark0);
        Scenario.Check('>mark0', Scenario.Ids(Row), '[5,10,20,]');
        Row.SetFilter(SystemRowVersion, '<=%1', Mark2);
        Scenario.Check('<=mark2', Scenario.Ids(Row), '[10,20,]');
        Row.SetFilter(SystemRowVersion, '>%1&<=%2', Mark0, Mark2);
        Scenario.Check('>mark0&<=mark2', Scenario.Ids(Row), '[10,20,]');
        Row.SetFilter(SystemRowVersion, '>%1&<=%2', Mark2, Mark3);
        Scenario.Check('>mark2&<=mark3', Scenario.Ids(Row), '[5,]');
    end;

    [Test]
    procedure Unfiltered_And_Sorted()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Scenario.Check('unfiltered', Scenario.Ids(Row), '[5,10,20,]');
        Row.SetCurrentKey(SystemRowVersion);
        Scenario.Check('asc', Scenario.Ids(Row), '[20,10,5,]');
        Row.Ascending(false);
        Scenario.Check('desc', Scenario.Ids(Row), '[5,10,20,]');
    end;

    [Test]
    procedure Sorted_And_Filtered()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.SetCurrentKey(SystemRowVersion);
        Row.SetFilter(SystemRowVersion, '>%1', Mark0);
        Scenario.Check('sorted >mark0', Scenario.Ids(Row), '[20,10,5,]');
        Row.SetFilter(SystemRowVersion, '>%1', Mark2);
        Scenario.Check('sorted >mark2', Scenario.Ids(Row), '[5,]');
    end;

    // The bound is the LastUsedRowVersion() right after R's commit, which BC's R lies at or below, or the version of the other
    // table's row, which BC's R lies above: this runtime's two numbers are equal, so the find keeps main's answer.
    [Test]
    procedure Above_Mark1_Is_Ambiguous()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.SetFilter(SystemRowVersion, '>%1', Mark1);
        Scenario.Check('>mark1', Scenario.Ids(Row), '[5,10,]');
    end;

    [Test]
    procedure RecordRef_FindSet_Above_Mark2()
    var
        Row: Record "CR Row";
        RecRef: RecordRef;
        Result: Text;
    begin
        Setup();
        RecRef.Open(Database::"CR Row");
        RecRef.Field(Row.FieldNo(SystemRowVersion)).SetFilter('>%1', Mark2);
        if RecRef.FindSet() then
            repeat
                Result += Format(RecRef.Field(1).Value) + ',';
            until RecRef.Next() = 0;
        Scenario.Check('ref >mark2', '[' + Result + ']', '[5,]');
    end;

    [Test]
    procedure CommittedInCodeunitRun_Above_Mark2()
    var
        Row: Record "CR Row";
        Helper: Codeunit "CR Run Helper";
    begin
        Scenario.Clear();
        Helper.Run();
        Scenario.InsertS(10);
        Mark2 := LastUsedRowVersion();
        Scenario.InsertS(5);
        Row.SetFilter(SystemRowVersion, '>%1', Mark2);
        Scenario.Check('>mark2', Scenario.Ids(Row), '[5,]');
    end;

    [Test]
    procedure CommittedByTestEnd_1_Inserts()
    begin
        Scenario.Clear();
        Scenario.InsertR();
    end;

    [Test]
    procedure CommittedByTestEnd_2_Finds()
    var
        Row: Record "CR Row";
        Last: BigInteger;
    begin
        Scenario.InsertS(10);
        Last := LastUsedRowVersion();
        Scenario.InsertS(5);
        Row.SetFilter(SystemRowVersion, '>%1', Last);
        Scenario.Check('>last', Scenario.Ids(Row), '[5,]');
    end;

    // Neighbors that keep main's answer: unmeasured shapes.

    [Test]
    procedure SameTransaction_Find_Above_Mark()
    var
        Row: Record "CR Row";
    begin
        Scenario.Clear();
        Mark0 := LastUsedRowVersion();
        Scenario.InsertR();
        Row.SetFilter(SystemRowVersion, '>%1', Mark0 + 1000);
        Scenario.Check('same transaction', Scenario.Ids(Row), '[]');
    end;

    [Test]
    procedure Bound_Taken_From_The_Other_Table_Row()
    var
        Row: Record "CR Row";
        Other: Record "CR Other";
    begin
        Setup();
        Other.Get(1);
        Row.SetFilter(SystemRowVersion, '>%1', Other.SystemRowVersion);
        Scenario.Check('>other', Scenario.Ids(Row), '[5,10,20,]');
    end;

    [Test]
    procedure Literal_Bound_Inside_The_Rows_Window()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.SetFilter(SystemRowVersion, '>%1', Mark0 + 1);
        Scenario.Check('>mark0+1', Scenario.Ids(Row), '[5,10,20,]');
    end;

    [Test]
    procedure R_Modified_After_Commit()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.Get(20);
        Row.Name := 'x';
        Row.Modify();
        Commit();
        Row.Reset();
        Row.SetFilter(SystemRowVersion, '>%1', Mark3);
        Scenario.Check('modified', Scenario.Ids(Row), '[20,]');
    end;

    [Test]
    procedure R_Renamed_After_Commit()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.Get(20);
        Row.Rename(30);
        Commit();
        Row.Reset();
        Row.SetFilter(SystemRowVersion, '>%1', Mark3);
        Scenario.Check('renamed', Scenario.Ids(Row), '[30,]');
    end;

    [Test]
    procedure R_Deleted_After_Commit()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.Get(20);
        Row.Delete();
        Commit();
        Row.Reset();
        Row.SetFilter(SystemRowVersion, '>%1', Mark0);
        Scenario.Check('deleted', Scenario.Ids(Row), '[5,10,]');
    end;

    [Test]
    procedure Two_Committed_Restamped_Rows()
    var
        Row: Record "CR Row";
        Other: Record "CR Other";
    begin
        Setup();
        Row.Id := 40;
        Row.Insert();
        Other.Get(1);
        Other.V := 2;
        Other.Modify();
        Commit();
        Row.Reset();
        Row.SetFilter(SystemRowVersion, '>%1', LastUsedRowVersion());
        Scenario.Check('two restamped', Scenario.Ids(Row), '[]');
    end;

    [Test]
    procedure Sorted_With_Another_Row_Written_Inside_The_Window()
    var
        Row: Record "CR Row";
        Other: Record "CR Other";
    begin
        Scenario.Clear();
        Row.Id := 10;
        Row.Insert();
        Commit();
        Row.Id := 20;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Row.Get(10);
        Row.Name := 'q';
        Row.Modify();
        Commit();
        Row.Reset();
        Row.SetCurrentKey(SystemRowVersion);
        Scenario.Check('sorted', Scenario.Ids(Row), '[20,10,]');
    end;

    [Test]
    procedure Key_With_Name_And_Version_Above_Mark2()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.SetCurrentKey(Name, SystemRowVersion);
        Row.SetFilter(SystemRowVersion, '>%1', Mark2);
        Scenario.Check('byname >mark2', Scenario.Ids(Row), '[5,]');
    end;

    [Test]
    procedure Temporary_Table_Copy()
    var
        Tmp: Record "CR Row" temporary;
    begin
        Setup();
        Tmp.Id := 7;
        Tmp.Insert();
        Tmp.SetFilter(SystemRowVersion, '>%1', Mark1);
        // BC 28.5 counts 0: the temporary row has no row version of the server.
        Scenario.Check('temporary', Format(Tmp.Count()), '0');
    end;

    // Rows of one send, and finds that start at the place of a buffer.

    [Test]
    procedure OneSend_Sorted_Walk()
    var
        Ins: Record "CR Row";
        Last: Record "CR Row";
        Other: Record "CR Other";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Last.Reset();
        Last.SetCurrentKey(SystemRowVersion);
        Scenario.Check('one send', Scenario.Ids(Last), '[20,15,10,]');
    end;

    [Test]
    procedure OneSend_ReadBuffer_FindNext()
    var
        Ins: Record "CR Row";
        Last: Record "CR Row";
        Other: Record "CR Other";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.Get(20);
        Ins.SetCurrentKey(SystemRowVersion);
        Scenario.Check('read buffer', Format(Ins.Find('>')) + ' ' + Format(Ins.Id), 'Yes 15');
    end;

    [Test]
    procedure OneSend_InsertBuffer_FindNext()
    var
        Ins: Record "CR Row";
        Last: Record "CR Row";
        Other: Record "CR Other";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Scenario.Check('insert buffer', Format(Ins.Find('>')) + ' ' + Format(Ins.Id), 'Yes 10');
    end;

    [Test]
    procedure OneSend_InsertBuffer_Assigned()
    var
        Ins: Record "CR Row";
        Last: Record "CR Row";
        Other: Record "CR Other";
        Cp: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Cp := Ins;
        Cp.SetCurrentKey(SystemRowVersion);
        Scenario.Check('assigned', Format(Cp.Next()), '1');
    end;

    [Test]
    procedure OneSend_InsertBuffer_Copied()
    var
        Ins: Record "CR Row";
        Last: Record "CR Row";
        Other: Record "CR Other";
        Cp: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Cp.Copy(Ins);
        Cp.SetCurrentKey(SystemRowVersion);
        Scenario.Check('copied', Format(Cp.Next()), '1');
    end;

    [Test]
    procedure OneSend_InsertBuffer_SetTable()
    var
        Ins: Record "CR Row";
        Last: Record "CR Row";
        Other: Record "CR Other";
        RecRef: RecordRef;
        Cp: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        RecRef.GetTable(Ins);
        RecRef.SetTable(Cp);
        Cp.SetCurrentKey(SystemRowVersion);
        Scenario.Check('settable', Format(Cp.Next()), '1');
    end;

    [Test]
    procedure OneSend_InsertBuffer_TransferFields()
    var
        Ins: Record "CR Row";
        Last: Record "CR Row";
        Other: Record "CR Other";
        Cp: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Cp.TransferFields(Ins);
        Cp.SetCurrentKey(SystemRowVersion);
        Scenario.Check('transferfields', Format(Cp.Next()), '1');
    end;

    [Test]
    procedure SentAlone_InsertBuffer_FindNext()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Scenario.Check('alone', Format(Ins.Find('>')) + ' ' + Format(Ins.Id), 'Yes 10');
    end;

    [Test]
    procedure CalcSums_Above_Mark2()
    var
        Row: Record "CR Row";
    begin
        Setup();
        Row.SetFilter(SystemRowVersion, '>%1', Mark2);
        Row.CalcSums(Amount);
        Scenario.Check('calcsums', Format(Row.Amount), '5');
    end;

    [Test]
    [HandlerFunctions('OpenCardShown')]
    procedure OneSend_InsertBuffer_PageRun()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
        Last: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Page.Run(Page::"CR Open Card", Ins);
    end;

    [Test]
    procedure OneSend_InsertBuffer_SetRecord_PageNext()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
        Last: Record "CR Row";
        Card: Page "CR Card";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Card.SetRecord(Ins);
        Scenario.Check('set record', Card.DoNext(), '1 10');
    end;

    // A page that ran hands back the row it read, not the buffer it was given (BC 28.5).
    [Test]
    procedure OneSend_InsertBuffer_SetRecord_SetTableView_PageNext()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
        Last: Record "CR Row";
        Card: Page "CR Card";
        View: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Card.SetRecord(Ins);
        View.SetCurrentKey(SystemRowVersion);
        Card.SetTableView(View);
        Scenario.Check('set table view', Card.DoNext(), '1 10');
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure OneSend_InsertBuffer_GetRecord_Next()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
        Last: Record "CR Row";
        Card: Page "CR Card";
        Got: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Last.Id := 15;
        Last.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Card.SetRecord(Ins);
        Card.RunModal();
        Card.GetRecord(Got);
        Got.SetCurrentKey(SystemRowVersion);
        Scenario.Check('get record', Format(Got.Next()) + ' ' + Format(Got.Id), '1 15');
    end;

    [Test]
    [HandlerFunctions('OpenCardShown')]
    procedure SentAlone_InsertBuffer_PageRun()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Page.Run(Page::"CR Open Card", Ins);
    end;

    [Test]
    procedure SentAlone_InsertBuffer_SetRecord_PageNext()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
        Card: Page "CR Card";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Card.SetRecord(Ins);
        Scenario.Check('set record', Card.DoNext(), '1 10');
    end;

    [Test]
    procedure SentAlone_InsertBuffer_SetRecord_SetTableView_PageNext()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
        Card: Page "CR Card";
        View: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Card.SetRecord(Ins);
        View.SetCurrentKey(SystemRowVersion);
        Card.SetTableView(View);
        Scenario.Check('set table view', Card.DoNext(), '1 10');
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure SentAlone_InsertBuffer_GetRecord_Next()
    var
        Ins: Record "CR Row";
        Other: Record "CR Other";
        Card: Page "CR Card";
        Got: Record "CR Row";
    begin
        Scenario.Clear();
        Ins.Id := 20;
        Ins.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.V := 1;
        Other.Modify();
        Commit();
        Scenario.InsertS(10);
        Ins.SetCurrentKey(SystemRowVersion);
        Card.SetRecord(Ins);
        Card.RunModal();
        Card.GetRecord(Got);
        Got.SetCurrentKey(SystemRowVersion);
        Scenario.Check('get record', Format(Got.Next()) + ' ' + Format(Got.Id), '1 10');
    end;

    [Test]
    procedure Report_Above_Mark2()
    var
        Row: Record "CR Row";
        Walk: Report "CR Walk";
    begin
        Setup();
        Row.SetCurrentKey(SystemRowVersion);
        Row.SetFilter(SystemRowVersion, '>%1', Mark0);
        Walk.SetTableView(Row);
        Walk.UseRequestPage(false);
        Walk.RunModal();
        Scenario.Check('report', Walk.Result(), '20,10,5,');
    end;

    // The page hands its own record to itself: source and target of the copy are one record.
    [Test]
    [HandlerFunctions('HandsToSelf')]
    procedure Page_Hands_Its_Record_To_Itself()
    var
        Row: Record "CR Row";
    begin
        Scenario.Clear();
        Row.Id := 3;
        Row.Insert();
        Page.Run(Page::"CR Card", Row);
    end;

    [PageHandler]
    procedure HandsToSelf(var Card: Page "CR Card")
    begin
        Scenario.Check('hand to self', Card.HandToSelf(), '3');
    end;

    [PageHandler]
    procedure OpenCardShown(var Card: TestPage "CR Open Card")
    begin
    end;

    [ModalPageHandler]
    procedure CardOk(var Card: TestPage "CR Card")
    begin
        Card.OK().Invoke();
    end;
}

page 98305 "CR Card"
{
    PageType = Card;
    SourceTable = "CR Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }

    procedure HandToSelf(): Text
    begin
        CurrPage.SetRecord(Rec);
        CurrPage.GetRecord(Rec);
        exit(Format(Rec.Id));
    end;

    procedure DoNext(): Text
    begin
        Rec.SetCurrentKey(SystemRowVersion);
        exit(Format(Rec.Next()) + ' ' + Format(Rec.Id));
    end;
}

page 98307 "CR Open Card"
{
    PageType = Card;
    SourceTable = "CR Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Scenario: Codeunit "CR Scenario";
    begin
        Rec.SetCurrentKey(SystemRowVersion);
        Scenario.Check('page run', Format(Rec.Next()) + ' ' + Format(Rec.Id), '1 10');
    end;
}

report 98306 "CR Walk"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "CR Row")
        {
            trigger OnAfterGetRecord()
            begin
                Ids += Format(Id) + ',';
            end;
        }
    }

    procedure Result(): Text
    begin
        exit(Ids);
    end;

    var
        Ids: Text;
}
