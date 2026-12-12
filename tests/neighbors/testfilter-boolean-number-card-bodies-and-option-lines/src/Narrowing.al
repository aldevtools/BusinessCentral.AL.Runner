// The end view of a Card action that the cells of HandedFilterCardLanding.al (corpus PR 2058 at c322d074) measure is one filter
// in group 0 of a single value on a Boolean or an Integer field, the primary key ascending, no MarkedOnly. Every other end view
// keeps main's row: main and the head must answer alike. Rows 1 to 4: Flag false, true, false, true.
codeunit 52017 "TF3 Narrowing Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    // Control: the measured view (Card_A1_SetRange :853, `row 3`) lands on 4.
    [Test]
    procedure CardEnd_Measured_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Check(C.IdCtl.Value(), '4');
    end;

    // HandedFilterPageFacts.al:2709 `row 2, IdNine`: an Integer filter that no row passes closes the Card.
    [Test]
    procedure CardEnd_IdNine_Closes()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        C.IdNineAct.Invoke();
        asserterror C.IdCtl.Value();
        Check(GetLastErrorText(), 'The TestPage is not open.');
    end;

    [Test]
    procedure CardEnd_Descending_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.DescendingAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardEnd_OtherKey_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.OtherKeyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardEnd_MarkedOnly_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.MarkedOnlyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardEnd_FilterGroup2_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.Group2Act.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardEnd_OptionFilter_FromRow1()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.OptionAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardEnd_CodeFilter_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.CodeAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardEnd_TwoFilters_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.TwoFiltersAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    local procedure Walk(var P: TestPage "TF3 Editable List"): Text
    var
        Rows: Text;
    begin
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        exit(Rows);
    end;

    local procedure SeedGrades()
    var
        R: Record "TF3 Row";
    begin
        R.Seed();
        R.Get(2);
        R.Grade := R.Grade::High;
        R.Modify();
        R.Get(3);
        R.Grade := R.Grade::High;
        R.Modify();
    end;

    // The blank line (Id 0) of the cells (EditableList_OptionCells :1142 `b1a`): one Option filter, rows 2,3 then the blank line.
    [Test]
    procedure EditableList_OneOption_BlankLine()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Editable List";
    begin
        SeedGrades();
        R.SetRange(Opt, R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        Check(Walk(P), '2,3,0,');
    end;

    // No cell filters two Option fields: main's rows, no blank line.
    [Test]
    procedure EditableList_TwoOptions()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Editable List";
    begin
        SeedGrades();
        R.SetRange(Opt, R.Opt::"Order");
        R.SetRange(Grade, R.Grade::High);
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        Error('OBS %1', Walk(P));
    end;

    // No cell hands an Option filter in filter group 2.
    [Test]
    procedure EditableList_OptionInFilterGroup2()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Editable List";
    begin
        SeedGrades();
        R.FilterGroup(2);
        R.SetRange(Opt, R.Opt::"Order");
        R.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        Error('OBS %1', Walk(P));
    end;

    // Two filters next to the Option: the cells have one at most.
    [Test]
    procedure EditableList_OptionAndTwoOthers()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Editable List";
    begin
        SeedGrades();
        R.SetRange(Opt, R.Opt::"Order");
        R.SetRange(Flag, false);
        R.SetRange(Num, 25, 45);
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        Error('OBS %1', Walk(P));
    end;
}
