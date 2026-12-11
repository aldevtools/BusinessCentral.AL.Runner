// The third review of al-runner PR 10503 (corpus PR 2058 at c322d074, HandedFilterCardLanding.al). A test that checks a value
// asserts what BC read in that file's cells; one that ends in Error('OBS ...') is a shape no cell measures and shows what the
// runner does, so a changed answer shows as a difference. Rows 1 to 4: Flag false, true, false, true.
codeunit 52013 "TF3 Landing Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "TF3 Log";

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    local procedure Open(var C: TestPage "TF3 Card"; StartId: Integer)
    var
        R: Record "TF3 Row";
    begin
        R.Seed();
        C.OpenView();
        if StartId > 1 then
            C.GoToKey(StartId);
    end;

    // Card_A2_FindFirst :869 `row 3, a2`: Rec's end row 2 passes.
    [Test]
    procedure FindFirst_FromRow3()
    var
        C: TestPage "TF3 Card";
    begin
        Open(C, 3);
        C.FindFirstAct.Invoke();
        Check(C.IdCtl.Value(), '2');
    end;

    // Card_A3_FindLast :885 `row 1, a3`.
    [Test]
    procedure FindLast_FromRow1()
    var
        C: TestPage "TF3 Card";
    begin
        Open(C, 1);
        C.FindLastAct.Invoke();
        Check(C.IdCtl.Value(), '4');
    end;

    // Card_A6_GetOther :949 `row 3, a6n`: Get(1) leaves Rec on a failing row, which lands on 2.
    [Test]
    procedure GetOne_FromRow3()
    var
        C: TestPage "TF3 Card";
    begin
        Open(C, 3);
        C.GetOne.Invoke();
        Check(C.IdCtl.Value(), '2');
    end;

    // Card_A7_Next :973 `row 2, a7`.
    [Test]
    procedure Next_FromRow2()
    var
        C: TestPage "TF3 Card";
    begin
        Open(C, 2);
        C.NextAct.Invoke();
        Check(C.IdCtl.Value(), '4');
    end;

    // Card_A5_ModifyTxt :917 `row 1, a5`: the failing modified row lands on 2 with its own text.
    [Test]
    procedure ModifyTxt_FromRow1()
    var
        C: TestPage "TF3 Card";
    begin
        Open(C, 1);
        C.ModifyTxt.Invoke();
        Check(C.IdCtl.Value() + ' ' + C.TxtCtl.Value(), '2 Beta two');
    end;

    // Card_A1_SetRange_OpenEdit :989 `row 3, a1`.
    [Test]
    procedure OpenEdit_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenEdit();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Check(C.IdCtl.Value(), '4');
    end;

    // Card_A1_WithPart :1005 `row 1`: the part follows the landed row.
    [Test]
    procedure WithPart_FromRow1()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Part Card";
        Kids: Text;
    begin
        R.Seed();
        C.OpenView();
        C.SetRangeOnly.Invoke();
        if C.Kids.First() then
            repeat
                Kids += C.Kids.LabelCtl.Value() + ',';
            until not C.Kids.Next();
        Check(C.IdCtl.Value() + ' ' + Kids, '2 k2,');
    end;

    // Card_A1_AfterGetRecord :1053 `row 3`: `R3 R4 R4 C4`.
    [Test]
    procedure Events_SetRange_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Events Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        Log.Take();
        C.SetRangeOnly.Invoke();
        Check(C.IdCtl.Value() + ': ' + Log.Take(), '4: R3 R4 R4 C4 ');
    end;
}

// Shapes no cell measures: the runner keeps main's row.
codeunit 52014 "TF3 Main Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "TF3 Log";

    // Row triggers after an action that moved Rec.
    [Test]
    procedure Events_FindFirst_FromRow3()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Events Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        Log.Take();
        C.FindFirstAct.Invoke();
        Error('OBS %1: %2', C.IdCtl.Value(), Log.Take());
    end;

    // A page extension trigger on the Card.
    [Test]
    procedure ExtCard_SetRange_FromRow1()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Ext Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // A subscriber of the Card's events.
    [Test]
    procedure SubscriberCard_SetRange_FromRow1()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Sub Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}

// The reading: a Page variable's view set twice, the editable List's filter sets.
codeunit 52015 "TF3 View Tests"
{
    Subtype = Test;

    var
        Seen: Text;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    // SetTableView twice, then Run under Trap: one call is measured (HandedFilterSources.al:920), two have no cell: main's text.
    [Test]
    procedure TwoSetTableViews_Run()
    var
        R: Record "TF3 Row";
        L: Page "TF3 List";
        P: TestPage "TF3 List";
    begin
        R.Seed();
        R.SetRange(Num, 10, 20);
        L.SetTableView(R);
        R.Reset();
        R.SetRange(Flag, true);
        L.SetTableView(R);
        P.Trap();
        L.Run();
        Error('OBS %1', P.Filter.GetFilter(Flag) + '|' + P.Filter.GetFilter(Num));
    end;

    // The RunModal twin.
    [Test]
    [HandlerFunctions('ReadFlag')]
    procedure TwoSetTableViews_RunModal()
    var
        R: Record "TF3 Row";
        L: Page "TF3 List";
    begin
        R.Seed();
        R.SetRange(Flag, false);
        L.SetTableView(R);
        R.SetRange(Flag, true);
        L.SetTableView(R);
        L.RunModal();
        Error('OBS %1', Seen);
    end;

    [ModalPageHandler]
    procedure ReadFlag(var P: TestPage "TF3 List")
    begin
        Seen := P.Filter.GetFilter(Flag);
        P.OK().Invoke();
    end;

    // EditableList_OptionCells :1179 `b2a`: Opt Order and Flag true, the blank line last.
    [Test]
    procedure EditableList_OptionAndFlag()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Editable List";
    begin
        R.Seed();
        R.SetRange(Opt, R.Opt::"Order");
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        Check(P.Filter.GetFilter(Flag) + ' ' + P.Filter.GetFilter(Opt) + ' ' + Walk(P), '1 1 2,0,');
    end;

    // EditableList_OptionRangeCells :1197 `b3`: Opt Order and Num 25..45.
    [Test]
    procedure EditableList_OptionAndNumRange()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Editable List";
    begin
        R.Seed();
        R.SetRange(Opt, R.Opt::"Order");
        R.SetRange(Num, 25, 45);
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        Check(P.Filter.GetFilter(Opt) + ' ' + P.Filter.GetFilter(Num) + ' ' + Walk(P), '1 25..45 3,0,');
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
}

// The OR of two Option values alone in its codeunit: main refuses the Option reads of the codeunit above, which flags what runs
// after them.
codeunit 52016 "TF3 Or Tests"
{
    Subtype = Test;

    // EditableList_OptionRangeCells :1197 `b4b`: two Option values handed by SetFilter('%1|%2') read the member names.
    [Test]
    procedure EditableList_OptionOr()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Editable List";
    begin
        R.Seed();
        R.SetFilter(Opt, '%1|%2', R.Opt::"Order", R.Opt::Invoice);
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        if P.Filter.GetFilter(Opt) + ' ' + Walk(P) <> 'Order|Invoice 2,3,4,0,' then
            Error('got %1', P.Filter.GetFilter(Opt));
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
}
