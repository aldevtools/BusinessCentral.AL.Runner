table 79700 "NB PVS Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Grp; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79701 "NB PVS Other"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79700 "NB PVS Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";

    layout
    {
        area(Content)
        {
            group(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := Rec."No." + '/' + Rec.Name + ' [' + Rec.GetFilters() + ']';
    end;

    procedure Describe(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name + ' [' + Rec.GetFilters() + '] x=' + xRec."No." + ' open=' + Opened);
    end;

    procedure Constant(): Text
    begin
        exit('c');
    end;

    procedure SetName(N: Text[30])
    begin
        Rec.Name := N;
    end;

    var
        Opened: Text;
}

codeunit 79700 "NB PVS Tests"
{
    Subtype = Test;

    var
        Row: Record "NB PVS Row";
        F: Record "NB PVS Row";
        Got: Record "NB PVS Row";

    local procedure Init()
    begin
        Row.Reset();
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Name := 'first';
        Row.Grp := 1;
        Row.Insert();
        Row."No." := 'B';
        Row.Name := 'second';
        Row.Grp := 2;
        Row.Insert();
        Commit();
        Row.Reset();
        Clear(Row);
        F.Reset();
        Clear(F);
        F.SetRange(Grp, 1);
        Got.Reset();
        Clear(Got);
    end;

    local procedure Seen(T: Text)
    begin
        Error('CELL %1', T);
    end;

    local procedure Give(var Card: Page "NB PVS Card"; No: Code[20])
    begin
        Row.Get(No);
        Card.SetTableView(F);
        Card.SetRecord(Row);
    end;

    [ModalPageHandler]
    procedure CardH(var P: TestPage "NB PVS Card")
    begin
    end;

    [Test]
    procedure ViewThenRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Seen(Card.Describe());
    end;

    [Test]
    procedure ViewThenRecordThenConstant()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Seen(Card.Constant());
    end;

    [Test]
    procedure RecordThenView()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Row.Get('B');
        Card.SetRecord(Row);
        Card.SetTableView(F);
        Seen(Card.Describe());
    end;

    [Test]
    procedure RecordOnly()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Row.Get('B');
        Card.SetRecord(Row);
        Seen(Card.Describe());
    end;

    [Test]
    procedure ViewOnly()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Seen(Card.Describe());
    end;

    [Test]
    procedure RecordViewRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Row.Get('B');
        Card.SetRecord(Row);
        Give(Card, 'A');
        Seen(Card.Describe());
    end;

    [Test]
    procedure OtherTableRecord()
    var
        Card: Page "NB PVS Card";
        Other: Record "NB PVS Other";
    begin
        Init();
        Other."No." := 'X';
        Card.SetTableView(F);
        Card.SetRecord(Other);
        Seen(Card.Describe());
    end;

    [Test]
    procedure TemporaryRecord()
    var
        Card: Page "NB PVS Card";
        Temp: Record "NB PVS Row" temporary;
    begin
        Init();
        Temp."No." := 'T';
        Temp.Insert();
        Card.SetTableView(F);
        Card.SetRecord(Temp);
        Seen(Card.Describe());
    end;

    [Test]
    procedure PageProcedureWritesAfterRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.SetName('byproc');
        Seen(Card.Describe());
    end;

    [Test]
    procedure ClearedVariable()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Clear(Card);
        Seen(Card.Describe());
    end;

    [Test]
    procedure GetRecordAfterViewAndRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.GetRecord(Got);
        Seen(Got."No." + ' [' + Got.GetFilters() + ']');
    end;

    [Test]
    procedure GetRecordAfterRecordThenView()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Row.Get('B');
        Card.SetRecord(Row);
        Card.SetTableView(F);
        Card.GetRecord(Got);
        Seen(Got."No.");
    end;

    [Test]
    procedure GetRecordAfterPageWrite()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.SetName('byproc');
        Card.GetRecord(Got);
        Seen(Got."No." + '/' + Got.Name);
    end;

    [Test]
    procedure SelectionFilterAfterRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.SetSelectionFilter(Got);
        Seen(Got.GetFilters());
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure RunModalReadsOpen()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.RunModal();
        Seen(Card.Describe());
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure RunModalThenGetRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.RunModal();
        Card.GetRecord(Got);
        Seen(Got."No.");
    end;
}
