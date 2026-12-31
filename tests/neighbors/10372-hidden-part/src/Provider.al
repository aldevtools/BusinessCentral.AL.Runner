// A part linked through Provider beside the hidden part that asks (the "HPV Tests" cells of corpus PR 3086).
table 50910 "HPU Line"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 50910 "HPU Subform"
{
    PageType = ListPart;
    SourceTable = "HPU Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

page 50911 "HPU Detail"
{
    PageType = ListPart;
    SourceTable = "HPU Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

page 50912 "HPU Provider Host"
{
    PageType = Card;
    SourceTable = "HPU Line";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(Lines; "HPU Subform")
            {
                ApplicationArea = All;
                Visible = ShowLines;
            }
            part(Detail; "HPU Detail")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "No." = field("No.");
                Visible = ShowDetail;
            }
            part(Card; "HPU Provider Msg")
            {
                ApplicationArea = All;
                Visible = ShowCard;
            }
            part(Linked; "HPU Provider Msg")
            {
                ApplicationArea = All;
                Provider = Lines;
                Visible = ShowCard;
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(AskFalse)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Card.Page.Ask(false);
                end;
            }
            action(AskTrue)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Card.Page.Ask(true);
                end;
            }
            action(LinkedAsks)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Linked.Page.Ask(false);
                end;
            }
            action(HideDetail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    ShowDetail := false;
                end;
            }
            action(HideLines)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    ShowLines := false;
                end;
            }
        }
    }
    trigger OnInit()
    begin
        ShowLines := true;
        ShowDetail := true;
    end;

    var
        ShowLines: Boolean;
        ShowDetail: Boolean;
        ShowCard: Boolean;
}

page 50913 "HPU Provider Msg"
{
    PageType = CardPart;
    layout
    {
        area(Content)
        {
            field(Msg; MessageText) { ApplicationArea = All; }
        }
    }

    procedure Ask(Save: Boolean)
    begin
        MessageText := 'asked';
        CurrPage.Update(Save);
    end;

    var
        MessageText: Text;
}

codeunit 50910 "HPU Provider Tests"
{
    Subtype = Test;

    local procedure Open(var Host: TestPage "HPU Provider Host"; View: Boolean)
    var
        Line: Record "HPU Line";
        PartLog: Codeunit "HPU Part Log";
    begin
        Line.DeleteAll();
        Line."No." := 1;
        Line.Insert();
        PartLog.Clear();
        if View then
            Host.OpenView()
        else
            Host.OpenEdit();
    end;

    local procedure Check(var Host: TestPage "HPU Provider Host")
    begin
        if Host.No.AsInteger() <> 1 then
            Error('The host left its row');
        Host.Close();
    end;

    [Test]
    procedure ProviderShownFalse()
    var
        Host: TestPage "HPU Provider Host";
    begin
        Open(Host, false);
        Host.AskFalse.Invoke();
        Check(Host);
    end;

    [Test]
    procedure ProviderShownTrueView()
    var
        Host: TestPage "HPU Provider Host";
    begin
        Open(Host, true);
        Host.AskTrue.Invoke();
        Check(Host);
    end;

    [Test]
    procedure ProviderDetailHidden()
    var
        Host: TestPage "HPU Provider Host";
    begin
        Open(Host, false);
        Host.HideDetail.Invoke();
        Host.AskFalse.Invoke();
        Check(Host);
    end;

    [Test]
    procedure ProviderSubformHidden()
    var
        Host: TestPage "HPU Provider Host";
    begin
        Open(Host, false);
        Host.HideLines.Invoke();
        Host.AskFalse.Invoke();
        Check(Host);
    end;

    [Test]
    procedure ProviderLinkedAskerKept()
    var
        Host: TestPage "HPU Provider Host";
    begin
        Open(Host, false);
        Host.LinkedAsks.Invoke();
        Check(Host);
    end;
}
