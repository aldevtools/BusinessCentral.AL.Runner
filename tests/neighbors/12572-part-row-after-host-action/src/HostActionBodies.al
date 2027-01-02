// What BC's client reads when a host action runs while the test stands below the first row of a temporary ListPart that an
// OnValidate of the host filled again. One action per body.
codeunit 50100 "PAG HA Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        RowCount: Integer;
        Updates: Integer;
        Saves: Boolean;
        StandOn: Integer;

    // The next Build of the part: NewRows rows (-1: the rows stay, -2: one row more), NewUpdates calls of CurrPage.Update, and the
    // row it leaves Rec on (0: where it is).
    procedure Plan(NewRows: Integer; NewUpdates: Integer; NewSaves: Boolean; NewStandOn: Integer)
    begin
        RowCount := NewRows;
        Updates := NewUpdates;
        Saves := NewSaves;
        StandOn := NewStandOn;
    end;

    procedure Rows(): Integer
    begin
        exit(RowCount);
    end;

    procedure UpdateCount(): Integer
    begin
        exit(Updates);
    end;

    procedure UpdateSaves(): Boolean
    begin
        exit(Saves);
    end;

    procedure Stand(): Integer
    begin
        exit(StandOn);
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

codeunit 50101 "PAG HA Work"
{
    var
        Total: Integer;

    procedure DoNothing()
    begin
    end;

    procedure Count(Number: Integer)
    begin
        Total += Number;
    end;

    procedure ReadHeads()
    var
        Head: Record "PAG HA Head";
    begin
        if Head.FindSet() then
            repeat
                Total += StrLen(Head."No.");
            until Head.Next() = 0;
    end;

    procedure WriteHead()
    var
        Head: Record "PAG HA Head";
    begin
        Head."No." := 'H2';
        Head.Insert();
    end;

    procedure ModifyHead()
    var
        Head: Record "PAG HA Head";
    begin
        Head.Get('H1');
        Head.Name := 'changed';
        Head.Modify();
    end;

    procedure DeleteHead()
    var
        Head: Record "PAG HA Head";
    begin
        Head.Get('H1');
        Head.Delete();
    end;

    procedure Save()
    begin
        Commit();
    end;

    procedure Fail()
    begin
        Error('failed');
    end;
}

table 50100 "PAG HA Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50101 "PAG HA Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Figure; Integer) { }
    }

    keys
    {
        key(PK; "Head No.", "Line No.") { Clustered = true; }
    }
}

page 50100 "PAG HA Part"
{
    PageType = ListPart;
    SourceTable = "PAG HA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Figure; Rec.Figure) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PAG HA Log";
        Factor: Integer;

    trigger OnAfterGetRecord()
    begin
        Rec.Figure := Factor * 100 + Rec."Line No.";
        Log.Add('R' + Format(Rec."Line No.") + '=' + Format(Rec.Figure));
    end;

    procedure Build(NewFactor: Integer)
    var
        i: Integer;
    begin
        Factor := NewFactor;
        Log.Add('B' + Format(NewFactor));
        if Log.Rows() >= 0 then begin
            Rec.DeleteAll();
            for i := 1 to Log.Rows() do
                InsertRow(i);
        end;
        if Log.Rows() = -2 then
            InsertRow(Rec.Count() + 1);
        if Log.Stand() > 0 then
            if Rec.Get('H1', Log.Stand()) then;
        // -1: the part is filtered to rows two and up. -2: the part is sorted the other way round.
        if Log.Stand() = -1 then begin
            Rec.SetFilter("Line No.", '>=2');
            if Rec.FindFirst() then;
        end;
        if Log.Stand() = -2 then begin
            Rec.Ascending(false);
            if Rec.FindFirst() then;
        end;
        for i := 1 to Log.UpdateCount() do
            CurrPage.Update(Log.UpdateSaves());
        Log.Add('b');
    end;

    // No OnValidate of the host calls this one.
    procedure BuildOther(NewFactor: Integer)
    begin
        Build(NewFactor);
    end;

    local procedure InsertRow(LineNo: Integer)
    begin
        Rec.Init();
        Rec."Head No." := 'H1';
        Rec."Line No." := LineNo;
        Rec.Insert();
    end;
}

page 50102 "PAG HA Other"
{
    PageType = Card;
    SourceTable = "PAG HA Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

page 50101 "PAG HA Card"
{
    PageType = Card;
    SourceTable = "PAG HA Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Factor; Factor)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Log.Add('v');
                    CurrPage.Lines.Page.Build(Factor);
                    Log.Add('/v');
                end;
            }
            part(Lines; "PAG HA Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(EmptyBody)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(OneLog)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                end;
            }
            action(DoesNothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Work.DoNothing();
                end;
            }
            action(Counts)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Work.Count(3);
                end;
            }
            action(ReadsTable)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Work.ReadHeads();
                end;
            }
            action(WritesTable)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Work.WriteHead();
                end;
            }
            action(Fails)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Work.Fail();
                end;
            }
            action(ShowsMessage)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Message('shown');
                end;
            }
            action(SetsVariable)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Other := 5;
                end;
            }
            action(UpdatesHost)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    CurrPage.Update(false);
                end;
            }
            action(Refill3)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 0, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill5)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(5, 0, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill2)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(2, 0, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill1)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(1, 0, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill0)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(0, 0, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill3Update)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 1, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill3UpdateSave)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 1, true, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill5Update)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(5, 1, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill3OnTwo)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 0, false, 2);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill3OnLast)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 0, false, 0);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(KeepsRows)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(-1, 0, false, 0);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(KeepsRowsOnFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(-1, 0, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(KeepsRowsUpdate)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(-1, 1, false, 0);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(AddsRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(-2, 0, false, 0);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(RefillTwice)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 0, false, 1);
                    CurrPage.Lines.Page.Build(7);
                    CurrPage.Lines.Page.Build(8);
                end;
            }
            action(RefillVariable)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 0, false, 1);
                    CurrPage.Lines.Page.Build(Factor + 5);
                end;
            }
            action(AsksConfirm)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    if Confirm('sure') then
                        Log.Add('y');
                end;
            }
            action(RunsModal)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Page.RunModal(Page::"PAG HA Other");
                    Log.Add('a');
                end;
            }
            action(RunsPage)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Page.Run(Page::"PAG HA Other");
                    Log.Add('a');
                end;
            }
            action(Commits)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Work.Save();
                end;
            }
            action(ModifiesHead)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Work.ModifyHead();
                end;
            }
            action(DeletesHead)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Work.DeleteHead();
                end;
            }
            action(MovesHost)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    Work.WriteHead();
                    if Rec.FindLast() then;
                end;
            }
            action(UpdatesHostSave)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    CurrPage.Update(true);
                end;
            }
            action(SavesHost)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    CurrPage.SaveRecord();
                end;
            }
            action(ClosesHost)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                    CurrPage.Close();
                end;
            }
            action(Refill3UpdateTwice)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 2, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill3OnTwoUpdate)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 1, false, 2);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill3OnTwoUpdateSave)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 1, true, 2);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill3OnLastUpdate)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 1, false, 3);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill1Update)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(1, 1, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(Refill25)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(25, 0, false, 1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(RefillFiltered)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 0, false, -1);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(RefillDescending)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 0, false, -2);
                    CurrPage.Lines.Page.Build(7);
                end;
            }
            action(RefillOther)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Plan(3, 0, false, 1);
                    CurrPage.Lines.Page.BuildOther(7);
                end;
            }
        }
    }

    var
        Log: Codeunit "PAG HA Log";
        Work: Codeunit "PAG HA Work";
        Factor: Integer;
        Other: Integer;

    trigger OnOpenPage()
    begin
        Factor := 1;
        CurrPage.Lines.Page.Build(Factor);
    end;
}

codeunit 50102 "PAG HA Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PAG HA Log";
        Trace: Text;

    [Test]
    procedure Stood_EmptyBody()
    begin
        Observe(true, 3, 2, 'EmptyBody');
    end;

    [Test]
    procedure Moved_EmptyBody()
    begin
        Observe(false, 3, 2, 'EmptyBody');
    end;

    [Test]
    procedure Stood_OneLog()
    begin
        Observe(true, 3, 2, 'OneLog');
    end;

    [Test]
    procedure Stood_DoesNothing()
    begin
        Observe(true, 3, 2, 'DoesNothing');
    end;

    [Test]
    procedure Moved_DoesNothing()
    begin
        Observe(false, 3, 2, 'DoesNothing');
    end;

    [Test]
    procedure Stood_Counts()
    begin
        Observe(true, 3, 2, 'Counts');
    end;

    [Test]
    procedure Stood_ReadsTable()
    begin
        Observe(true, 3, 2, 'ReadsTable');
    end;

    [Test]
    procedure Moved_ReadsTable()
    begin
        Observe(false, 3, 2, 'ReadsTable');
    end;

    [Test]
    procedure Stood_WritesTable()
    begin
        Observe(true, 3, 2, 'WritesTable');
    end;

    [Test]
    procedure Stood_Fails()
    begin
        Observe(true, 3, 2, 'Fails');
    end;

    [Test]
    [HandlerFunctions('OnMessage')]
    procedure Stood_ShowsMessage()
    begin
        Observe(true, 3, 2, 'ShowsMessage');
    end;

    [Test]
    procedure Stood_SetsVariable()
    begin
        Observe(true, 3, 2, 'SetsVariable');
    end;

    [Test]
    procedure Stood_UpdatesHost()
    begin
        Observe(true, 3, 2, 'UpdatesHost');
    end;

    [Test]
    procedure Stood_Refill3()
    begin
        Observe(true, 3, 2, 'Refill3');
    end;

    [Test]
    procedure Stood_Refill5()
    begin
        Observe(true, 3, 2, 'Refill5');
    end;

    [Test]
    procedure Moved_Refill5()
    begin
        Observe(false, 3, 2, 'Refill5');
    end;

    [Test]
    procedure Stood_Refill2()
    begin
        Observe(true, 3, 2, 'Refill2');
    end;

    [Test]
    procedure Moved_Refill2()
    begin
        Observe(false, 3, 2, 'Refill2');
    end;

    [Test]
    procedure Stood_Refill1()
    begin
        Observe(true, 3, 2, 'Refill1');
    end;

    [Test]
    procedure Moved_Refill1()
    begin
        Observe(false, 3, 2, 'Refill1');
    end;

    [Test]
    procedure Stood_Refill0()
    begin
        Observe(true, 3, 2, 'Refill0');
    end;

    [Test]
    procedure Stood_Refill3Update()
    begin
        Observe(true, 3, 2, 'Refill3Update');
    end;

    [Test]
    procedure Moved_Refill3Update()
    begin
        Observe(false, 3, 2, 'Refill3Update');
    end;

    [Test]
    procedure Stood_Refill3UpdateSave()
    begin
        Observe(true, 3, 2, 'Refill3UpdateSave');
    end;

    [Test]
    procedure Stood_Refill5Update()
    begin
        Observe(true, 3, 2, 'Refill5Update');
    end;

    [Test]
    procedure Stood_Refill3OnTwo()
    begin
        Observe(true, 3, 2, 'Refill3OnTwo');
    end;

    [Test]
    procedure Stood_Refill3OnLast()
    begin
        Observe(true, 3, 2, 'Refill3OnLast');
    end;

    [Test]
    procedure Stood_KeepsRows()
    begin
        Observe(true, 3, 2, 'KeepsRows');
    end;

    [Test]
    procedure Stood_KeepsRowsOnFirst()
    begin
        Observe(true, 3, 2, 'KeepsRowsOnFirst');
    end;

    [Test]
    procedure Stood_KeepsRowsUpdate()
    begin
        Observe(true, 3, 2, 'KeepsRowsUpdate');
    end;

    [Test]
    procedure Moved_KeepsRowsUpdate()
    begin
        Observe(false, 3, 2, 'KeepsRowsUpdate');
    end;

    [Test]
    procedure Stood_AddsRow()
    begin
        Observe(true, 3, 2, 'AddsRow');
    end;

    [Test]
    procedure Stood_RefillTwice()
    begin
        Observe(true, 3, 2, 'RefillTwice');
    end;

    [Test]
    procedure Stood_RefillVariable()
    begin
        Observe(true, 3, 2, 'RefillVariable');
    end;

    [Test]
    procedure Stood_RefillOther()
    begin
        Observe(true, 3, 2, 'RefillOther');
    end;

    [Test]
    procedure First_EmptyBody()
    begin
        Observe(true, 3, 1, 'EmptyBody');
    end;

    [Test]
    procedure First_Refill5()
    begin
        Observe(true, 3, 1, 'Refill5');
    end;

    [Test]
    procedure Third_OneLog()
    begin
        Observe(true, 3, 3, 'OneLog');
    end;

    [Test]
    procedure Third_Refill3()
    begin
        Observe(true, 3, 3, 'Refill3');
    end;

    [Test]
    procedure Third_Refill2()
    begin
        Observe(true, 3, 3, 'Refill2');
    end;

    [Test]
    procedure ThirdOfFive_OneLog()
    begin
        Observe(true, 5, 3, 'OneLog');
    end;

    [Test]
    procedure ThirdOfFive_Refill5()
    begin
        Observe(true, 5, 3, 'Refill5');
    end;

    [Test]
    procedure SecondOfTwentyFive_OneLog()
    begin
        Observe(true, 25, 2, 'OneLog');
    end;

    [Test]
    procedure TwentySecondOfTwentyFive_OneLog()
    begin
        Observe(true, 25, 22, 'OneLog');
    end;

    [Test]
    [HandlerFunctions('OnConfirm')]
    procedure Stood_AsksConfirm()
    begin
        Observe(true, 3, 2, 'AsksConfirm');
    end;

    [Test]
    [HandlerFunctions('OnOtherModal')]
    procedure Stood_RunsModal()
    begin
        Observe(true, 3, 2, 'RunsModal');
    end;

    [Test]
    [HandlerFunctions('OnOther')]
    procedure Stood_RunsPage()
    begin
        Observe(true, 3, 2, 'RunsPage');
    end;

    [Test]
    procedure Stood_Commits()
    begin
        Observe(true, 3, 2, 'Commits');
    end;

    [Test]
    procedure Stood_ModifiesHead()
    begin
        Observe(true, 3, 2, 'ModifiesHead');
    end;

    [Test]
    procedure Stood_DeletesHead()
    begin
        Observe(true, 3, 2, 'DeletesHead');
    end;

    [Test]
    procedure Stood_MovesHost()
    begin
        Observe(true, 3, 2, 'MovesHost');
    end;

    [Test]
    procedure Stood_UpdatesHostSave()
    begin
        Observe(true, 3, 2, 'UpdatesHostSave');
    end;

    [Test]
    procedure Stood_SavesHost()
    begin
        Observe(true, 3, 2, 'SavesHost');
    end;

    [Test]
    procedure Stood_ClosesHost()
    begin
        Observe(true, 3, 2, 'ClosesHost');
    end;

    [Test]
    procedure Stood_Refill3UpdateTwice()
    begin
        Observe(true, 3, 2, 'Refill3UpdateTwice');
    end;

    [Test]
    procedure Stood_Refill3OnTwoUpdate()
    begin
        Observe(true, 3, 2, 'Refill3OnTwoUpdate');
    end;

    [Test]
    procedure Stood_Refill3OnTwoUpdateSave()
    begin
        Observe(true, 3, 2, 'Refill3OnTwoUpdateSave');
    end;

    [Test]
    procedure Stood_Refill3OnLastUpdate()
    begin
        Observe(true, 3, 2, 'Refill3OnLastUpdate');
    end;

    [Test]
    procedure Stood_Refill1Update()
    begin
        Observe(true, 3, 2, 'Refill1Update');
    end;

    [Test]
    procedure Stood_Refill25()
    begin
        Observe(true, 3, 2, 'Refill25');
    end;

    [Test]
    procedure Stood_RefillFiltered()
    begin
        Observe(true, 3, 2, 'RefillFiltered');
    end;

    [Test]
    procedure Stood_RefillDescending()
    begin
        Observe(true, 3, 2, 'RefillDescending');
    end;

    [Test]
    procedure TwentiethOfTwenty_OneLog()
    begin
        Observe(true, 20, 20, 'OneLog');
    end;

    [Test]
    procedure TenthOfTwenty_Refill25()
    begin
        Observe(true, 20, 10, 'Refill25');
    end;

    [Test]
    procedure ThirdOfTwentyFive_OneLog()
    begin
        Observe(true, 25, 3, 'OneLog');
    end;

    [Test]
    procedure TenthOfTwentyFive_OneLog()
    begin
        Observe(true, 25, 10, 'OneLog');
    end;

    [Test]
    procedure Stood_OneLogTwice()
    begin
        Observe(true, 3, 2, 'OneLogTwice');
    end;

    [Test]
    procedure Stood_Refill3ThenOneLog()
    begin
        Observe(true, 3, 2, 'Refill3ThenOneLog');
    end;

    [Test]
    procedure Stood_OneLogThenNext()
    begin
        Observe(true, 3, 2, 'OneLogThenNext');
    end;

    [Test]
    procedure Stood_OneLogThenSet()
    begin
        Observe(true, 3, 2, 'OneLogThenSet');
    end;

    // Stood: the part stands on row Row before the change; else it moves there after it. Rows: the rows of the part until the
    // action. The error holds what ran in each step.
    local procedure Observe(Stood: Boolean; Rows: Integer; Row: Integer; Body: Text)
    var
        Head: Record "PAG HA Head";
        Card: TestPage "PAG HA Card";
    begin
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Commit();
        Trace := '';
        if Log.Take() <> '' then;
        Log.Plan(Rows, 1, false, 1);
        Card.OpenEdit();
        Note('open');
        if Stood then
            MoveTo(Card, Row);
        Note('before');
        Card.Factor.SetValue(2);
        Note('set');
        if not Stood then
            MoveTo(Card, Row);
        Note('moved');
        Act(Card, Body);
        Note('act');
        if not TryRead(Card) then
            Trace += 'ERROR ' + GetLastErrorText();
        Note('after');
        if not TryClose(Card) then
            Trace += 'ERROR ' + GetLastErrorText();
        Note('close');
        Error('GOT<%1>', Trace);
    end;

    [TryFunction]
    local procedure TryRead(var Card: TestPage "PAG HA Card")
    begin
        Trace += Card.Lines."Line No.".Value() + ':' + Card.Lines.Figure.Value();
    end;

    [TryFunction]
    local procedure TryClose(var Card: TestPage "PAG HA Card")
    begin
        Card.Close();
    end;

    local procedure MoveTo(var Card: TestPage "PAG HA Card"; Row: Integer)
    var
        i: Integer;
    begin
        for i := 2 to Row do
            Card.Lines.Next();
        Trace += Card.Lines."Line No.".Value();
    end;

    local procedure Act(var Card: TestPage "PAG HA Card"; Body: Text)
    begin
        case Body of
            'EmptyBody':
                Card.EmptyBody.Invoke();
            'OneLog':
                Card.OneLog.Invoke();
            'DoesNothing':
                Card.DoesNothing.Invoke();
            'Counts':
                Card.Counts.Invoke();
            'ReadsTable':
                Card.ReadsTable.Invoke();
            'WritesTable':
                Card.WritesTable.Invoke();
            'Fails':
                asserterror Card.Fails.Invoke();
            'ShowsMessage':
                Card.ShowsMessage.Invoke();
            'SetsVariable':
                Card.SetsVariable.Invoke();
            'UpdatesHost':
                Card.UpdatesHost.Invoke();
            'Refill3':
                Card.Refill3.Invoke();
            'Refill5':
                Card.Refill5.Invoke();
            'Refill2':
                Card.Refill2.Invoke();
            'Refill1':
                Card.Refill1.Invoke();
            'Refill0':
                Card.Refill0.Invoke();
            'Refill3Update':
                Card.Refill3Update.Invoke();
            'Refill3UpdateSave':
                Card.Refill3UpdateSave.Invoke();
            'Refill5Update':
                Card.Refill5Update.Invoke();
            'Refill3OnTwo':
                Card.Refill3OnTwo.Invoke();
            'Refill3OnLast':
                Card.Refill3OnLast.Invoke();
            'KeepsRows':
                Card.KeepsRows.Invoke();
            'KeepsRowsOnFirst':
                Card.KeepsRowsOnFirst.Invoke();
            'KeepsRowsUpdate':
                Card.KeepsRowsUpdate.Invoke();
            'AddsRow':
                Card.AddsRow.Invoke();
            'RefillTwice':
                Card.RefillTwice.Invoke();
            'RefillVariable':
                Card.RefillVariable.Invoke();
            'RefillOther':
                Card.RefillOther.Invoke();
            'AsksConfirm':
                Card.AsksConfirm.Invoke();
            'RunsModal':
                Card.RunsModal.Invoke();
            'RunsPage':
                Card.RunsPage.Invoke();
            'Commits':
                Card.Commits.Invoke();
            'ModifiesHead':
                Card.ModifiesHead.Invoke();
            'DeletesHead':
                Card.DeletesHead.Invoke();
            'MovesHost':
                Card.MovesHost.Invoke();
            'UpdatesHostSave':
                Card.UpdatesHostSave.Invoke();
            'SavesHost':
                Card.SavesHost.Invoke();
            'ClosesHost':
                Card.ClosesHost.Invoke();
            'Refill3UpdateTwice':
                Card.Refill3UpdateTwice.Invoke();
            'Refill3OnTwoUpdate':
                Card.Refill3OnTwoUpdate.Invoke();
            'Refill3OnTwoUpdateSave':
                Card.Refill3OnTwoUpdateSave.Invoke();
            'Refill3OnLastUpdate':
                Card.Refill3OnLastUpdate.Invoke();
            'Refill1Update':
                Card.Refill1Update.Invoke();
            'Refill25':
                Card.Refill25.Invoke();
            'RefillFiltered':
                Card.RefillFiltered.Invoke();
            'RefillDescending':
                Card.RefillDescending.Invoke();
            'OneLogTwice':
                ActTwice(Card, 'OneLog', 'OneLog');
            'Refill3ThenOneLog':
                ActTwice(Card, 'Refill3', 'OneLog');
            'OneLogThenNext':
                begin
                    Act(Card, 'OneLog');
                    Note('first');
                    Card.Lines.Next();
                end;
            'OneLogThenSet':
                begin
                    Act(Card, 'OneLog');
                    Note('first');
                    Log.Plan(3, 1, false, 1);
                    Card.Factor.SetValue(3);
                end;
        end;
    end;

    local procedure ActTwice(var Card: TestPage "PAG HA Card"; First: Text; Second: Text)
    begin
        Act(Card, First);
        Note('first');
        Act(Card, Second);
    end;

    local procedure Note(Step: Text)
    begin
        Trace += '|' + Step + '=' + Log.Take() + '|';
    end;

    [ConfirmHandler]
    procedure OnConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        Log.Add('C');
        Reply := true;
    end;

    [ModalPageHandler]
    procedure OnOtherModal(var Other: TestPage "PAG HA Other")
    begin
        Log.Add('P');
    end;

    [PageHandler]
    procedure OnOther(var Other: TestPage "PAG HA Other")
    begin
        Log.Add('P');
    end;

    [MessageHandler]
    procedure OnMessage(Text: Text[1024])
    begin
        Log.Add('M');
    end;
}
