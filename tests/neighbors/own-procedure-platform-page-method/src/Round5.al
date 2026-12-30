// Review round 5: the routes next to the measured ones. Only the closed MarkedOnly view (cell MkO) and the extension call
// without parentheses (cell A4N) are measured; every other test keeps main's answer.

page 50140 "NB12339 Marked List"
{
    PageType = List;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;

    layout { area(Content) { repeater(R) { field(PK; Rec.PK) { ApplicationArea = All; } } } }
}

page 50141 "NB12339 Row Lines"
{
    PageType = ListPart;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;

    layout { area(Content) { repeater(R) { field(PK; Rec.PK) { ApplicationArea = All; } } } }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Activate(true);
    end;
}

page 50142 "NB12339 Row Host"
{
    PageType = Card;
    ApplicationArea = All;

    layout { area(Content) { part(Lines; "NB12339 Row Lines") { ApplicationArea = All; } } }
}

page 50143 "NB12339 Row Card"
{
    PageType = Card;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;

    layout { area(Content) { field(PK; Rec.PK) { ApplicationArea = All; } } }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Activate();
    end;
}

page 50144 "NB12339 Run Card"
{
    PageType = Card;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;

    layout { area(Content) { field(PK; Rec.PK) { ApplicationArea = All; } } }

    actions
    {
        area(Processing)
        {
            action(SetTable)
            {
                ApplicationArea = All;
                RunObject = codeunit "NB12339 Set Table";
            }
            action(Selection)
            {
                ApplicationArea = All;
                RunObject = codeunit "NB12339 Selection";
            }
        }
    }
}

page 50145 "NB12339 Extended Card"
{
    PageType = Card;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;
}

pageextension 50145 "NB12339 Extended Card Ext" extends "NB12339 Extended Card"
{
    actions
    {
        addlast(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Activate;
                end;
            }
        }
    }

    local procedure Activate()
    begin
        Error('the own procedure ran');
    end;
}

codeunit 50141 "NB12339 Set Table"
{
    trigger OnRun()
    var
        Other: Record "NB12339 Open Other";
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NB12339 Open Row");
        Ref.SetTable(Other);
    end;
}

codeunit 50142 "NB12339 Selection"
{
    trigger OnRun()
    var
        Other: Record "NB12339 Open Other";
        List: Page "NB12339 Marked List";
    begin
        List.SetSelectionFilter(Other);
    end;
}

codeunit 50140 "NB12339 Round 5 Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "NB12339 Open Row";
    begin
        Row.DeleteAll();
        Row.PK := 1;
        Row.Insert();
        Commit();
    end;

    local procedure RunMarked(var List: Page "NB12339 Marked List")
    var
        Row: Record "NB12339 Open Row";
    begin
        Seed();
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        List.SetTableView(Row);
        List.LookupMode(true);
        if List.RunModal() = Action::OK then;
    end;

    [Test]
    [HandlerFunctions('ChooseOk')]
    procedure SelectionOfTheSameTableAfterAMarkedOnlyLookupOk()
    var
        Row: Record "NB12339 Open Row";
        List: Page "NB12339 Marked List";
    begin
        RunMarked(List);
        List.SetSelectionFilter(Row);
        Error('%1 # %2', Row.GetFilters(), Row.Count());
    end;

    [Test]
    procedure ActivateInOnOpenPageOfATrappedPageRun()
    var
        Card: TestPage "NB12339 Open Card";
    begin
        Seed();
        Card.Trap();
        Page.Run(Page::"NB12339 Open Card");
        Card.Close();
    end;

    [Test]
    procedure ActivateRefreshInTheRowTriggerOfAHostedPart()
    var
        Host: TestPage "NB12339 Row Host";
    begin
        Seed();
        Host.OpenView();
        Host.Lines.First();
    end;

    [Test]
    procedure ActivateInTheRowTriggerOfACard()
    var
        Card: TestPage "NB12339 Row Card";
    begin
        Seed();
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure SetTableViewMismatchInAnActionOnANewRow()
    var
        Card: TestPage "NB12339 Filter Code";
    begin
        Seed();
        Card.OpenNew();
        Card.Caught.Invoke();
    end;

    [Test]
    procedure SetTableViewMismatchInAnActionOnATypedNewRow()
    var
        Card: TestPage "NB12339 Filter Code";
    begin
        Seed();
        Card.OpenNew();
        Card.PK.SetValue(2);
        Card.Caught.Invoke();
    end;

    [Test]
    procedure SetTableViewMismatchInAnActionOfAnOpenEditCard()
    var
        Card: TestPage "NB12339 Filter Code";
    begin
        Seed();
        Card.OpenEdit();
        Card.Caught.Invoke();
    end;

    [Test]
    procedure RunObjectSetTableMismatchCode()
    var
        Card: TestPage "NB12339 Run Card";
    begin
        Seed();
        Card.OpenView();
        asserterror Card.SetTable.Invoke();
        Error('%1 # %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure RunObjectSelectionMismatchCode()
    var
        Card: TestPage "NB12339 Run Card";
    begin
        Seed();
        Card.OpenView();
        asserterror Card.Selection.Invoke();
        Error('%1 # %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure ExtensionActivateWithoutParentheses()
    var
        Card: TestPage "NB12339 Extended Card";
    begin
        Seed();
        Card.OpenView();
        asserterror Card.Go.Invoke();
        if GetLastErrorCode() <> 'TestWrapped:MissingUIHandler' then
            Error(GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure ChooseOk(var List: TestPage "NB12339 Marked List")
    begin
        List.OK().Invoke();
    end;
}

// A codeunit of its own with the highest id: main refuses the first test, and every test run
// after a refused one carries the flag ran-after-refused-step.
codeunit 50143 "NB12339 Marked Mismatch Tests"
{
    Subtype = Test;

    local procedure RunMarked(var List: Page "NB12339 Marked List")
    var
        Row: Record "NB12339 Open Row";
    begin
        Row.DeleteAll();
        Row.PK := 1;
        Row.Insert();
        Commit();
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        List.SetTableView(Row);
        List.LookupMode(true);
        if List.RunModal() = Action::OK then;
    end;

    [Test]
    [HandlerFunctions('ChooseOk')]
    procedure SelectionMismatchAfterAMarkedOnlyLookupOk()
    var
        Other: Record "NB12339 Open Other";
        List: Page "NB12339 Marked List";
    begin
        RunMarked(List);
        asserterror List.SetSelectionFilter(Other);
        Error('%1 # %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    [HandlerFunctions('ChooseCancel')]
    procedure SelectionMismatchAfterAMarkedOnlyLookupCancel()
    var
        Other: Record "NB12339 Open Other";
        List: Page "NB12339 Marked List";
    begin
        RunMarked(List);
        asserterror List.SetSelectionFilter(Other);
        Error('%1 # %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [ModalPageHandler]
    procedure ChooseOk(var List: TestPage "NB12339 Marked List")
    begin
        List.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ChooseCancel(var List: TestPage "NB12339 Marked List")
    begin
        List.Cancel().Invoke();
    end;
}
