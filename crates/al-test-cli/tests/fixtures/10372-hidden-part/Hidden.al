table 50900 "HPU Row"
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

page 50900 "HPU Msg"
{
    PageType = CardPart;
    layout
    {
        area(Content)
        {
            field(Msg; MessageText) { ApplicationArea = All; }
        }
    }

    procedure SetMessage(New: Text)
    begin
        MessageText := New;
        CurrPage.Update(false);
    end;

    var
        MessageText: Text;
}

page 50901 "HPU List"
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
            part(Part; "HPU Msg")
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
            action(Ask)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Part.Page.SetMessage('asked');
                end;
            }
            action(AskThenUpdate)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Part.Page.SetMessage('asked');
                    CurrPage.Update(false);
                end;
            }
            action(UpdateThenAsk)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                    CurrPage.Part.Page.SetMessage('asked');
                end;
            }
            action(AskThenSave)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Part.Page.SetMessage('asked');
                    CurrPage.SaveRecord();
                end;
            }
            action(AskThenShow)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Part.Page.SetMessage('asked');
                    ShowPart := true;
                end;
            }
            action(Show)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    ShowPart := true;
                end;
            }
            action(Hide)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    ShowPart := false;
                end;
            }
        }
    }

    var
        ShowPart: Boolean;
}

codeunit 50900 "HPU Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "HPU Row";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
    end;

    [Test]
    procedure Served()
    var
        Host: TestPage "HPU List";
    begin
        Seed();
        Host.OpenView();
        Host.Ask.Invoke();
    end;

    [Test]
    procedure HostUpdateAfter()
    var
        Host: TestPage "HPU List";
    begin
        Seed();
        Host.OpenView();
        Host.AskThenUpdate.Invoke();
    end;

    [Test]
    procedure HostUpdateBefore()
    var
        Host: TestPage "HPU List";
    begin
        Seed();
        Host.OpenView();
        Host.UpdateThenAsk.Invoke();
    end;

    [Test]
    procedure HostSaveAfter()
    var
        Host: TestPage "HPU List";
    begin
        Seed();
        Host.OpenEdit();
        Host.AskThenSave.Invoke();
    end;

    [Test]
    procedure ShownInsideTheAction()
    var
        Host: TestPage "HPU List";
    begin
        Seed();
        Host.OpenView();
        Host.AskThenShow.Invoke();
    end;

    [Test]
    procedure ShownBefore()
    var
        Host: TestPage "HPU List";
    begin
        Seed();
        Host.OpenView();
        Host.Show.Invoke();
        Host.Hide.Invoke();
        Host.Ask.Invoke();
    end;

    [Test]
    procedure OpenNewHost()
    var
        Host: TestPage "HPU List";
    begin
        Seed();
        Host.OpenNew();
        Host.Ask.Invoke();
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure ModalHost()
    begin
        Seed();
        Page.RunModal(Page::"HPU List");
    end;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "HPU List")
    begin
        Host.Ask.Invoke();
    end;
}
