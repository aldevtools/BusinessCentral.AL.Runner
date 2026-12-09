// TestPage.Filter.GetFilter after the review of al-runner PR 10503 (corpus PR 2058, HandedFilterSources.al at 432786a6).
// A test that checks a value asserts what BC 29 read in the probe; one that ends in Error('OBS ...') is a shape the probe
// does not measure and shows what the runner reads, so a changed answer shows as a difference.
codeunit 50847 "TFR Tests"
{
    Subtype = Test;

    var
        Mode: Codeunit "TFR Mode";

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure OnOpenPage_OverHandedFilter()
    var
        R: Record "TFR Row";
        P: TestPage "TFR List";
    begin
        R.SetRange(Flag, false);
        Mode.Set('flag-true');
        P.Trap();
        Page.Run(Page::"TFR List", R);
        Mode.Set('');
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    [Test]
    procedure OnOpenPage_NoHandedFilter_PageRun()
    var
        P: TestPage "TFR List";
    begin
        Mode.Set('flag-true');
        P.Trap();
        Page.Run(Page::"TFR List");
        Mode.Set('');
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    [Test]
    procedure OnOpenPage_NoHandedFilter_OpenView()
    var
        P: TestPage "TFR List";
    begin
        Mode.Set('flag-true');
        P.OpenView();
        Mode.Set('');
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    [Test]
    procedure Action_SetsBoolean()
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.FlagTrue.Invoke();
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    [Test]
    procedure TrapRunCloseOpenView()
    var
        R: Record "TFR Row";
        P: TestPage "TFR List";
        Got: Text;
    begin
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR List", R);
        Got := P.Filter.GetFilter(Flag);
        P.Close();
        P.OpenView();
        Got += '|' + P.Filter.GetFilter(Flag);
        Check(Got, '1|');
    end;

    [Test]
    procedure Card_Handed()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Card";
    begin
        R.SetRange(Flag, true);
        R.SetRange(Opt, R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TFR Card", R);
        Check(P.Filter.GetFilter(Flag) + '|' + P.Filter.GetFilter(Opt), '1|1');
    end;

    [Test]
    procedure TempList_Handed()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Temp List";
    begin
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Temp List", R);
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    [Test]
    procedure TestPageSetFilter_YesThenTrue_AfterOpen()
    var
        P: TestPage "TFR List";
        Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'Yes');
        Got := P.Filter.GetFilter(Flag);
        P.Filter.SetFilter(Shown, 'true');
        Got += '|' + P.Filter.GetFilter(Shown);
        Check(Got, 'Yes|');
    end;

    [Test]
    procedure TestPageSetFilter_YesReplaced()
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Flag, 'Yes');
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    [Test]
    procedure TestPageSetFilter_LowerYes()
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'yes');
        Check(P.Filter.GetFilter(Flag), '');
    end;

    [Test]
    procedure Handed_Group2_False()
    var
        R: Record "TFR Row";
        P: TestPage "TFR List";
    begin
        R.FilterGroup(2);
        R.SetRange(Flag, false);
        R.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"TFR List", R);
        Check(P.Filter.GetFilter(Flag), '0');
    end;
}

// Shapes round 1 of the probe did not measure. Round 2 (corpus PR 2058 at 096da62d1, HandedFilterPageFacts.al) measures the page
// facts (SourceTableView, row triggers), OpenNew and the Option forms: those rows now read as numbers (differences.tsv); the
// others keep main's text.
codeunit 50848 "TFR Unmeasured Tests"
{
    Subtype = Test;

    [Test]
    procedure Unmeasured_TestPageSetFilterLowerNo()
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'no');
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Unmeasured_ActionAfterTestPageSetFilter()
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Shown, 'Yes');
        P.FlagTrue.Invoke();
        Error('OBS %1|%2', P.Filter.GetFilter(Flag), P.Filter.GetFilter(Shown));
    end;

    [Test]
    procedure Unmeasured_TestPageSetFilterOverHandedOnCard()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Card";
    begin
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Card", R);
        P.Filter.SetFilter(Flag, 'No');
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Unmeasured_HandedOptionSetFilterValue()
    var
        R: Record "TFR Row";
        P: TestPage "TFR List";
    begin
        R.SetFilter(Opt, '%1', R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TFR List", R);
        Error('OBS %1', P.Filter.GetFilter(Opt));
    end;

    [Test]
    procedure Unmeasured_PageWithSourceTableView()
    var
        R: Record "TFR Row";
        P: TestPage "TFR View List";
    begin
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR View List", R);
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Unmeasured_PageWithOnAfterGetRecord()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Trigger List";
    begin
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Trigger List", R);
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Unmeasured_OpenNew()
    var
        P: TestPage "TFR Card";
    begin
        P.OpenNew();
        P.Filter.SetFilter(Flag, '<>No');
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Unmeasured_GermanTestPageSetFilter()
    var
        P: TestPage "TFR List";
        Language: Integer;
        Got: Text;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1031);
        P.OpenView();
        P.Filter.SetFilter(Flag, '1');
        P.Filter.SetFilter(Flag, '1');
        Got := P.Filter.GetFilter(Flag);
        P.Close();
        GlobalLanguage(Language);
        Error('OBS %1', Got);
    end;
}

// A handed filter in filter group 1: BC keeps it on every record of the table for the session (corpus PR 2058, header of
// HandedFilterSources.al); alone in its codeunit.
codeunit 50849 "TFR Group1 Tests"
{
    Subtype = Test;

    [Test]
    procedure Unmeasured_HandedGroup1()
    var
        R: Record "TFR Row";
        P: TestPage "TFR List";
    begin
        R.FilterGroup(1);
        R.SetRange(Flag, true);
        R.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"TFR List", R);
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;
}

// A new refusal, alone in its codeunit.
codeunit 50850 "TFR Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure Refused_CardActionFiltersRowAway()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Card";
    begin
        R.Id := 1;
        R.Flag := false;
        R.Insert();
        R.Id := 2;
        R.Flag := true;
        R.Insert();
        P.OpenView();
        P.FlagTrue.Invoke();
        // BC shows row 2 (corpus PR 2058, Card_FiltersBySource `action`).
        if P.IdCtl.Value() <> '2' then
            Error('got %1, want 2', P.IdCtl.Value());
    end;
}

// A temporary List handed a database record: round 2 measures `<>` and a range on it (HandedFilterPageFacts.al:2377 PT_Reads).
// Alone in its codeunit: main refuses the range, which flags the tests run after it.
codeunit 50851 "TFR Temp Tests"
{
    Subtype = Test;

    [Test]
    procedure Unmeasured_TempListHandedNe()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Temp List";
    begin
        R.SetFilter(Flag, '<>%1', false);
        P.Trap();
        Page.Run(Page::"TFR Temp List", R);
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Unmeasured_TempListHandedRange()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Temp List";
    begin
        R.SetRange(Opt, R.Opt::Quote, R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TFR Temp List", R);
        Error('OBS %1', P.Filter.GetFilter(Opt));
    end;
}
