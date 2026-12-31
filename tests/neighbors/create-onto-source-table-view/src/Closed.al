// Shapes outside the allow-list of create_onto_view.rs: a page property the cells of corpus PR 3140 do not state, and a
// host side of the field() link they do not have. Each keeps main's answer, so no test here may differ from main.

page 54730 "N11 Card ReadOnly"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
}

page 54731 "N11 Card NoModify"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    ModifyAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
}

page 54732 "N11 Card Refresh"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    RefreshOnActivate = true;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
}

page 54733 "N11 Card ReadOnly Open"
{
    PageType = Card;
    SourceTable = "N11 Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
    var Trace: Codeunit "N11 Trace";
    trigger OnOpenPage() begin Trace.Add(Format(Rec.RecordId())); end;
}

page 54734 "N11 Card Open"
{
    PageType = Card;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
    var Trace: Codeunit "N11 Trace";
    trigger OnOpenPage() begin Trace.Add(Format(Rec.RecordId())); end;
}

page 54735 "N11 Host"
{
    PageType = Card;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } field(Name; Rec.Name) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(CardLinkView) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); RunPageView = where(Name = const('view')); }
            action(ReadOnlyLink) { RunObject = page "N11 Card ReadOnly"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(NoModifyLink) { RunObject = page "N11 Card NoModify"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(RefreshLink) { RunObject = page "N11 Card Refresh"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(ReadOnlyOpenRead) { RunObject = page "N11 Card ReadOnly Open"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(FlowLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field("Cust Filter"); }
            action(FlowLinkView) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field("Cust Filter"); RunPageView = where(Name = const('view')); }
            action(FlowOpenRead) { RunObject = page "N11 Card Open"; RunPageMode = Create; RunPageLink = Cust = field("Cust Filter"); }
            action(TextLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Name); }
            action(TextOpenRead) { RunObject = page "N11 Card Open"; RunPageMode = Edit; RunPageLink = Cust = field(Name); }
        }
    }
}

page 54736 "N11 Host Empty"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Third));
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(OpenRead) { RunObject = page "N11 Card Open"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
        }
    }
}

codeunit 54737 "N11 Closed Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "N11 Trace";

    [Test]
    procedure TargetEditableFalse()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card ReadOnly";
    begin
        Start(Host);
        Target.Trap();
        Host.ReadOnlyLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TargetModifyAllowedFalse()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card NoModify";
    begin
        Start(Host);
        Target.Trap();
        Host.NoModifyLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TargetRefreshOnActivate()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card Refresh";
    begin
        Start(Host);
        Target.Trap();
        Host.RefreshLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TargetEditableFalse_OnOpenPageRead()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card ReadOnly Open";
    begin
        Start(Host);
        Target.Trap();
        Host.ReadOnlyOpenRead.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostFlowFilter_Unfiltered()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card";
    begin
        Start(Host);
        Target.Trap();
        Host.FlowLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostFlowFilter_WithRangeAndView()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card";
    begin
        Start(Host);
        Host.Filter.SetFilter("Cust Filter", 'C1..C3');
        Target.Trap();
        Host.FlowLinkView.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostFlowFilter_OnOpenPageRead()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card Open";
    begin
        Start(Host);
        Target.Trap();
        Host.FlowOpenRead.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostTextField()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card";
    begin
        Start(Host);
        Target.Trap();
        Host.TextLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostTextField_EditOnOpenPageRead()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card Open";
    begin
        Start(Host);
        Target.Trap();
        Host.TextOpenRead.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostShowsNoRow()
    var
        Host: TestPage "N11 Host Empty";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenView();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostShowsNoRow_OnOpenPageRead()
    var
        Host: TestPage "N11 Host Empty";
        Target: TestPage "N11 Card Open";
    begin
        Reset();
        Host.OpenView();
        Target.Trap();
        Host.OpenRead.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostOnANewRecord()
    var
        Host: TestPage "N11 Host";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenNew();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure HostOnANewRecord_CardLink()
    var
        Host: TestPage "N11 Host Empty";
        Target: TestPage "N11 Card";
    begin
        Reset();
        Host.OpenNew();
        Target.Trap();
        Host.CardLink.Invoke();
        Target.Close();
    end;

    local procedure Reset()
    var
        Row: Record "N11 Row";
    begin
        Row.DeleteAll();
        Row.Kind := Row.Kind::First;
        Row."No." := 'A1';
        Row.Cust := 'C2';
        Row.Name := 'C2';
        Row.Insert();
        Trace.Take();
    end;

    local procedure Start(var Host: TestPage "N11 Host")
    begin
        Reset();
        Host.OpenEdit();
        Trace.Take();
    end;
}
