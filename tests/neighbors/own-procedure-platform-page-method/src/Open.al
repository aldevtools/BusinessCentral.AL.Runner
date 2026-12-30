// Review round 4: Activate in OnOpenPage, Activate(true) beside row triggers on a hosted part, a `local` own
// SetSelectionFilter seen from another object, and the code of the SetTableView mismatch.

table 50130 "NB12339 Open Row"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { } }
}

table 50131 "NB12339 Open Other"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { } }
}

page 50130 "NB12339 Open Card"
{
    PageType = Card;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;

    layout { area(Content) { field(PK; Rec.PK) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    begin
        CurrPage.Activate(true);
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 50131 "NB12339 Init Card"
{
    PageType = Card;
    ApplicationArea = All;

    trigger OnInit()
    begin
        CurrPage.Activate();
    end;
}

page 50132 "NB12339 Local Selection"
{
    PageType = List;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;

    layout { area(Content) { repeater(R) { field(PK; Rec.PK) { ApplicationArea = All; } } } }

    local procedure SetSelectionFilter(var R: Record "NB12339 Open Row")
    begin
        Error('the own procedure ran');
    end;
}

page 50133 "NB12339 Trigger Lines"
{
    PageType = ListPart;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;

    layout { area(Content) { repeater(R) { field(PK; Rec.PK) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Activate(true);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 50134 "NB12339 Trigger Host"
{
    PageType = Card;
    ApplicationArea = All;

    layout { area(Content) { part(Lines; "NB12339 Trigger Lines") { ApplicationArea = All; } } }
}

page 50135 "NB12339 Filter Code"
{
    PageType = Card;
    SourceTable = "NB12339 Open Row";
    ApplicationArea = All;

    layout { area(Content) { field(PK; Rec.PK) { ApplicationArea = All; } } }

    actions
    {
        area(Processing)
        {
            action(Caught)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Other: Record "NB12339 Open Other";
                begin
                    asserterror CurrPage.SetTableView(Other);
                    if GetLastErrorCode() <> 'DB:Ok' then
                        Error(GetLastErrorCode());
                end;
            }
            action(Plain)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Other: Record "NB12339 Open Other";
                begin
                    CurrPage.SetTableView(Other);
                end;
            }
        }
    }
}

codeunit 50130 "NB12339 Open Tests"
{
    Subtype = Test;

    [Test]
    procedure ActivateInOnOpenPage()
    var
        Card: TestPage "NB12339 Open Card";
    begin
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure ActivateInOnInit()
    var
        Card: TestPage "NB12339 Init Card";
    begin
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure ActivateInOnOpenPageUnderRunModal()
    begin
        asserterror
        begin
            Page.RunModal(Page::"NB12339 Open Card");
            Error('returned');
        end;
    end;

    [Test]
    procedure LocalOwnSelectionSeenFromACodeunit()
    var
        Row: Record "NB12339 Open Row";
        Selection: Page "NB12339 Local Selection";
    begin
        Row.PK := 1;
        Row.Insert();
        Commit();
        Selection.SetSelectionFilter(Row);
    end;

    [Test]
    procedure ActivateRefreshOnAHostedPartWithRowTriggers()
    var
        Host: TestPage "NB12339 Trigger Host";
    begin
        Host.OpenView();
        Host.Lines.Refresh.Invoke();
    end;

    [Test]
    procedure SetTableViewMismatchCaughtInTheAction()
    var
        Row: Record "NB12339 Open Row";
        Card: TestPage "NB12339 Filter Code";
    begin
        Row.PK := 1;
        if Row.Insert() then;
        Card.OpenView();
        Card.Caught.Invoke();
    end;

    [Test]
    procedure SetTableViewAfterOpenEditThenView()
    var
        Row: Record "NB12339 Open Row";
        Card: TestPage "NB12339 Filter Code";
    begin
        Row.PK := 1;
        if Row.Insert() then;
        Card.OpenEdit();
        Card.View().Invoke();
        Card.Plain.Invoke();
    end;

    [Test]
    procedure SetTableViewAfterOpenViewEditView()
    var
        Row: Record "NB12339 Open Row";
        Card: TestPage "NB12339 Filter Code";
    begin
        Row.PK := 1;
        if Row.Insert() then;
        Card.OpenView();
        Card.Edit().Invoke();
        Card.View().Invoke();
        Card.Plain.Invoke();
    end;

    [Test]
    procedure SetTableViewAfterOpenNewThenView()
    var
        Row: Record "NB12339 Open Row";
        Card: TestPage "NB12339 Filter Code";
    begin
        Row.PK := 1;
        if Row.Insert() then;
        Card.OpenNew();
        Card.View().Invoke();
        Card.Plain.Invoke();
    end;

    [Test]
    [HandlerFunctions('RunFilterCode')]
    procedure SetTableViewInAnActionUnderPageRun()
    var
        Row: Record "NB12339 Open Row";
    begin
        Row.PK := 1;
        if Row.Insert() then;
        Page.Run(Page::"NB12339 Filter Code");
    end;

    [PageHandler]
    procedure RunFilterCode(var Card: TestPage "NB12339 Filter Code")
    begin
        Card.Plain.Invoke();
    end;
}
