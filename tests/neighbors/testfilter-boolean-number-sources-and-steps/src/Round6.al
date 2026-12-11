// Round 6 (corpus PR 2058 at c322d074, HandedFilterSources.al:1277-:1294 and :1932-:1955, HandedFilterPageFacts.al): page code the
// cells do not run that writes a filter, and Option spellings no cell sent, keep main's text. Every row is an observation: main
// and the head must answer alike. The Open filter of the cells is `Flag`; rows 1 to 4: Flag false, true, false, true.
page 50857 "TFR Sub List"
{
    PageType = List;
    SourceTable = "TFR Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id)
                {
                    trigger OnDrillDown()
                    begin
                        Rec.SetRange(Flag, false);
                    end;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NoOp)
            {
                trigger OnAction()
                begin
                end;
            }
            action(Rewrite)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50858 "TFR Rewrite List"
{
    PageType = List;
    SourceTable = "TFR Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id)
                {
                    trigger OnDrillDown()
                    begin
                        Rec.SetRange(Flag, true);
                    end;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NoOp)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

codeunit 50859 "TFR Sub Handler"
{
    [EventSubscriber(ObjectType::Page, Page::"TFR Sub List", 'OnBeforeActionEvent', 'Rewrite', false, false)]
    local procedure OnBeforeRewrite(var Rec: Record "TFR Row")
    begin
        Rec.SetRange(Flag, false);
    end;
}

codeunit 50860 "TFR Round6 Trigger Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "TFR Row";
    begin
        R.DeleteAll();
        R.Id := 1; R.Flag := false; R.Insert();
        R.Id := 2; R.Flag := true; R.Insert();
        R.Id := 3; R.Flag := false; R.Insert();
        R.Id := 4; R.Flag := true; R.Insert();
    end;

    // OnDrillDown sets Flag to false, then a no-op action: the filter is not the action's.
    [Test]
    procedure Drill_ThenNoOpAction()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Sub List";
    begin
        Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Sub List", R);
        P.IdCtl.Drilldown();
        P.NoOp.Invoke();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    // A subscriber of OnBeforeActionEvent writes the filter before OnAction.
    [Test]
    procedure BeforeActionSubscriber_WritesFilter()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Sub List";
    begin
        Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Sub List", R);
        P.Rewrite.Invoke();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    // OnDrillDown writes the filter the page already held (an identical rewrite), then a no-op action.
    [Test]
    procedure Drill_IdenticalRewrite_ThenNoOpAction()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Rewrite List";
    begin
        Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Rewrite List", R);
        P.IdCtl.Drilldown();
        P.NoOp.Invoke();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    // Shown filtered by the test, OnDrillDown writes Flag, then the test replaces Flag: Shown reads as main reads it.
    [Test]
    procedure Drill_ThenReplace_ReadsOtherField()
    var
        P: TestPage "TFR Sub List";
    begin
        Seed();
        P.OpenView();
        P.Filter.SetFilter(Shown, 'Yes');
        P.IdCtl.Drilldown();
        P.Filter.SetFilter(Flag, 'Yes');
        Error('OBS %1', P.Filter.GetFilter(Shown));
    end;

    // Control: a prior TestPage write instead of OnDrillDown (HandedFilterSources.al:1932 shape).
    [Test]
    procedure PriorTestWrite_ThenReplace_ReadsOtherField()
    var
        P: TestPage "TFR Sub List";
    begin
        Seed();
        P.OpenView();
        P.Filter.SetFilter(Shown, 'Yes');
        P.Filter.SetFilter(Flag, 'No');
        P.Filter.SetFilter(Flag, 'Yes');
        Error('OBS %1', P.Filter.GetFilter(Shown));
    end;
}

codeunit 50861 "TFR Round6 Option Tests"
{
    Subtype = Test;

    local procedure FreshThenFlag(Txt: Text): Text
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Grade, Txt);
        P.Filter.SetFilter(Flag, 'Yes');
        exit(P.Filter.GetFilter(Flag));
    end;

    local procedure ReplaceThenFlag(Txt: Text): Text
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Grade, Txt);
        P.Filter.SetFilter(Flag, 'Yes');
        exit(P.Filter.GetFilter(Flag));
    end;

    // Grade has three members (Low, Mid, High): no cell measures a three-member Option, and no cell sends `<>Name`, `Name..Name`
    // or `0..Name`.
    [Test]
    procedure Fresh_NotEqualLast()
    begin
        Error('OBS %1', FreshThenFlag('<>High'));
    end;

    [Test]
    procedure Fresh_RangeNamed()
    begin
        Error('OBS %1', FreshThenFlag('Low..High'));
    end;

    [Test]
    procedure Fresh_RangeMixed()
    begin
        Error('OBS %1', FreshThenFlag('0..High'));
    end;

    [Test]
    procedure Replace_NotEqualLast()
    begin
        Error('OBS %1', ReplaceThenFlag('<>High'));
    end;

    [Test]
    procedure Replace_RangeNamed()
    begin
        Error('OBS %1', ReplaceThenFlag('Low..High'));
    end;

    [Test]
    procedure Replace_RangeMixed()
    begin
        Error('OBS %1', ReplaceThenFlag('0..High'));
    end;
}
