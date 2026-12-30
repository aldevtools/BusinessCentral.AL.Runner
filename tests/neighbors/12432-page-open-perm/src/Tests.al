codeunit 50100 "NP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    local procedure Arrange()
    var Row: Record "NP Row"; Extra: Record "NP Extra";
    begin
        Row.DeleteAll(); Extra.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Extra.Code := 'A'; Extra.Insert();
        Commit();
        ClearLastError();
        Mock.Start();
        Mock.Set('NP DENY');
    end;

    local procedure Denied()
    var C: Text;
    begin
        C := GetLastErrorCode();
        Mock.Stop();
        if C <> 'DB:ClientReadDenied' then
            Error('code %1: %2', C, GetLastErrorText());
    end;

    [Test]
    procedure RunListFromProcedure()
    var P: TestPage "NP List";
    begin
        Arrange();
        asserterror RunList(P);
        Denied();
    end;

    local procedure RunList(var P: TestPage "NP List")
    begin
        P.Trap();
        Page.Run(Page::"NP List");
    end;

    [Test]
    procedure RunCardFromProcedure()
    var P: TestPage "NP Card";
    begin
        Arrange();
        asserterror RunCard(P);
        Denied();
    end;

    local procedure RunCard(var P: TestPage "NP Card")
    begin
        P.Trap();
        Page.Run(Page::"NP Card");
    end;

    [Test]
    procedure RunExtFromProcedure()
    var P: TestPage "NP Ext";
    begin
        Arrange();
        asserterror RunExt(P);
        Denied();
    end;

    local procedure RunExt(var P: TestPage "NP Ext")
    begin
        P.Trap();
        Page.Run(Page::"NP Ext");
    end;

    [Test]
    procedure RunSubFromProcedure()
    var P: TestPage "NP Sub";
    begin
        Arrange();
        asserterror RunSub(P);
        Denied();
    end;

    local procedure RunSub(var P: TestPage "NP Sub")
    begin
        P.Trap();
        Page.Run(Page::"NP Sub");
    end;

    [Test]
    procedure RunSheetFromProcedure()
    var P: TestPage "NP Sheet";
    begin
        Arrange();
        asserterror RunSheet(P);
        Denied();
    end;

    local procedure RunSheet(var P: TestPage "NP Sheet")
    begin
        P.Trap();
        Page.Run(Page::"NP Sheet");
    end;

    [Test]
    procedure RunTempFromProcedure()
    var P: TestPage "NP Temp";
    begin
        Arrange();
        asserterror RunTemp(P);
        Denied();
    end;

    local procedure RunTemp(var P: TestPage "NP Temp")
    begin
        P.Trap();
        Page.Run(Page::"NP Temp");
    end;

    [Test]
    procedure RunCaptionMlFromProcedure()
    var P: TestPage "NP CaptionML";
    begin
        Arrange();
        asserterror RunCaptionMl(P);
        Denied();
    end;

    local procedure RunCaptionMl(var P: TestPage "NP CaptionML")
    begin
        P.Trap();
        Page.Run(Page::"NP CaptionML");
    end;

    [Test]
    procedure RunInTestFrame()
    var P: TestPage "NP List";
    begin
        Arrange();
        asserterror begin
            P.Trap();
            Page.Run(Page::"NP List");
        end;
        Denied();
    end;

    [Test]
    procedure RunHandedRecordFromProcedure()
    var P: TestPage "NP List";
    begin
        Arrange();
        asserterror RunHanded(P);
        Denied();
    end;

    local procedure RunHanded(var P: TestPage "NP List")
    var Row: Record "NP Row";
    begin
        P.Trap();
        Page.Run(Page::"NP List", Row);
    end;

    [Test]
    procedure OpenViewFromProcedure()
    var P: TestPage "NP List";
    begin
        Arrange();
        asserterror View(P);
        Denied();
    end;

    local procedure View(var P: TestPage "NP List")
    begin
        P.OpenView();
    end;

    [Test]
    procedure OpenNewFromProcedure()
    var P: TestPage "NP Card";
    begin
        Arrange();
        asserterror New(P);
        Denied();
    end;

    local procedure New(var P: TestPage "NP Card")
    begin
        P.OpenNew();
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure RunModalFromProcedure()
    begin
        Arrange();
        asserterror Modal();
        Denied();
        Page.RunModal(Page::"NP List");
    end;

    local procedure Modal()
    begin
        Page.RunModal(Page::"NP List");
    end;

    [ModalPageHandler]
    procedure ModalHandler(var P: TestPage "NP List")
    begin
    end;

    [Test]
    procedure TryFunctionCatches()
    var P: TestPage "NP List";
    begin
        Arrange();
        if TryRun(P) then
            Error('opened');
        Denied();
    end;

    [TryFunction]
    local procedure TryRun(var P: TestPage "NP List")
    begin
        P.Trap();
        Page.Run(Page::"NP List");
    end;

    [Test]
    procedure CodeunitRunUsedResultCatches()
    var P: TestPage "NP List";
    begin
        Arrange();
        P.Trap();
        if Codeunit.Run(Codeunit::"NP Opener") then
            Error('opened');
        Denied();
    end;

    [Test]
    procedure LaterNextFromProcedure()
    var P: TestPage "NP Later"; Row: Record "NP Row"; Extra: Record "NP Extra";
    begin
        Arrange();
        Mock.Stop();
        Row.Code := 'B'; Row.Insert();
        Extra.Code := 'B'; Extra.Insert();
        Commit();
        Mock.Start();
        Mock.Set('NP DENY');
        asserterror Move(P);
        Denied();
    end;

    local procedure Move(var P: TestPage "NP Later")
    begin
        P.OpenView();
        P.Next();
    end;

    [Test]
    procedure CardVariableRunFromProcedure()
    var P: TestPage "NP Card";
    begin
        Arrange();
        asserterror CardRun(P);
        Denied();
    end;

    local procedure CardRun(var P: TestPage "NP Card")
    var Opening: Page "NP Card";
    begin
        P.Trap();
        Opening.Run();
    end;

    [Test]
    procedure SetRecordRunFromProcedure()
    var P: TestPage "NP List";
    begin
        Arrange();
        asserterror SetRecordRun(P);
        Denied();
    end;

    local procedure SetRecordRun(var P: TestPage "NP List")
    var Opening: Page "NP List"; Row: Record "NP Row";
    begin
        P.Trap();
        Opening.SetRecord(Row);
        Opening.Run();
    end;

    [Test]
    procedure OpenEditFromProcedure()
    var P: TestPage "NP List";
    begin
        Arrange();
        asserterror Edit(P);
        Denied();
    end;

    local procedure Edit(var P: TestPage "NP List")
    begin
        P.OpenEdit();
    end;

    [Test]
    procedure TryFunctionCatchesOpenEdit()
    var P: TestPage "NP List";
    begin
        Arrange();
        if TryEdit(P) then
            Error('opened');
        Denied();
    end;

    [TryFunction]
    local procedure TryEdit(var P: TestPage "NP List")
    begin
        P.OpenEdit();
    end;

    [Test]
    procedure NestedOpenFromOnOpenPage()
    var Outer: TestPage "NP Outer"; P: TestPage "NP List";
    begin
        Arrange();
        asserterror Nested(Outer, P);
        Denied();
    end;

    local procedure Nested(var Outer: TestPage "NP Outer"; var P: TestPage "NP List")
    begin
        P.Trap();
        Outer.OpenView();
    end;

    [Test]
    procedure OpenFromAPageProcedure()
    var P: TestPage "NP List";
    begin
        Arrange();
        asserterror PageProcedure(P);
        Denied();
    end;

    local procedure PageProcedure(var P: TestPage "NP List")
    var Outer: Page "NP Outer";
    begin
        P.Trap();
        Outer.OpenList();
    end;
}
