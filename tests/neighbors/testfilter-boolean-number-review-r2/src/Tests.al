// TestPage.Filter.GetFilter after the second review of al-runner PR 10503 (corpus PR 2058 at 096da62d1,
// HandedFilterPageFacts.al). A test that checks a value asserts what BC 29 read in the probe; one that ends in
// Error('OBS ...') is a shape the probe does not measure and shows what the runner reads, so a changed answer shows as a
// difference. Each codeunit holds one kind of row, so a refusal in one does not flag the tests of another.
codeunit 50872 "TF2 Tests"
{
    Subtype = Test;

    var
        Mode: Codeunit "TF2 Mode";
        Seen: Text;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    // HandedFilterPageFacts.al:2313 P15_Reads: an editable List reads the handed Boolean as its number.
    [Test]
    procedure EditableList_Handed()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Editable List";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF2 Editable List", R);
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    // P15_Reads `opt`: the walk of an editable List handed an Option value ends on the blank line.
    [Test]
    procedure EditableList_HandedOption_BlankLine()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Editable List";
        Rows: Text;
    begin
        R.Seed();
        R.SetRange(Opt, R.Opt::"Order");
        R.SetRange(Tag, 'B2', 'D4');
        P.Trap();
        Page.Run(Page::"TF2 Editable List", R);
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        Check(P.Filter.GetFilter(Opt) + ' ' + Rows, '1 2,3,0,');
    end;

    // The new-line rule does not read the Code range next to the Option filter (P15_Reads `ft`, `ff`, `fresh`).
    [Test]
    procedure EditableList_HandedOptionOnly_BlankLine()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Editable List";
        Rows: Text;
    begin
        R.Seed();
        R.SetRange(Opt, R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TF2 Editable List", R);
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        Error('OBS %1', Rows);
    end;

    // P5_Reads_Subscriber_same :1545: the subscriber's filter on the handed field wins and reads as its number.
    [Test]
    procedure Subscriber_SameField_OverHanded()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Sub List";
        Got: Text;
    begin
        R.Seed();
        Mode.Set('same');
        R.SetRange(Flag, false);
        P.Trap();
        Page.Run(Page::"TF2 Sub List", R);
        Got := P.Filter.GetFilter(Flag);
        P.Close();
        Mode.Set('');
        Check(Got, '1');
    end;

    // P5_Reads_Subscriber_other :1526 `fresh`: a filter the subscriber set makes the TestPage's SetFilter a replacement.
    [Test]
    procedure Subscriber_OtherField_TestPageSetFilterReplaces()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Sub List";
        Got: Text;
    begin
        R.Seed();
        Mode.Set('other');
        P.Trap();
        Page.Run(Page::"TF2 Sub List");
        Got := P.Filter.GetFilter(Shown);
        P.Filter.SetFilter(Shown, 'Yes');
        Got += '|' + P.Filter.GetFilter(Shown);
        P.Close();
        Mode.Set('');
        Check(Got, '1|1');
    end;

    // RunModal_PageVariable_SetTableView :2572.
    [Test]
    [HandlerFunctions('ReadFlag')]
    procedure RunModal_PageVariable()
    var
        R: Record "TF2 Row";
        L: Page "TF2 List";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        L.SetTableView(R);
        L.RunModal();
        Check(Seen, '1');
    end;

    [ModalPageHandler]
    procedure ReadFlag(var P: TestPage "TF2 List")
    begin
        Seen := P.Filter.GetFilter(Flag);
        P.OK().Invoke();
    end;

    // OpenNew_Card_FilterSteps :2657.
    [Test]
    procedure OpenNewCard_SetFilterTwice()
    var
        R: Record "TF2 Row";
        C: TestPage "TF2 Card";
        Got: Text;
    begin
        R.Seed();
        C.OpenNew();
        C.Filter.SetFilter(Flag, 'Yes');
        Got := C.Filter.GetFilter(Flag);
        C.Filter.SetFilter(Flag, 'Yes');
        Got += '|' + C.Filter.GetFilter(Flag);
        C.Close();
        Check(Got, 'Yes|1');
    end;

    // OptionForms_Handed :2740 `c3`: a caption handed by Record.SetFilter reads as the index.
    [Test]
    procedure OptionCaption_Handed()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 List";
    begin
        R.Seed();
        R.SetFilter(OptC, 'Beta');
        P.Trap();
        Page.Run(Page::"TF2 List", R);
        Check(P.Filter.GetFilter(OptC), '1');
    end;

    // OptionForms_TestPageSetFilter :2778 `Beta`.
    [Test]
    procedure OptionCaption_TestPageSetFilter_Caption()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 List";
        Got: Text;
    begin
        R.Seed();
        P.OpenView();
        P.Filter.SetFilter(OptC, 'Beta');
        Got := P.Filter.GetFilter(OptC);
        P.Filter.SetFilter(OptC, 'Beta');
        Got += '|' + P.Filter.GetFilter(OptC);
        P.Close();
        Check(Got, 'Beta|1');
    end;

    // OptionForms_TestPageSetFilter :2778 `Second`: the member's name applies nothing.
    [Test]
    procedure OptionCaption_TestPageSetFilter_MemberName()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 List";
        Got: Text;
    begin
        R.Seed();
        P.OpenView();
        P.Filter.SetFilter(OptC, 'Second');
        Got := P.Filter.GetFilter(OptC);
        P.Close();
        Check(Got, '');
    end;

    // Card_ActionFiltersItsOwnRowAway :2713 `row 2, IdNine`: no row passes, the Card closes.
    [Test]
    procedure CardAction_NoRowLeft_Closes()
    var
        R: Record "TF2 Row";
        C: TestPage "TF2 Card";
    begin
        R.Seed();
        C.OpenView();
        C.IdNine.Invoke();
        Check(ReadCard(C), 'The TestPage is not open.');
    end;

    // Card_ActionFiltersItsOwnRowAway :2713 `row 3, FlagTrue`: the Card lands on the next row that passes.
    [Test]
    procedure CardAction_LandsOnNextRow()
    var
        R: Record "TF2 Row";
        C: TestPage "TF2 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.FlagTrue.Invoke();
        Check(ReadCard(C), '4');
    end;

    local procedure ReadCard(var C: TestPage "TF2 Card"): Text
    var
        Got: Text;
    begin
        if TryReadCard(C, Got) then
            exit(Got);
        exit(GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryReadCard(var C: TestPage "TF2 Card"; var Got: Text)
    begin
        Got := C.IdCtl.Value();
    end;
}

// Shapes round 2 of the probe did not measure: the runner keeps main's answer. Round 3 (HandedFilterCardLanding.al) measures
// the Card landing after OpenEdit and on a Card with row triggers; those two rows land now (differences.tsv).
codeunit 50873 "TF2 Main Tests"
{
    Subtype = Test;

    [Test]
    procedure Worksheet_Handed()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Worksheet";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF2 Worksheet", R);
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure OptionCaptionML_TestPageSetFilter()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 List";
    begin
        R.Seed();
        P.OpenView();
        P.Filter.SetFilter(OptML, '1');
        Error('OBS %1', P.Filter.GetFilter(OptML));
    end;

    [Test]
    procedure Enum_EditableList_BlankLine()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Editable List";
        Rows: Text;
    begin
        R.Seed();
        R.SetRange(Kind, R.Kind::B);
        P.Trap();
        Page.Run(Page::"TF2 Editable List", R);
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        Error('OBS %1', Rows);
    end;

    [Test]
    procedure CardAction_OpenEdit()
    var
        R: Record "TF2 Row";
        C: TestPage "TF2 Card";
    begin
        R.Seed();
        C.OpenEdit();
        C.FlagTrue.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardAction_OnAfterGetRecord()
    var
        R: Record "TF2 Row";
        C: TestPage "TF2 Trigger Card";
    begin
        R.Seed();
        C.OpenView();
        C.FlagTrue.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // An OnOpenPage that set a filter: the Card's view was not the plain one when the action started.
    [Test]
    procedure CardAction_OnOpenPageFilter()
    var
        R: Record "TF2 Row";
        C: TestPage "TF2 OnOpen Card";
    begin
        R.Seed();
        C.OpenView();
        C.FlagTrue.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // A second action: the first one's filter is on the view when the second starts.
    [Test]
    procedure CardAction_AfterAnotherAction()
    var
        R: Record "TF2 Row";
        C: TestPage "TF2 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        C.FlagTrue.Invoke();
        C.IdNine.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // The mark of a temporary page handed a database record: a page whose OnOpenPage filled its temporary table walks it.
    [Test]
    procedure TempFilledList_HandedDatabaseRecord_Walk()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Temp Filled List";
        Rows: Text;
    begin
        R.Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF2 Temp Filled List", R);
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        Error('OBS %1', Rows);
    end;

    // A temporary record handed to the temporary page does not mark it.
    [Test]
    procedure TempList_HandedTemporaryRecord_Walk()
    var
        R: Record "TF2 Row" temporary;
        P: TestPage "TF2 Temp List";
    begin
        R.Id := 5;
        R.Flag := true;
        R.Insert();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF2 Temp List", R);
        Error('OBS %1', P.First());
    end;

    // The mark is cleared at the close: the same page opened by the test walks as main walks it.
    [Test]
    procedure TempList_ClosedThenOpenView_Walk()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Temp List";
    begin
        R.Seed();
        R.SetRange(Flag, false);
        P.Trap();
        Page.Run(Page::"TF2 Temp List", R);
        P.Close();
        P.OpenView();
        Error('OBS %1', P.First());
    end;
}

// A temporary page handed a database record: BC shows the stored rows (HandedFilterPageFacts.al:2377 PT_Reads); the runner
// keeps main's moves (al-runner issue 10166). Alone in its codeunit.
codeunit 50874 "TF2 Refused Tests"
{
    Subtype = Test;

    // HandedFilterPageFacts.al:2377 PT_Reads: BC shows the stored rows 2 and 4 (al-runner issue 10166).
    [Test]
    procedure TempList_HandedDatabaseRecord_Walk()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Temp List";
        Rows: Text;
    begin
        R.Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF2 Temp List", R);
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        if (Rows <> '2,4,') or (P.Filter.GetFilter(Flag) <> '1') then
            Error('got %1 %2', Rows, P.Filter.GetFilter(Flag));
    end;

    // The same refusal at GoToKey (and GoToRecord, which goes through it): BC finds the stored row 2.
    [Test]
    procedure TempList_HandedDatabaseRecord_GoToKey()
    var
        R: Record "TF2 Row";
        P: TestPage "TF2 Temp List";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF2 Temp List", R);
        if not P.GoToKey(2) then
            Error('got no row 2');
    end;
}
