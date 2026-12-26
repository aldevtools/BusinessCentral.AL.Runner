page 61010 "RAC Deletes List"
{
    PageType = List;
    SourceTable = "RAC Row";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } field(Grp; Rec.Grp) { } } } }
    actions { area(Processing) { action(DelRow) { trigger OnAction() begin Rec.Delete(); end; } } }
}

page 61011 "RAC Deletes Card"
{
    PageType = Card;
    SourceTable = "RAC Row";
    layout { area(Content) { field("Code"; Rec."Code") { } field(Grp; Rec.Grp) { } } }
    actions { area(Processing) { action(DelRow) { trigger OnAction() begin Rec.Delete(); end; } } }
}

// An action deletes the only row of a Page variable in lookup mode (BC: cells L_VV1_ActDel_* and C_VV1_ActDel_No of corpus PR 2804).
codeunit 61010 "RAC Deleted Row"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "RAC Data";

    // Before any run main refuses, so that neither binary flags it for test order.
    [Test]
    [HandlerFunctions('DeletesOnCard')]
    procedure Card_CodeIsBlankAsBefore()
    var
        R: Record "RAC Row";
        P: Page "RAC Deletes Card";
    begin
        Data.Rows(R, 'A');
        P.SetTableView(R);
        P.LookupMode(true);
        if P.RunModal() = Action::LookupOK then
            Error('OBS LookupOK');
        P.GetRecord(R);
        Error('OBS %1.', R."Code");
    end;

    [Test]
    [HandlerFunctions('DeletesOnList')]
    procedure List_AnswersWhereItWasRefused()
    var
        R: Record "RAC Row";
        P: Page "RAC Deletes List";
    begin
        Data.Rows(R, 'A');
        P.SetTableView(R);
        P.LookupMode(true);
        Error('OBS %1', P.RunModal());
    end;

    [Test]
    [HandlerFunctions('DeletesOnCard')]
    procedure Card_TakesTheFilterValue()
    var
        R: Record "RAC Row";
        P: Page "RAC Deletes Card";
    begin
        Data.Rows(R, 'A');
        P.SetTableView(R);
        P.LookupMode(true);
        if P.RunModal() = Action::LookupOK then
            Error('OBS LookupOK');
        P.GetRecord(R);
        Error('OBS %1', R.Grp);
    end;

    [ModalPageHandler]
    procedure DeletesOnList(var P: TestPage "RAC Deletes List")
    begin
        P.DelRow.Invoke();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure DeletesOnCard(var P: TestPage "RAC Deletes Card")
    begin
        P.DelRow.Invoke();
    end;
}
