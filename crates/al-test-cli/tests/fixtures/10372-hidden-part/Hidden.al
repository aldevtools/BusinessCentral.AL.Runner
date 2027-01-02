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

page 50902 "HPU Lines"
{
    PageType = ListPart;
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
            field(ShowCtl; ShowPart) { ApplicationArea = All; }
            repeater(Rows)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
            }
            group(HiddenGroup)
            {
                Visible = ShowPart;
                part(Grouped; "HPU Msg") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Part; "HPU Msg")
            {
                ApplicationArea = All;
                Visible = ShowPart;
            }
            part(Second; "HPU Msg")
            {
                ApplicationArea = All;
                Visible = ShowPart;
            }
            part(Literal; "HPU Msg")
            {
                ApplicationArea = All;
                Visible = false;
            }
            part(Lines; "HPU Lines")
            {
                ApplicationArea = All;
                Visible = ShowPart;
            }
            part(ByProcedure; "HPU Msg")
            {
                ApplicationArea = All;
                Visible = Wanted;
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
            action(AskLiteral)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Literal.Page.SetMessage('asked');
                end;
            }
            action(AskGrouped)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Grouped.Page.SetMessage('asked');
                end;
            }
            action(AskLines)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Lines.Page.SetMessage('asked');
                end;
            }
            action(AskTwo)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Part.Page.SetMessage('asked');
                    CurrPage.Second.Page.SetMessage('asked');
                end;
            }
            action(AskByProcedure)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.ByProcedure.Page.SetMessage('asked');
                end;
            }
            action(ShowHideAsk)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    ShowPart := true;
                    ShowPart := false;
                    CurrPage.Part.Page.SetMessage('asked');
                end;
            }
            action(AskShowHide)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Part.Page.SetMessage('asked');
                    ShowPart := true;
                    ShowPart := false;
                end;
            }
            action(AskFromTrigger)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    AskArmed := true;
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

    trigger OnAfterGetCurrRecord()
    begin
        if AskArmed then begin
            AskArmed := false;
            CurrPage.Part.Page.SetMessage('asked');
        end;
    end;

    local procedure Wanted(): Boolean
    begin
        exit(ShowPart);
    end;

    var
        ShowPart: Boolean;
        AskArmed: Boolean;
}

page 50903 "HPU Document"
{
    PageType = Document;
    SourceTable = "HPU Row";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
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
        }
    }

    var
        ShowPart: Boolean;
}

page 50904 "HPU Worksheet"
{
    PageType = Worksheet;
    SourceTable = "HPU Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
            }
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
        Row."No." := 2;
        Row.Insert();
    end;

    local procedure OpenList(var Host: TestPage "HPU List")
    begin
        Seed();
        Host.OpenView();
    end;

    [Test]
    procedure Served()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.Ask.Invoke();
    end;

    [Test]
    procedure SetValueShowHide()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.ShowCtl.SetValue(true);
        Host.ShowCtl.SetValue(false);
        Host.Ask.Invoke();
    end;

    [Test]
    procedure VisibleAtAsk()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.ShowCtl.SetValue(true);
        Host.Ask.Invoke();
    end;

    [Test]
    procedure ShowHideInsideBeforeAsk()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.ShowHideAsk.Invoke();
    end;

    [Test]
    procedure ShowHideInsideAfterAsk()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.AskShowHide.Invoke();
    end;

    [Test]
    procedure ShownBefore()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.Show.Invoke();
        Host.Hide.Invoke();
        Host.Ask.Invoke();
    end;

    [Test]
    procedure ShownInsideTheAction()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.AskThenShow.Invoke();
    end;

    [Test]
    procedure LiteralFalse()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.AskLiteral.Invoke();
    end;

    [Test]
    procedure HiddenGroup()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.AskGrouped.Invoke();
    end;

    [Test]
    procedure ListPartAsks()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.AskLines.Invoke();
    end;

    [Test]
    procedure TwoParts()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.AskTwo.Invoke();
    end;

    [Test]
    procedure FromRowTrigger()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.AskFromTrigger.Invoke();
    end;

    [Test]
    procedure VisibleByProcedure()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
        Host.AskByProcedure.Invoke();
    end;

    [Test]
    procedure DocumentHost()
    var
        Host: TestPage "HPU Document";
    begin
        Seed();
        Host.OpenView();
        Host.Ask.Invoke();
    end;

    [Test]
    procedure WorksheetHost()
    var
        Host: TestPage "HPU Worksheet";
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
        OpenList(Host);
        Host.AskThenUpdate.Invoke();
    end;

    [Test]
    procedure HostUpdateBefore()
    var
        Host: TestPage "HPU List";
    begin
        OpenList(Host);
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
