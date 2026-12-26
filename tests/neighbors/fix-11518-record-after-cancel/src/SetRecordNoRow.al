// A Page variable with SetRecord whose page shows no row. Matrix `record-after-close` (corpus PR 2804) measured this on a Card
// and a Document without OnFindRecord only: these shapes keep the answer of the rules before it.
page 61040 "RAC SetRec ListPlus"
{
    PageType = ListPlus;
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }
}

page 61041 "RAC SetRec Plain"
{
    
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }
}

page 61042 "RAC SetRec CardFind"
{
    PageType = Card;
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(false);
    end;
}

codeunit 61043 "RAC SetRecord No Row"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "RAC Data";

    [Test]
    [HandlerFunctions('CancelListPlus')]
    procedure NoRow_ListPlus()
    var
        R: Record "RAC Row";
        Got: Record "RAC Row";
        Pg: Page "RAC SetRec ListPlus";
    begin
        Data.Rows(R, 'A');
        R.Get('A');
        Pg.SetRecord(R);
        R.SetRange(Grp, 'NONE');
        Pg.SetTableView(R);
        Pg.RunModal();
        Pg.GetRecord(Got);
        Error('OBS %1', Data.Show(Got));
    end;

    [ModalPageHandler]
    procedure CancelListPlus(var P: TestPage "RAC SetRec ListPlus")
    begin
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('CancelNoPageType')]
    procedure NoRow_NoPageType()
    var
        R: Record "RAC Row";
        Got: Record "RAC Row";
        Pg: Page "RAC SetRec Plain";
    begin
        Data.Rows(R, 'A');
        R.Get('A');
        Pg.SetRecord(R);
        R.SetRange(Grp, 'NONE');
        Pg.SetTableView(R);
        Pg.RunModal();
        Pg.GetRecord(Got);
        Error('OBS %1', Data.Show(Got));
    end;

    [ModalPageHandler]
    procedure CancelNoPageType(var P: TestPage "RAC SetRec Plain")
    begin
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('CancelCardFind')]
    procedure NoRow_CardFind()
    var
        R: Record "RAC Row";
        Got: Record "RAC Row";
        Pg: Page "RAC SetRec CardFind";
    begin
        Data.Rows(R, 'A');
        R.Get('A');
        Pg.SetRecord(R);
        Pg.RunModal();
        Pg.GetRecord(Got);
        Error('OBS %1', Data.Show(Got));
    end;

    [ModalPageHandler]
    procedure CancelCardFind(var P: TestPage "RAC SetRec CardFind")
    begin
        P.Cancel().Invoke();
    end;
}
