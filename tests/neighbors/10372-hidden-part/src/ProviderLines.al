// Asks beside a Provider-linked part from a subform on a later line, from a control's OnValidate and OnDrillDown (the
// "HPB Tests" cells of corpus PR 3132), and the shapes that stay refused.
table 50920 "HPL Line"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 50920 "HPL Subform"
{
    PageType = ListPart;
    SourceTable = "HPL Line";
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

page 50921 "HPL Msg"
{
    PageType = CardPart;
    layout
    {
        area(Content)
        {
            field(Msg; MessageText) { ApplicationArea = All; }
        }
    }

    procedure Ask()
    begin
        MessageText := 'asked';
        CurrPage.Update(false);
    end;

    var
        MessageText: Text;
}

page 50922 "HPL Host"
{
    PageType = Card;
    SourceTable = "HPL Line";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            field(Toggle; ToggleText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    CurrPage.Card.Page.Ask();
                end;
            }
            field(ThenHost; ThenHostText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    CurrPage.Card.Page.Ask();
                    CurrPage.Update(false);
                end;
            }
            field(Note; Rec.Note)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    CurrPage.Card.Page.Ask();
                end;
            }
            field(Drill; ToggleText)
            {
                ApplicationArea = All;
                Editable = false;
                trigger OnDrillDown()
                begin
                    CurrPage.Card.Page.Ask();
                end;
            }
            part(Lines; "HPL Subform")
            {
                ApplicationArea = All;
                SubPageLink = Note = field(Note);
            }
            part(Detail; "HPL Subform")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "No." = field("No.");
            }
            part(Card; "HPL Msg")
            {
                ApplicationArea = All;
                Visible = ShowCard;
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Ask)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Card.Page.Ask();
                end;
            }
        }
    }

    var
        ToggleText: Text;
        ThenHostText: Text;
        ShowCard: Boolean;
}

page 50923 "HPL Plain Host"
{
    PageType = Card;
    SourceTable = "HPL Line";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            field(Toggle; ToggleText)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    CurrPage.Card.Page.Ask();
                end;
            }
            part(Card; "HPL Msg")
            {
                ApplicationArea = All;
                Visible = ShowCard;
            }
        }
    }

    var
        ToggleText: Text;
        ShowCard: Boolean;
}

codeunit 50920 "HPL Lines Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Line: Record "HPL Line";
        i: Integer;
    begin
        Line.DeleteAll();
        for i := 1 to 3 do begin
            Line."No." := i;
            Line.Insert();
        end;
    end;

    local procedure ExpectLine(var Host: TestPage "HPL Host"; Expected: Integer)
    begin
        if Host.Lines.No.AsInteger() <> Expected then
            Error('The subform is on line %1, not %2', Host.Lines.No.AsInteger(), Expected);
        if Host.Detail.No.AsInteger() <> Expected then
            Error('The linked part shows %1, not %2', Host.Detail.No.AsInteger(), Expected);
    end;

    local procedure OnSecondLine(var Host: TestPage "HPL Host")
    begin
        Seed();
        Host.OpenEdit();
        Host.Lines.Next();
        ExpectLine(Host, 2);
    end;

    // First in the codeunit: main runs it cleanly, so no refused test of main comes before it.
    [Test]
    procedure DrillDownKeepsLaterLine()
    var
        Host: TestPage "HPL Host";
    begin
        OnSecondLine(Host);
        Host.Drill.Drilldown();
        ExpectLine(Host, 2);
    end;

    [Test]
    procedure ActionKeepsLaterLine()
    var
        Host: TestPage "HPL Host";
    begin
        OnSecondLine(Host);
        Host.Ask.Invoke();
        ExpectLine(Host, 2);
    end;

    [Test]
    procedure ValidateKeepsLaterLine()
    var
        Host: TestPage "HPL Host";
    begin
        OnSecondLine(Host);
        Host.Toggle.SetValue('x');
        ExpectLine(Host, 2);
    end;

    [Test]
    procedure ValidateOpenView()
    var
        Host: TestPage "HPL Host";
    begin
        Seed();
        Host.OpenView();
        Host.Toggle.SetValue('x');
        ExpectLine(Host, 1);
    end;

    [Test]
    procedure ValidateThenHostUpdateKept()
    var
        Host: TestPage "HPL Host";
    begin
        OnSecondLine(Host);
        Host.ThenHost.SetValue('x');
    end;

    [Test]
    procedure ValidateRecFieldKept()
    var
        Host: TestPage "HPL Host";
    begin
        OnSecondLine(Host);
        Host.Note.SetValue('x');
    end;

    [Test]
    procedure ValidateWithoutProviderKept()
    var
        Host: TestPage "HPL Plain Host";
    begin
        Seed();
        Host.OpenEdit();
        Host.Toggle.SetValue('x');
    end;

    [Test]
    procedure TrappedBesideProviderKept()
    var
        Line: Record "HPL Line";
        Host: TestPage "HPL Host";
    begin
        Seed();
        Line.Get(1);
        Host.Trap();
        Page.Run(Page::"HPL Host", Line);
        Host.Ask.Invoke();
    end;
}
