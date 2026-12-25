table 50420 "NB GATE Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { } }
}

table 50421 "NB GATE Line"
{
    fields { field(1; Head; Code[10]) { } field(2; Quantity; Integer) { } }
    keys { key(PK; Head) { } }
}

page 50420 "NB GATE Lines"
{
    PageType = ListPart;
    SourceTable = "NB GATE Line";
    layout { area(Content) { repeater(Rows) { field(Quantity; Rec.Quantity) { ApplicationArea = All; } field(Free; FreeValue) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
    var FreeValue: Integer;
}

page 50421 "NB GATE Line Card"
{
    PageType = CardPart;
    SourceTable = "NB GATE Line";
    layout { area(Content) { field(Quantity; Rec.Quantity) { ApplicationArea = All; } field(Free; FreeValue) { ApplicationArea = All; } } }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
    var FreeValue: Integer;
}

page 50422 "NB GATE Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdShown; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Shown; }
            part(EdLate; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Late; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Shown := true; end; } } }
    trigger OnOpenPage() begin Shown := true;  end;
    trigger OnAfterGetCurrRecord()
    begin
        if Seen then
            exit;
        Seen := true;
        Shown := false;
        Late := true;
    end;
    var
        Shown: Boolean;
        Late: Boolean;
        Seen: Boolean;
}

page 50423 "NB GATE CardPart Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdShown; "NB GATE Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Shown; }
            part(EdLate; "NB GATE Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Late; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Shown := true; end; } } }
    trigger OnOpenPage() begin Shown := true;  end;
    trigger OnAfterGetCurrRecord()
    begin
        if Seen then
            exit;
        Seen := true;
        Shown := false;
        Late := true;
    end;
    var
        Shown: Boolean;
        Late: Boolean;
        Seen: Boolean;
}

page 50424 "NB GATE CodeLookup Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdShown; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Shown; }
            part(EdLate; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Late; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Shown := true; end; } } }
    trigger OnOpenPage() begin Shown := true; CurrPage.LookupMode(true); end;
    trigger OnAfterGetCurrRecord()
    begin
        if Seen then
            exit;
        Seen := true;
        Shown := false;
        Late := true;
    end;
    var
        Shown: Boolean;
        Late: Boolean;
        Seen: Boolean;
}

page 50425 "NB GATE Moved Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdShown; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Shown; }
            part(EdLate; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Late; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Shown := true; end; } } }
    trigger OnOpenPage() begin Shown := true; Rec.Next(); end;
    trigger OnAfterGetCurrRecord()
    begin
        if Seen then
            exit;
        Seen := true;
        Shown := false;
        Late := true;
    end;
    var
        Shown: Boolean;
        Late: Boolean;
        Seen: Boolean;
}

codeunit 50420 "NB GATE Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Reads: Text;

    local procedure Initialize(Heads: Integer; Lines: Boolean)
    var
        Head: Record "NB GATE Head";
        Line: Record "NB GATE Line";
        I: Integer;
    begin
        Head.DeleteAll(false);
        Line.DeleteAll(false);
        for I := 1 to Heads do begin
            Head."No." := 'H' + Format(I);
            Head.Insert(false);
            if Lines then begin
                Line.Head := Head."No.";
                Line.Quantity := I;
                Line.Insert(false);
            end;
        end;
        Reads := '';
    end;

    local procedure YN(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    local procedure Check(Want: Text)
    begin
        if Reads <> Want then
            Error('want <%1> got <%2>', Want, Reads);
    end;

    local procedure Use(var Host: TestPage "NB GATE Card")
    begin
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Free.Editable()) + YN(Host.EdLate.Free.Editable());
        Host.Reopen.Invoke();
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Free.Editable()) + YN(Host.EdLate.Free.Editable());
    end;

    [ModalPageHandler]
    procedure Modal(var Host: TestPage "NB GATE Card")
    begin
        Use(Host);
    end;

    local procedure UseCardPart(var Host: TestPage "NB GATE CardPart Card")
    begin
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Free.Editable()) + YN(Host.EdLate.Free.Editable());
        Host.Reopen.Invoke();
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Free.Editable()) + YN(Host.EdLate.Free.Editable());
    end;

    [ModalPageHandler]
    procedure ModalCardPart(var Host: TestPage "NB GATE CardPart Card")
    begin
        UseCardPart(Host);
    end;

    local procedure UseCodeLookup(var Host: TestPage "NB GATE CodeLookup Card")
    begin
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Free.Editable()) + YN(Host.EdLate.Free.Editable());
        Host.Reopen.Invoke();
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Free.Editable()) + YN(Host.EdLate.Free.Editable());
    end;

    [ModalPageHandler]
    procedure ModalCodeLookup(var Host: TestPage "NB GATE CodeLookup Card")
    begin
        UseCodeLookup(Host);
    end;

    local procedure UseMoved(var Host: TestPage "NB GATE Moved Card")
    begin
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Free.Editable()) + YN(Host.EdLate.Free.Editable());
        Host.Reopen.Invoke();
        Reads += ' ' + YN(Host.EdShown.Quantity.Editable()) + YN(Host.EdShown.Free.Editable()) + YN(Host.EdLate.Free.Editable());
    end;

    [ModalPageHandler]
    procedure ModalMoved(var Host: TestPage "NB GATE Moved Card")
    begin
        UseMoved(Host);
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure Gate_Plain()
    begin
        Initialize(1, true);
        Page.RunModal(Page::"NB GATE Card");
        Check(' NNY YYY');
    end;

    [Test]
    [HandlerFunctions('ModalCardPart')]
    procedure Gate_CardPart()
    begin
        Initialize(1, true);
        Page.RunModal(Page::"NB GATE CardPart Card");
        Check(' NNY NNY');
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure Gate_PartWithoutRow()
    begin
        Initialize(1, false);
        Page.RunModal(Page::"NB GATE Card");
        Check(' NNY NNY');
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure Gate_HostWithoutRow()
    begin
        Initialize(0, false);
        Page.RunModal(Page::"NB GATE Card");
        Check(' NNY NNY');
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure Gate_SetTableView()
    var
        Head: Record "NB GATE Head";
        HostPage: Page "NB GATE Card";
    begin
        Initialize(1, true);
        HostPage.SetTableView(Head);
        HostPage.RunModal();
        Check(' NNY NNY');
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure Gate_PlatformLookup()
    var
        Head: Record "NB GATE Head";
    begin
        Initialize(1, true);
        Head.FindFirst();
        if Page.RunModal(Page::"NB GATE Card", Head) = Action::LookupOK then;
        Check(' NNY NNY');
    end;

    [Test]
    [HandlerFunctions('ModalCodeLookup')]
    procedure Gate_LookupModeSetByPageCode()
    begin
        Initialize(1, true);
        Page.RunModal(Page::"NB GATE CodeLookup Card");
        Check(' NNY NNY');
    end;

    [Test]
    [HandlerFunctions('ModalMoved')]
    procedure Gate_OnOpenPageMovedRecord()
    var
        Head: Record "NB GATE Head";
    begin
        Initialize(2, true);
        Head.FindFirst();
        Page.RunModal(Page::"NB GATE Moved Card", Head);
        Check(' NNY NNY');
    end;

    [Test]
    procedure Gate_OpenView()
    var
        Host: TestPage "NB GATE Card";
    begin
        Initialize(1, true);
        Host.OpenView();
        Use(Host);
        Host.Close();
        Check(' NNY NYY');
    end;

    [Test]
    procedure Gate_OpenNew()
    var
        Host: TestPage "NB GATE Card";
    begin
        Initialize(1, true);
        Host.OpenNew();
        Use(Host);
        Host.Close();
        Check('?');
    end;
}
