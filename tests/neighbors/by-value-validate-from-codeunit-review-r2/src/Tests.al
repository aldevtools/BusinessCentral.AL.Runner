// The page routes the temporary-Rec page cells of corpus PR 2060 measure (65a023b96e, record/filters/ByValueHandOnView.al
// `A_Validate_Proc_TempPageAction_*` :3805-3868): the test's OpenView and a trapped `Page.Run(Id)` without a record. The copy
// is not temporary, with the view of a fresh record over the stored table and the record's fields.
codeunit 51730 "BVR2 Served Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVR2 Log";

    local procedure Seed()
    var
        R: Record "BVR2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'A', 1);
        AddRow(2, 'B', 2);
        AddRow(3, 'C', 1);
        Log.Take();
        Log.SetQueryCloseValidates(false);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[50]; NewKind: Integer)
    var
        R: Record "BVR2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Kind := NewKind;
        R.Insert();
    end;

    local procedure Check(ExpectedId: Integer)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> StrSubstNo('temp=No f={} grp=0 n=3 key=Id asc=Yes id=%1', ExpectedId) then
            Error('got %1', Got);
    end;

    // A_Validate_Proc_TempPageAction_CardGroup0Filter :3868.
    [Test]
    procedure Served_TrappedRunWithoutRecord()
    var
        Card: TestPage "BVR2 Filled Card";
    begin
        Seed();
        Card.Trap();
        Page.Run(Page::"BVR2 Filled Card");
        Card.ValidateCode.Invoke();
        Card.Close();
        Check(7);
    end;

    // The same page and route, `Rec := X` before the Validate (`A_Validate_Proc_TempRec_AssignFromFiltered` :3332 on the
    // page's Rec).
    [Test]
    procedure Served_TrappedRunWithoutRecordAssignThenValidate()
    var
        Card: TestPage "BVR2 Filled Card";
    begin
        Seed();
        Card.Trap();
        Page.Run(Page::"BVR2 Filled Card");
        Card.AssignThenValidate.Invoke();
        Card.Close();
        Check(7);
    end;
    // A codeunit's own temporary record, validated by the codeunit a page action calls: no page holds it
    // (`A_Validate_Proc_HelperCodeunit_TempGroup0FindFirst` :1954; the code that calls the codeunit is not read).
    [Test]
    procedure Served_PageActionCallsHelperOnItsOwnTemp()
    var
        Card: TestPage "BVR2 Filled Card";
    begin
        Seed();
        Card.OpenView();
        Card.HelperValidate.Invoke();
        Card.Close();
        Check(7);
    end;
}

// Shapes no cell measures: the page's Rec of a page opened with a record, also after its own code wrote Rec over. They keep
// main's answer (a codeunit of its own, so that a refusal here flags no test of the cells).
codeunit 51731 "BVR2 Main Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVR2 Log";

    local procedure Seed()
    var
        R: Record "BVR2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'A', 1);
        AddRow(2, 'B', 2);
        AddRow(3, 'C', 1);
        Log.Take();
        Log.SetQueryCloseValidates(false);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[50]; NewKind: Integer)
    var
        R: Record "BVR2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Kind := NewKind;
        R.Insert();
    end;

    local procedure CheckMain(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Expected then
            Error('got %1', Got);
    end;

    local procedure RunPassedCard(var T: Record "BVR2 Row" temporary)
    begin
        Log.FillTemp(T);
        T.SetRange(Kind, 1);
        T.FindFirst();
        Page.Run(Page::"BVR2 Passed Card", T);
    end;

    // The review's shape: a card opened with `Page.Run(Id, TempRec)`, its row deleted, the forced close, a Validate in
    // OnQueryClosePage.
    [Test]
    procedure Main_ForcedCloseValidateInOnQueryClosePage()
    var
        T: Record "BVR2 Row" temporary;
        Card: TestPage "BVR2 Passed Card";
    begin
        Seed();
        Card.Trap();
        RunPassedCard(T);
        Log.SetQueryCloseValidates(true);
        Card.DeleteCurrent.Invoke();
        Log.SetQueryCloseValidates(false);
        CheckMain(StrSubstNo('temp=No f={Kind: 1} grp=0 n=2 key=Id asc=Yes id=%1', 8));
    end;

    [Test]
    procedure Main_PassedRecordValidate()
    var
        T: Record "BVR2 Row" temporary;
        Card: TestPage "BVR2 Passed Card";
    begin
        Seed();
        Card.Trap();
        RunPassedCard(T);
        Card.ValidateCode.Invoke();
        Card.Close();
        CheckMain(StrSubstNo('temp=No f={Kind: 1} grp=0 n=2 key=Id asc=Yes id=%1', 7));
    end;

    [Test]
    procedure Main_PassedRecordAssignThenValidate()
    var
        T: Record "BVR2 Row" temporary;
        Card: TestPage "BVR2 Passed Card";
    begin
        Seed();
        Card.Trap();
        RunPassedCard(T);
        Card.AssignThenValidate.Invoke();
        Card.Close();
        CheckMain(StrSubstNo('temp=No f={Kind: 1} grp=0 n=2 key=Id asc=Yes id=%1', 7));
    end;

    [Test]
    procedure Main_PassedRecordCopyThenValidate()
    var
        T: Record "BVR2 Row" temporary;
        Card: TestPage "BVR2 Passed Card";
    begin
        Seed();
        Card.Trap();
        RunPassedCard(T);
        Card.CopyThenValidate.Invoke();
        Card.Close();
        CheckMain(StrSubstNo('temp=No f={Kind: 1} grp=0 n=2 key=Id asc=Yes id=%1', 7));
    end;

    // A route no cell has: the test's OpenEdit.
    [Test]
    procedure Main_OpenEditValidate()
    var
        Card: TestPage "BVR2 Filled Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.ValidateCode.Invoke();
        Card.Close();
        CheckMain(StrSubstNo('temp=No f={Kind: 1} grp=0 n=2 key=Id asc=Yes id=%1', 7));
    end;
}
