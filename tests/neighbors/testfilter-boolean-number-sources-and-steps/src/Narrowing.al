// What a reading serves is what the cells of corpus PR 2058 at c322d074 measure: a filter the page held when its open ended (or
// after an action body or a TestPage SetFilter step), and the Option texts HandedFilterSources.al:1932-:1986 and
// HandedFilterPageFacts.al:2774-:2789 set. A test that checks a value asserts what a cell read; one that ends in Error('OBS ...')
// is a shape no cell measures: main and the head must answer alike. Rows 1 to 4: Flag false, true, false, true.

// Base App page 38 "Item Ledger Entries" of issue 10498 in miniature: a Card action calls a table procedure that runs the List
// with Page.Run(Id, Rec), a SourceTableView that only sorts, OnOpenPage with an integration event and Find, field OnDrillDown,
// systemparts and an action.
table 50848 "TFR Owner"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure ShowRows()
    var
        Row: Record "TFR Row";
    begin
        Row.SetRange(Flag, true);
        Page.Run(Page::"TFR Replica", Row);
    end;
}

page 50849 "TFR Owner Card"
{
    PageType = Card;
    SourceTable = "TFR Owner";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowRows)
            {
                trigger OnAction()
                begin
                    Rec.ShowRows();
                end;
            }
        }
    }
}

page 50850 "TFR Replica"
{
    PageType = List;
    SourceTable = "TFR Row";
    Editable = false;
    SourceTableView = sorting(Id) order(descending);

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
                        Error('OnDrillDown is not invoked');
                    end;
                }
                field(FlagCtl; Rec.Flag) { }
            }
        }
        area(FactBoxes)
        {
            systempart(LinksPart; Links) { }
            systempart(NotesPart; Notes) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Error('Act is not invoked');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        OnAfterOpen(Rec);
        if (Rec.GetFilters() <> '') and not Rec.Find() then
            if Rec.FindFirst() then;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterOpen(var Row: Record "TFR Row")
    begin
    end;
}

// A field OnDrillDown that sets the Boolean filter after the open.
page 50851 "TFR Drill List"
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
}

// An OnAfterGetRecord that sets the Boolean filter on row 2.
page 50852 "TFR Row Trigger List"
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
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec.Id = 2 then
            Rec.SetRange(Flag, false);
    end;
}

codeunit 50853 "TFR Narrowing Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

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

    // The reporter's route (HandedFilterPageFacts.al:2527 OwnerCardAction_TableProcedure_RunsList, P16 `ft`): reads 1.
    [Test]
    procedure ItemLedgerReplica_CardActionRoute()
    var
        O: Record "TFR Owner";
        C: TestPage "TFR Owner Card";
        P: TestPage "TFR Replica";
    begin
        Seed();
        O.Id := 1;
        O.Insert();
        C.OpenView();
        P.Trap();
        C.ShowRows.Invoke();
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    // A filter a page trigger sets after the open: no cell sets one, the page reads as main reads it.
    [Test]
    procedure Trigger_OnDrillDown_SetsFilter()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Drill List";
    begin
        Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Drill List", R);
        P.IdCtl.Drilldown();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Trigger_OnAfterGetRecord_SetsFilter()
    var
        R: Record "TFR Row";
        P: TestPage "TFR Row Trigger List";
    begin
        Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Row Trigger List", R);
        P.First();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Trigger_AfterTestPageSetFilter()
    var
        P: TestPage "TFR Row Trigger List";
    begin
        Seed();
        P.OpenView();
        P.Filter.SetFilter(Id, '1..4');
        P.First();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    local procedure OptionThenReplace(Txt: Text): Text
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Opt, Txt);
        P.Filter.SetFilter(Flag, 'Yes');
        exit(P.Filter.GetFilter(Flag));
    end;

    // HandedFilterSources.al:1932 `Opt Order; Opt Quote`, :1955 `Opt Order|Quote`: a member name and two names joined by |.
    [Test]
    procedure OptionText_MemberName()
    begin
        Check(OptionThenReplace('Order'), '1');
    end;

    [Test]
    procedure OptionText_TwoMemberNames()
    begin
        Check(OptionThenReplace('Quote|Order'), '1');
    end;

    // No cell sets these: the page keeps main's text from the step on.
    [Test]
    procedure OptionText_LowerCaseName()
    begin
        Error('OBS %1', OptionThenReplace('order'));
    end;

    [Test]
    procedure OptionText_Range()
    begin
        Error('OBS %1', OptionThenReplace('Quote..Order'));
    end;

    [Test]
    procedure OptionText_NotEqual()
    begin
        Error('OBS %1', OptionThenReplace('<>Order'));
    end;

    [Test]
    procedure OptionText_Index()
    begin
        Error('OBS %1', OptionThenReplace('7'));
    end;

    [Test]
    procedure OptionText_Cleared()
    begin
        Error('OBS %1', OptionThenReplace(''));
    end;
}

// HandedFilterPageFacts.al:2774-:2789 OptionForms_TestPageSetFilter: a caption and a|b of captions. Main refuses both, so they
// stand in a codeunit of their own: a refused test marks the tests that run after it.
codeunit 50854 "TFR Caption Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    local procedure CaptionThenReplace(Txt: Text): Text
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Size, Txt);
        P.Filter.SetFilter(Flag, 'Yes');
        exit(P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure OptionText_Caption()
    begin
        Check(CaptionThenReplace('Beta'), '1');
    end;

    [Test]
    procedure OptionText_TwoCaptions()
    begin
        Check(CaptionThenReplace('Alpha|Beta'), '1');
    end;
}

// The member names of a field with OptionCaption: no cell sets them as a range or an OR.
codeunit 50855 "TFR Caption Name Tests"
{
    Subtype = Test;

    local procedure CaptionThenReplace(Txt: Text): Text
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Size, Txt);
        P.Filter.SetFilter(Flag, 'Yes');
        exit(P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure OptionText_MemberNamesOfACaptionedField()
    begin
        Error('OBS %1', CaptionThenReplace('First|Second'));
    end;

    [Test]
    procedure OptionText_CaptionRangeOfNames()
    begin
        Error('OBS %1', CaptionThenReplace('First..Second'));
    end;

}

// Texts that neither main nor the head parse: both refuse alike.
codeunit 50856 "TFR Refused Option Tests"
{
    Subtype = Test;

    local procedure OptionThenReplace(Txt: Text): Text
    var
        P: TestPage "TFR List";
    begin
        P.OpenView();
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Opt, Txt);
        P.Filter.SetFilter(Flag, 'Yes');
        exit(P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure OptionText_Wildcard()
    begin
        Error('OBS %1', OptionThenReplace('Ord*'));
    end;

    [Test]
    procedure OptionText_AtForm()
    begin
        Error('OBS %1', OptionThenReplace('@order'));
    end;

}
