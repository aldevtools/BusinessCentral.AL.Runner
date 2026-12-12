codeunit 81450 "ORE Tests"
{
    Subtype = Test;

    var
        Seed: Codeunit "ORE Seed";

    // Measured cells: served through `opening-row-no-stored-row`.

    [Test]
    [HandlerFunctions('MissingKeyFirstHandler')]
    procedure ListMissingKey_RunModal_First()
    var
        P: Page "ORE List MissingKey";
    begin
        Seed.Seed();
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure MissingKeyFirstHandler(var P: TestPage "ORE List MissingKey")
    begin
        if not P.First() then
            Error('First answered false');
        if P.IdCtl.AsInteger() <> 2 then
            Error('First landed on %1', P.IdCtl.AsInteger());
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('InsideFilterHandler')]
    procedure ReqInsideFilter_FirstThenOK()
    begin
        Seed.Seed();
        Report.RunModal(Report::"ORE Req InsideFilter");
    end;

    [RequestPageHandler]
    procedure InsideFilterHandler(var P: TestRequestPage "ORE Req InsideFilter")
    begin
        if not P.First() then
            Error('First answered false');
        P.OK().Invoke();
    end;

    // The open alone is the assumed step: a helper opens the page and drops its handle, the test passes flagged.

    [Test]
    procedure ListMissingKey_HelperOpensAndDropsTheHandle()
    begin
        Seed.Seed();
        OpenAndDrop();
    end;

    local procedure OpenAndDrop()
    var
        P: TestPage "ORE List MissingKey";
    begin
        P.OpenEdit();
    end;

    // A modal List on a stored key with a value its row does not hold: not measured, refused at the open as on main.

    [Test]
    [HandlerFunctions('UnsavedFirstHandler')]
    procedure ListUnsaved_RunModal_First()
    var
        P: Page "ORE List Unsaved";
    begin
        Seed.Seed();
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure UnsavedFirstHandler(var P: TestPage "ORE List Unsaved")
    begin
        P.First();
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('UnsavedLastHandler')]
    procedure ListUnsaved_RunModal_Last()
    var
        P: Page "ORE List Unsaved";
    begin
        Seed.Seed();
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure UnsavedLastHandler(var P: TestPage "ORE List Unsaved")
    begin
        P.Last();
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('TempUnsavedFirstHandler')]
    procedure TempListUnsaved_RunModal_First()
    var
        P: Page "ORE TempList Unsaved";
    begin
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure TempUnsavedFirstHandler(var P: TestPage "ORE TempList Unsaved")
    begin
        P.First();
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('TempUnsavedLastHandler')]
    procedure TempListUnsaved_RunModal_Last()
    var
        P: Page "ORE TempList Unsaved";
    begin
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure TempUnsavedLastHandler(var P: TestPage "ORE TempList Unsaved")
    begin
        P.Last();
        P.OK().Invoke();
    end;

    // A request page whose start row is outside its filter: not measured, refused at the open as on main.

    [Test]
    [HandlerFunctions('OutsideFilterFirstHandler')]
    procedure ReqOutsideFilter_FirstThenOK()
    begin
        Seed.Seed();
        Report.RunModal(Report::"ORE Req OutsideFilter");
    end;

    [RequestPageHandler]
    procedure OutsideFilterFirstHandler(var P: TestRequestPage "ORE Req OutsideFilter")
    begin
        P.First();
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('OutsideFilterLastHandler')]
    procedure ReqOutsideFilter_LastThenOK()
    begin
        Seed.Seed();
        Report.RunModal(Report::"ORE Req OutsideFilter");
    end;

    [RequestPageHandler]
    procedure OutsideFilterLastHandler(var P: TestRequestPage "ORE Req OutsideFilter")
    begin
        P.Last();
        P.OK().Invoke();
    end;

    // The missing key set by a page extension's OnOpenPage: not measured, refused at the open as on main.

    [Test]
    procedure ListExtOnly_OpenEdit_First()
    var
        P: TestPage "ORE List ExtOnly";
    begin
        Seed.Seed();
        P.OpenEdit();
        P.First();
        P.Close();
    end;

    [Test]
    procedure CardExtOnly_OpenView_Last()
    var
        P: TestPage "ORE Card ExtOnly";
    begin
        Seed.Seed();
        P.OpenView();
        P.Last();
        P.Close();
    end;

    [Test]
    procedure ListBaseAndExt_OpenEdit_First()
    var
        P: TestPage "ORE List BaseAndExt";
    begin
        Seed.Seed();
        P.OpenEdit();
        P.First();
        P.Close();
    end;

    [Test]
    [HandlerFunctions('ExtOnlyModalHandler')]
    procedure ListExtOnly_RunModal_First()
    var
        P: Page "ORE List ExtOnly";
    begin
        Seed.Seed();
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure ExtOnlyModalHandler(var P: TestPage "ORE List ExtOnly")
    begin
        P.First();
        P.OK().Invoke();
    end;
}
