// Round 2 neighbors: a part that is visible at open, hidden by the action that asks (cells C101, C301, C302, C505, C507).
codeunit 50905 "HPU Part Log"
{
    SingleInstance = true;

    var
        Runs: Integer;

    procedure Add()
    begin
        Runs += 1;
    end;

    procedure Clear()
    begin
        Runs := 0;
    end;

    procedure Count(): Integer
    begin
        exit(Runs);
    end;
}

page 50905 "HPU Traced"
{
    PageType = CardPart;

    layout
    {
        area(Content)
        {
            field(Msg; MessageText) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        PartLog: Codeunit "HPU Part Log";
    begin
        PartLog.Add();
    end;

    procedure Ask(Save: Boolean)
    begin
        CurrPage.Update(Save);
    end;

    var
        MessageText: Text;
}

page 50906 "HPU Shown"
{
    PageType = List;
    SourceTable = "HPU Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Card; "HPU Traced")
            {
                ApplicationArea = All;
                Visible = ShowPart;
            }
            part(Lines; "HPU Lines")
            {
                ApplicationArea = All;
                Visible = ShowPart;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HideAsk)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowPart := false;
                    CurrPage.Card.Page.Ask(false);
                end;
            }
            action(HideAskTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowPart := false;
                    CurrPage.Card.Page.Ask(true);
                end;
            }
            action(HideAskLines)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowPart := false;
                    CurrPage.Lines.Page.SetMessage('x');
                end;
            }
            action(SortAsk)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowPart := false;
                    Rec.SetAscending("No.", false);
                    CurrPage.Card.Page.Ask(false);
                    if Rec.GetAscending("No.") then
                        Error('The hidden ask changed the sort direction');
                end;
            }
        }
    }

    trigger OnInit()
    begin
        ShowPart := true;
    end;

    var
        ShowPart: Boolean;
}

codeunit 50906 "HPU Shown Tests"
{
    Subtype = Test;

    local procedure Open(var Host: TestPage "HPU Shown")
    var
        Row: Record "HPU Row";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Row."No." := 2;
        Row.Insert();
        Host.OpenView();
    end;

    local procedure NextRunsNoPartTrigger(var Host: TestPage "HPU Shown")
    var
        PartLog: Codeunit "HPU Part Log";
    begin
        PartLog.Clear();
        Host.Next();
        if PartLog.Count() <> 0 then
            Error('The part trigger ran %1 times after Next', PartLog.Count());
    end;

    [Test]
    procedure ShownAtOpenThenNext()
    var
        Host: TestPage "HPU Shown";
    begin
        Open(Host);
        Host.HideAsk.Invoke();
        NextRunsNoPartTrigger(Host);
    end;

    [Test]
    procedure ShownAtOpenTrueThenNext()
    var
        Host: TestPage "HPU Shown";
    begin
        Open(Host);
        Host.HideAskTrue.Invoke();
        NextRunsNoPartTrigger(Host);
    end;

    [Test]
    procedure ShownAtOpenListPart()
    var
        Host: TestPage "HPU Shown";
    begin
        Open(Host);
        Host.HideAskLines.Invoke();
    end;

    [Test]
    procedure SortDirectionKept()
    var
        Host: TestPage "HPU Shown";
    begin
        Open(Host);
        Host.SortAsk.Invoke();
    end;
}
