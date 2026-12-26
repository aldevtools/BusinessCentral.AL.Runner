table 50420 "NB GATE Head"
{
    fields { field(1; "No."; Code[10]) { } field(2; Open; Boolean) { } field(3; Status; Option) { OptionMembers = Open,Released; } }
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

page 50423 "NB GATE Row Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(EdTrue; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdRowTrue; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdToggle; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Forced := not Forced; end; } } }
    var
        Forced: Boolean;
}

page 50424 "NB GATE CardPart Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(EdTrue; "NB GATE Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdRowFalse; "NB GATE Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Forced := not Forced; end; } } }
    var
        Forced: Boolean;
}

page 50425 "NB GATE CodeLookup Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(EdRowFalse; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Forced := not Forced; end; } } }
    trigger OnOpenPage() begin CurrPage.LookupMode(true); end;
    var
        Forced: Boolean;
}

page 50426 "NB GATE Moved Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(EdRowFalse; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Forced := not Forced; end; } } }
    trigger OnOpenPage() begin Rec.Next(); end;
    var
        Forced: Boolean;
}

page 50427 "NB GATE Found Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(EdRowTrue; "NB GATE Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Forced := not Forced; end; } } }
    trigger OnOpenPage() begin if Rec.FindFirst() then; end;
    var
        Forced: Boolean;
}

page 50428 "NB GATE Unlinked Card"
{
    PageType = Card;
    SourceTable = "NB GATE Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(EdTrue; "NB GATE Lines") { ApplicationArea = All; Editable = true; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Forced := not Forced; end; } } }
    var
        Forced: Boolean;
}

page 50429 "NB GATE NoSource Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(EdLater; "NB GATE Lines") { ApplicationArea = All; Editable = Forced; }
        }
    }
    actions { area(Processing) { action(Reopen) { ApplicationArea = All; trigger OnAction() begin Forced := not Forced; end; } } }
    var
        Forced: Boolean;
}

codeunit 50420 "NB GATE Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Reads: Text;
        Ctl: Text;
        Reopens: Integer;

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

    local procedure Cell(Heads: Integer; Lines: Integer; NewCtl: Text; NewReopens: Integer)
    var
        Head: Record "NB GATE Head";
        Line: Record "NB GATE Line";
        I: Integer;
    begin
        Initialize(0, false);
        for I := 1 to Heads do begin
            Head."No." := 'H' + Format(I);
            Head.Open := true;
            Head.Status := Head.Status::Released;
            Head.Insert(false);
        end;
        for I := 1 to Lines do begin
            Line.Head := 'H' + Format(I);
            Line.Quantity := I;
            Line.Insert(false);
        end;
        Ctl := NewCtl;
        Reopens := NewReopens;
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

    local procedure ReadRow(var Host: TestPage "NB GATE Row Card")
    begin
        case Ctl of
            'True':
                Reads += ' ' + YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'RowTrue':
                Reads += ' ' + YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += ' ' + YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'Toggle':
                Reads += ' ' + YN(Host.EdToggle.Quantity.Editable()) + YN(Host.EdToggle.Free.Editable()) + '/' + YN(Host.EdToggle.Quantity.Enabled()) + YN(Host.EdToggle.Free.Enabled());
        end;
    end;

    local procedure UseRow(var Host: TestPage "NB GATE Row Card")
    var
        I: Integer;
    begin
        ReadRow(Host);
        for I := 1 to Reopens do begin
            Host.Reopen.Invoke();
            ReadRow(Host);
        end;
        case Ctl of
            'True':
                Reads += ' ' + YN(Host.EdTrue.Next());
            'RowTrue':
                Reads += ' ' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' ' + YN(Host.EdRowFalse.Next());
            'Toggle':
                Reads += ' ' + YN(Host.EdToggle.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalRow(var Host: TestPage "NB GATE Row Card")
    begin
        UseRow(Host);
    end;

    local procedure ReadCardPart(var Host: TestPage "NB GATE CardPart Card")
    begin
        case Ctl of
            'True':
                Reads += ' ' + YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'RowFalse':
                Reads += ' ' + YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
        end;
    end;

    local procedure UseCardPart(var Host: TestPage "NB GATE CardPart Card")
    var
        I: Integer;
    begin
        ReadCardPart(Host);
        for I := 1 to Reopens do begin
            Host.Reopen.Invoke();
            ReadCardPart(Host);
        end;
    end;

    [ModalPageHandler]
    procedure ModalCardPart(var Host: TestPage "NB GATE CardPart Card")
    begin
        UseCardPart(Host);
    end;

    local procedure ReadCodeLookup(var Host: TestPage "NB GATE CodeLookup Card")
    begin
        case Ctl of
            'RowFalse':
                Reads += ' ' + YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
        end;
    end;

    local procedure UseCodeLookup(var Host: TestPage "NB GATE CodeLookup Card")
    var
        I: Integer;
    begin
        ReadCodeLookup(Host);
        for I := 1 to Reopens do begin
            Host.Reopen.Invoke();
            ReadCodeLookup(Host);
        end;
        case Ctl of
            'RowFalse':
                Reads += ' ' + YN(Host.EdRowFalse.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalCodeLookup(var Host: TestPage "NB GATE CodeLookup Card")
    begin
        UseCodeLookup(Host);
    end;

    local procedure ReadMoved(var Host: TestPage "NB GATE Moved Card")
    begin
        case Ctl of
            'RowFalse':
                Reads += ' ' + YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
        end;
    end;

    local procedure UseMoved(var Host: TestPage "NB GATE Moved Card")
    var
        I: Integer;
    begin
        ReadMoved(Host);
        for I := 1 to Reopens do begin
            Host.Reopen.Invoke();
            ReadMoved(Host);
        end;
        case Ctl of
            'RowFalse':
                Reads += ' ' + YN(Host.EdRowFalse.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalMoved(var Host: TestPage "NB GATE Moved Card")
    begin
        UseMoved(Host);
    end;

    local procedure ReadFound(var Host: TestPage "NB GATE Found Card")
    begin
        case Ctl of
            'RowTrue':
                Reads += ' ' + YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
        end;
    end;

    local procedure UseFound(var Host: TestPage "NB GATE Found Card")
    var
        I: Integer;
    begin
        ReadFound(Host);
        for I := 1 to Reopens do begin
            Host.Reopen.Invoke();
            ReadFound(Host);
        end;
        case Ctl of
            'RowTrue':
                Reads += ' ' + YN(Host.EdRowTrue.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalFound(var Host: TestPage "NB GATE Found Card")
    begin
        UseFound(Host);
    end;

    local procedure ReadUnlinked(var Host: TestPage "NB GATE Unlinked Card")
    begin
        case Ctl of
            'True':
                Reads += ' ' + YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
        end;
    end;

    local procedure UseUnlinked(var Host: TestPage "NB GATE Unlinked Card")
    var
        I: Integer;
    begin
        ReadUnlinked(Host);
        for I := 1 to Reopens do begin
            Host.Reopen.Invoke();
            ReadUnlinked(Host);
        end;
        case Ctl of
            'True':
                Reads += ' ' + YN(Host.EdTrue.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalUnlinked(var Host: TestPage "NB GATE Unlinked Card")
    begin
        UseUnlinked(Host);
    end;

    local procedure ReadNoSource(var Host: TestPage "NB GATE NoSource Card")
    begin
        case Ctl of
            'Later':
                Reads += ' ' + YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
        end;
    end;

    local procedure UseNoSource(var Host: TestPage "NB GATE NoSource Card")
    var
        I: Integer;
    begin
        ReadNoSource(Host);
        for I := 1 to Reopens do begin
            Host.Reopen.Invoke();
            ReadNoSource(Host);
        end;
        case Ctl of
            'Later':
                Reads += ' ' + YN(Host.EdLater.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalNoSource(var Host: TestPage "NB GATE NoSource Card")
    begin
        UseNoSource(Host);
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure Gate_Plain()
    begin
        Initialize(1, true);
        Page.RunModal(Page::"NB GATE Card");
        Check(' NNY YYY');
    end;

    // cell PartLook_CardPartRunModal_RowFalse
    [Test]
    [HandlerFunctions('ModalCardPart')]
    procedure Gate_CardPart()
    begin
        Cell(3, 3, 'RowFalse', 1);
        Page.RunModal(Page::"NB GATE CardPart Card");
        Check(' NN/YY YY/YY');
    end;

    // cell PartLook_NoPartRowRunModal_RowFalse
    [Test]
    [HandlerFunctions('ModalRow')]
    procedure Gate_PartWithoutRow()
    begin
        Cell(3, 0, 'RowFalse', 1);
        Page.RunModal(Page::"NB GATE Row Card");
        Check(' NN/YY YY/YY N');
    end;

    // cell PartLook_NoHostRow_Toggle
    [Test]
    [HandlerFunctions('ModalRow')]
    procedure Gate_HostWithoutRow()
    begin
        Cell(0, 1, 'Toggle', 2);
        Page.RunModal(Page::"NB GATE Row Card");
        Check(' NN/YY NN/YY YY/YY N');
    end;

    // cell PartLook_SetTableView_RowFalse
    [Test]
    [HandlerFunctions('ModalRow')]
    procedure Gate_SetTableView()
    var
        Head: Record "NB GATE Head";
        HostPage: Page "NB GATE Row Card";
    begin
        Cell(3, 3, 'RowFalse', 1);
        Head.SetRange("No.", 'H2', 'H3');
        HostPage.SetTableView(Head);
        HostPage.RunModal();
        Check(' NN/YY YY/YY Y');
    end;

    // cell PartLook_LookupRec_RowTrue
    [Test]
    [HandlerFunctions('ModalRow')]
    procedure Gate_PlatformLookup()
    var
        Head: Record "NB GATE Head";
    begin
        Cell(3, 3, 'RowTrue', 1);
        Head.Get('H1');
        if Page.RunModal(Page::"NB GATE Row Card", Head) = Action::LookupOK then;
        Check(' YY/YY YY/YY Y');
    end;

    // cell PartLook_CodeLookup_RowFalse
    [Test]
    [HandlerFunctions('ModalCodeLookup')]
    procedure Gate_LookupModeSetByPageCode()
    var
        HostPage: Page "NB GATE CodeLookup Card";
    begin
        Cell(3, 3, 'RowFalse', 1);
        HostPage.RunModal();
        Check(' NN/YY YY/YY Y');
    end;

    // cell PartLook_Moved_RowFalse
    [Test]
    [HandlerFunctions('ModalMoved')]
    procedure Gate_OnOpenPageMovedRecord()
    var
        Head: Record "NB GATE Head";
    begin
        Cell(3, 3, 'RowFalse', 1);
        Head.Get('H1');
        Page.RunModal(Page::"NB GATE Moved Card", Head);
        Check(' NN/YY YY/YY Y');
    end;

    // cell PartLook_New_RowTrue
    [Test]
    procedure Gate_OpenNew()
    var
        Host: TestPage "NB GATE Row Card";
    begin
        Cell(3, 3, 'RowTrue', 1);
        Host.OpenNew();
        UseRow(Host);
        Host.Close();
        Check(' NN/YY NN/YY N');
    end;

    // cell PartLook_Lookup_True
    [Test]
    [HandlerFunctions('ModalRow')]
    procedure NeverCounts_StaticLookup()
    begin
        Cell(3, 3, 'True', 1);
        if Page.RunModal(Page::"NB GATE Row Card") = Action::LookupOK then;
        Check(' YY/YY YY/YY Y');
    end;

    // cell PartLook_New_True
    [Test]
    procedure NeverCounts_New()
    var
        Host: TestPage "NB GATE Row Card";
    begin
        Cell(3, 3, 'True', 1);
        Host.OpenNew();
        UseRow(Host);
        Host.Close();
        Check(' YY/YY YY/YY N');
    end;

    // cell PartLook_New_Toggle
    [Test]
    procedure NeverCounts_NewToggle()
    var
        Host: TestPage "NB GATE Row Card";
    begin
        Cell(3, 3, 'Toggle', 2);
        Host.OpenNew();
        UseRow(Host);
        Host.Close();
        Check(' YY/YY NN/YY YY/YY N');
    end;

    // cell PartLook_CardPartVarLookup_True
    [Test]
    [HandlerFunctions('ModalCardPart')]
    procedure NeverCounts_CardPartVariable()
    var
        HostPage: Page "NB GATE CardPart Card";
    begin
        Cell(3, 3, 'True', 1);
        HostPage.LookupMode(true);
        if HostPage.RunModal() = Action::LookupOK then;
        Check(' YY/YY YY/YY');
    end;

    // cell PartLook_FindFirst_RowTrue
    [Test]
    [HandlerFunctions('ModalFound')]
    procedure RecordReadInOnOpenPage()
    begin
        Cell(3, 3, 'RowTrue', 2);
        Page.RunModal(Page::"NB GATE Found Card");
        Check(' YY/YY YY/YY YY/YY Y');
    end;

    // cell PartLook_Unlinked_True
    [Test]
    [HandlerFunctions('ModalUnlinked')]
    procedure NextOfAPartWithoutALink()
    begin
        Cell(3, 1, 'True', 1);
        Page.RunModal(Page::"NB GATE Unlinked Card");
        Check(' NN/YY NN/YY N');
    end;

    // cell PartLook_NoSource_Later
    [Test]
    [HandlerFunctions('ModalNoSource')]
    procedure HostWithoutASourceTable()
    begin
        Cell(3, 1, 'Later', 1);
        Page.RunModal(Page::"NB GATE NoSource Card");
        Check(' NN/YY YY/YY Y');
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
}
