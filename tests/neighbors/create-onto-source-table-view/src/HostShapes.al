// Hosts outside the probe's launcher (corpus PR 3140): every action here reads its host, through a field() link or
// RunPageOnRec. The host differs from the launcher in one fact, so each test keeps main's answer.

table 54738 "N11 Temp Row"
{
    TableType = Temporary;
    fields
    {
        field(1; Kind; Option) { OptionMembers = First,Second,Third; }
        field(2; "No."; Code[10]) { }
        field(3; Cust; Code[10]) { }
    }
    keys { key(PK; Kind, "No.") { Clustered = true; } }
}

page 54739 "N11 Host Temp Source"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableTemporary = true;
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(CardLinkView) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); RunPageView = where(Name = const('view')); }
            action(CardOnRec) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageOnRec = true; }
            action(OpenRead) { RunObject = page "N11 Card Open"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
        }
    }
    trigger OnOpenPage() begin Rec.Cust := 'C2'; Rec."No." := 'T1'; Rec.Insert(); end;
}

page 54740 "N11 Host Temp Table"
{
    PageType = Card;
    SourceTable = "N11 Temp Row";
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(CardLinkView) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); RunPageView = where(Name = const('view')); }
        }
    }
    trigger OnOpenPage() begin Rec.Cust := 'C2'; Rec."No." := 'T1'; Rec.Insert(); end;
}

page 54741 "N11 Host Part"
{
    PageType = CardPart;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(CardOnRec) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageOnRec = true; }
        }
    }
}

page 54742 "N11 Host Shell"
{
    PageType = Card;
    layout { area(Content) { part(Launch; "N11 Host Part") { } } }
}

page 54743 "N11 Host List"
{
    PageType = List;
    SourceTable = "N11 Row";
    layout { area(Content) { repeater(Rows) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
        }
    }
}

page 54744 "N11 Host NoInsert"
{
    PageType = Card;
    SourceTable = "N11 Row";
    InsertAllowed = false;
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
        }
    }
}

page 54745 "N11 Host View"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(First));
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
        }
    }
}

page 54747 "N11 Card Temp Target"
{
    PageType = Card;
    SourceTable = "N11 Temp Row";
    SourceTableView = where(Kind = const(Second));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
}

page 54748 "N11 Host Temp Target"
{
    PageType = Card;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card Temp Target"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
        }
    }
}

codeunit 54746 "N11 Host Shape Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TargetOverTemporaryTable_Link()
    var
        Host: TestPage "N11 Host Temp Target";
        Target: TestPage "N11 Card Temp Target";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TemporarySource_Link()
    var
        Host: TestPage "N11 Host Temp Source";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TemporarySource_LinkView()
    var
        Host: TestPage "N11 Host Temp Source";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardLinkView.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TemporarySource_OnRec()
    var
        Host: TestPage "N11 Host Temp Source";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardOnRec.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TemporarySource_OnOpenPageRead()
    var
        Host: TestPage "N11 Host Temp Source";
        Target: TestPage "N11 Card Open";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.OpenRead.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TemporaryTable_Link()
    var
        Host: TestPage "N11 Host Temp Table";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TemporaryTable_LinkView()
    var
        Host: TestPage "N11 Host Temp Table";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardLinkView.Invoke();
        Target.Close();
    end;

    [Test]
    [HandlerFunctions('LinkInModalHost')]
    procedure TemporaryRecordHandedToRunModal()
    var
        TempRow: Record "N11 Row" temporary;
    begin
        Reset();
        TempRow.Cust := 'C2';
        TempRow.Insert();
        Page.RunModal(Page::"N11 Host", TempRow);
    end;

    [Test]
    [HandlerFunctions('LinkInModalHost')]
    procedure HostRunModal()
    var
        Row: Record "N11 Row";
    begin
        Reset();
        Row.FindFirst();
        Page.RunModal(Page::"N11 Host", Row);
    end;

    [Test]
    [HandlerFunctions('LinkInModalHost')]
    procedure HostInLookupMode()
    var
        Row: Record "N11 Row";
        HostPage: Page "N11 Host";
    begin
        Reset();
        Row.FindFirst();
        HostPage.SetRecord(Row);
        HostPage.LookupMode(true);
        HostPage.RunModal();
    end;

    [ModalPageHandler]
    procedure LinkInModalHost(var Host: TestPage "N11 Host")
    var
        Target: TestPage "N11 Card";
    begin
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure BlankHostValue_Link()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card";
    begin
        StartBlank(Host);
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure BlankHostValue_LinkView()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card";
    begin
        StartBlank(Host);
        Target.Trap();
        Host.CardLinkView.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostOpenView()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenView();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostFiltered()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Host.Filter.SetFilter(Cust, 'C2');
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostIsAPart_Link()
    var
        Shell: TestPage "N11 Host Shell";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Shell.OpenEdit();
        Target.Trap();
        Shell.Launch.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostIsAPart_OnRec()
    var
        Shell: TestPage "N11 Host Shell";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Shell.OpenEdit();
        Target.Trap();
        Shell.Launch.CardOnRec.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostIsAList()
    var
        Host: TestPage "N11 Host List";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostStatesAnotherProperty()
    var
        Host: TestPage "N11 Host NoInsert";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostStatesSourceTableView()
    var
        Host: TestPage "N11 Host View";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenEdit();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    local procedure Reset()
    var
        Row: Record "N11 Row";
        Trace: Codeunit "N11 Trace";
    begin
        Row.DeleteAll();
        Row.Kind := Row.Kind::First;
        Row."No." := 'A1';
        Row.Cust := 'C2';
        Row.Name := 'C2';
        Row.Insert();
        Trace.Take();
    end;

    local procedure StartBlank(var Host: TestPage "N11 Host")
    var
        Row: Record "N11 Row";
    begin
        Reset();
        Row.FindFirst();
        Row.Cust := '';
        Row.Modify();
        Host.OpenEdit();
    end;
}
