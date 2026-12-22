// The fourth review of al-runner PR 10503 (corpus PR 2058 at c322d074). A test that checks a value asserts what BC read in a
// cell of that PR; one that ends in Error('OBS ...') is a shape no cell measures and shows what the runner does, so a changed
// answer shows as a difference. Rows 1 to 4: Flag false, true, false, true.
// The Card variants of HandedFilterCardLanding.al (OpenEdit :989, a part :1005, field triggers :1021, Editable = false :1037)
// are measured with the SetRange body only; here they run bodies that move Rec.
codeunit 52040 "TF4 Variant Tests"
{
    Subtype = Test;

    // OpenEdit, SetRange and FindFirst from row 3: Rec's end row 2 passes.
    [Test]
    procedure OpenEdit_FindFirst_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Card";
    begin
        R.Seed();
        C.OpenEdit();
        C.GoToKey(3);
        C.FindFirstAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // OpenEdit, SetRange and Get(1) from row 3: Rec ends on a row that does not pass.
    [Test]
    procedure OpenEdit_GetOne_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Card";
    begin
        R.Seed();
        C.OpenEdit();
        C.GoToKey(3);
        C.GetOne.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PartCard_FindFirst_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Part Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.FindFirstAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PartCard_GetOne_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Part Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.GetOne.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure TriggerCard_GetOne_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Trigger Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.GetOne.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ReadOnlyCard_GetOne_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Read Only Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.GetOne.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}

// A temporary List and the record AL code hands it.
codeunit 52041 "TF4 Temp Tests"
{
    Subtype = Test;

    var
        Seen: Text;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    // HandedFilterPageFacts.al:2373 PT_Reads `ft`: a database record whose view has stored rows; BC reads 1 and walks rows 2 and 4.
    [Test]
    procedure Handed_StoredRows_Run()
    var
        R: Record "TF4 Row";
        P: TestPage "TF4 Temp List";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF4 Temp List", R);
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    // The same handed by Page.RunModal(Id, Rec).
    [Test]
    [HandlerFunctions('ReadFlag')]
    procedure Handed_StoredRows_RunModal()
    var
        R: Record "TF4 Row";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        Page.RunModal(Page::"TF4 Temp List", R);
        Error('OBS %1', Seen);
    end;

    // A database record whose view has no stored row.
    [Test]
    procedure Handed_NoStoredRow_Run()
    var
        R: Record "TF4 Row";
        P: TestPage "TF4 Temp List";
    begin
        R.SeedNoFlag();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF4 Temp List", R);
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    // A temporary page that fills its own table in OnOpenPage.
    [Test]
    procedure Filled_StoredRows_Run()
    var
        R: Record "TF4 Row";
        P: TestPage "TF4 Filled Temp List";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF4 Filled Temp List", R);
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    // HandedFilterSources.al:1644 `SetTableView database record`: the view alone; Flag reads 1.
    [Test]
    procedure SetTableView_DatabaseRecord_Run()
    var
        R: Record "TF4 Row";
        L: Page "TF4 Temp List";
        P: TestPage "TF4 Temp List";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        L.SetTableView(R);
        P.Trap();
        L.Run();
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    // HandedFilterSources.al:1644 `handed temporary record`: Flag reads 1.
    [Test]
    procedure Handed_TemporaryRecord_Run()
    var
        R: Record "TF4 Row";
        TempR: Record "TF4 Row" temporary;
        P: TestPage "TF4 Temp List";
    begin
        R.Seed();
        TempR.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TF4 Temp List", TempR);
        Check(P.Filter.GetFilter(Flag), '1');
    end;

    [ModalPageHandler]
    procedure ReadFlag(var P: TestPage "TF4 Temp List")
    begin
        Seen := P.Filter.GetFilter(Flag);
        P.OK().Invoke();
    end;
}
