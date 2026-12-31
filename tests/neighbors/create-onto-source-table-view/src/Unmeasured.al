// One row per fact of a Create action that no cell of corpus PR 3140 has (review round 1): the runner keeps main's answer.

page 54713 "N11 Card NoInsert"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    InsertAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
}

page 54714 "N11 Card Delayed"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    DelayedInsert = true;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
}

page 54715 "N11 Card Populate"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    PopulateAllFields = true;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
}

page 54716 "N11 Card Temp"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    SourceTableTemporary = true;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
}

page 54717 "N11 Card Copy"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
    var Trace: Codeunit "N11 Trace";
    trigger OnOpenPage()
    var
        Reader: Codeunit "N11 Reader";
    begin
        Trace.Add('copy ' + Reader.Filters(Rec));
    end;
}

page 54718 "N11 Card Position View"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } } } }
    var Trace: Codeunit "N11 Trace";
    trigger OnOpenPage() begin Trace.Add('open ' + Rec.GetPosition(false)); end;
}

page 54719 "N11 Card None Filtered"
{
    PageType = Card;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
    trigger OnOpenPage() begin Rec.SetRange(Cust, 'C2'); end;
}

codeunit 54720 "N11 Reader"
{
    procedure Filters(Row: Record "N11 Row"): Text
    begin
        exit(Row.GetFilters());
    end;
}

page 54721 "N11 Launcher Unmeasured"
{
    PageType = Card;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(OnRecLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageOnRec = true; RunPageLink = Cust = field(Cust); }
            action(OnRecView) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageOnRec = true; RunPageView = where(Name = const('view')); }
            action(IntegerLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Amount = field(Amount); }
            action(KeyLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = "No." = field(Cust); }
            action(TwoLinks) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust), Name = field(Name); }
            action(OptionView) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageView = where(Kind = const(Second)); }
            action(FilterView) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageView = where(Name = filter('view')); }
            action(TwoViews) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageView = where(Name = const('view'), Cust = const('C2')); }
            action(NoInsert) { RunObject = page "N11 Card NoInsert"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(Delayed) { RunObject = page "N11 Card Delayed"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(Populate) { RunObject = page "N11 Card Populate"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(Temp) { RunObject = page "N11 Card Temp"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(CopyEditLink) { RunObject = page "N11 Card Copy"; RunPageMode = Edit; RunPageLink = Cust = field(Cust); }
            action(PositionView) { RunObject = page "N11 Card Position View"; RunPageMode = Create; RunPageView = where(Name = const('view')); }
            action(NoneLinkConst) { RunObject = page "N11 Card None"; RunPageMode = Create; RunPageLink = Cust = const('C2'); }
            action(ListNoneViewSorted) { RunObject = page "N11 List None"; RunPageMode = Create; RunPageView = sorting(Kind, "No.") where(Cust = const('C2')); }
            action(NonePlain) { RunObject = page "N11 Card None"; RunPageMode = Create; }
            action(NoneFiltered) { RunObject = page "N11 Card None Filtered"; RunPageMode = Create; }
        }
    }
}

codeunit 54722 "N11 Unmeasured Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "N11 Trace";

    [Test]
    procedure OnRecWithLink()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.OnRecLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure OnRecWithView()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.OnRecView.Invoke();
        Target.Close();
    end;

    [Test]
    procedure LinkOfAnIntegerField()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.IntegerLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure LinkOfAKeyField()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.KeyLink.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TwoLinkEntries()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.TwoLinks.Invoke();
        Target.Close();
    end;

    [Test]
    procedure ViewOnAnOptionKeyField()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.OptionView.Invoke();
        Target.Close();
    end;

    [Test]
    procedure ViewWithAFilterCondition()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.FilterView.Invoke();
        Target.Close();
    end;

    [Test]
    procedure ViewWithTwoConditions()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.TwoViews.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TargetWithInsertAllowedFalse()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card NoInsert";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.NoInsert.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TargetWithDelayedInsert()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card Delayed";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.Delayed.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TargetWithPopulateAllFields()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card Populate";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.Populate.Invoke();
        Target.Close();
    end;

    [Test]
    procedure TargetWithTemporarySource()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card Temp";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.Temp.Invoke();
        Target.Close();
    end;

    // The copy's GetFilters reads '' through the assumption run-page-action-open-reads.
    [Test]
    procedure CopyFiltersInOnOpenPage_EditLink()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card Copy";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CopyEditLink.Invoke();
        if Trace.Take() <> 'copy ;' then
            Error('copy filters');
        Target.Close();
    end;

    [Test]
    procedure ViewAlone_GetPositionInOnOpenPage()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card Position View";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.PositionView.Invoke();
        Target.Close();
    end;

    [Test]
    procedure CardWithoutView_LinkConst_SetValueOutside()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card None";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.NoneLinkConst.Invoke();
        Target.Filter.SetFilter(Cust, 'C9');
        Target."No.".SetValue('N1');
        if TryName(Target) then;
        Target.Close();
    end;

    [Test]
    procedure ListWithoutView_ViewSorted_SetValueOutside()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 List None";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.ListNoneViewSorted.Invoke();
        Target.Filter.SetFilter(Cust, 'C9');
        Target."No.".SetValue('N1');
        if TryListName(Target) then;
        Target.Close();
    end;

    [Test]
    procedure CardWithoutView_TestFilter_SetValueOutside()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card None";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.NonePlain.Invoke();
        Target.Filter.SetFilter(Cust, 'C2');
        Target."No.".SetValue('N1');
        if TryName(Target) then;
        Target.Close();
    end;

    [Test]
    procedure CardWithoutView_OnOpenPageFilter_SetValueOutside()
    var
        Launcher: TestPage "N11 Launcher Unmeasured";
        Target: TestPage "N11 Card None Filtered";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.NoneFiltered.Invoke();
        Target."No.".SetValue('N1');
        if TryFilteredName(Target) then;
        Target.Close();
    end;

    [TryFunction]
    local procedure TryName(var Target: TestPage "N11 Card None")
    begin
        Target.Name.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryListName(var Target: TestPage "N11 List None")
    begin
        Target.Name.SetValue('typed');
    end;

    [TryFunction]
    local procedure TryFilteredName(var Target: TestPage "N11 Card None Filtered")
    begin
        Target.Name.SetValue('typed');
    end;

    local procedure Start(var Launcher: TestPage "N11 Launcher Unmeasured")
    var
        Row: Record "N11 Row";
    begin
        Row.DeleteAll();
        Row.Kind := Row.Kind::First;
        Row."No." := 'A1';
        Row.Cust := 'C2';
        Row.Insert();
        Trace.Take();
        Launcher.OpenEdit();
    end;
}
