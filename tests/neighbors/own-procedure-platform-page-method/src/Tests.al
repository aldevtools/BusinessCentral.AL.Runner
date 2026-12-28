// One test per cell. The expected text is 'own' when the own procedure runs, '' when the platform method runs,
// 'ui' when the platform Run or RunModal reaches a page handler.

codeunit 50120 "NB12339 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB12339 Log";

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got [%1] expected [%2]', Actual, Expected);
    end;

    local procedure Prepare(Cell: Integer)
    var
        Row: Record "NB12339 Row";
    begin
        Row.DeleteAll();
        Row.PK := 1;
        Row.Insert();
        Log.Take();
        Log.SetCell(Cell);
    end;

    local procedure RunLocal(Cell: Integer): Text
    var
        Page_: TestPage "NB12339 Local";
    begin
        Prepare(Cell);
        Page_.OpenView();
        Page_.Go.Invoke();
        exit(Log.Take());
    end;

    [Test]
    procedure Local_01_CurrPage_SaveRecord()
    begin
        Check(RunLocal(1), '');
    end;

    [Test]
    procedure Local_02_CurrPage_Update()
    begin
        Check(RunLocal(2), '');
    end;

    [Test]
    procedure Local_04_CurrPage_SetSelectionFilter()
    begin
        Check(RunLocal(4), '');
    end;

    [Test]
    procedure Local_05_CurrPage_ObjectId()
    begin
        Check(RunLocal(5), '');
    end;

    [Test]
    procedure Local_08_CurrPage_Close()
    begin
        Check(RunLocal(8), 'own');
    end;

    [Test]
    procedure Local_09_CurrPage_SetTableView()
    begin
        Check(RunLocal(9), 'own');
    end;

    [Test]
    procedure Local_10_CurrPage_SetRecord()
    begin
        Check(RunLocal(10), 'own');
    end;

    [Test]
    procedure Local_11_CurrPage_GetRecord()
    begin
        Check(RunLocal(11), 'own');
    end;

    [Test]
    procedure Local_12_Bare_SaveRecord()
    begin
        Check(RunLocal(12), 'own');
    end;

    [Test]
    procedure Local_13_Bare_Update()
    begin
        Check(RunLocal(13), 'own');
    end;

    [Test]
    procedure Local_15_Bare_Close()
    begin
        Check(RunLocal(15), 'own');
    end;

    [Test]
    procedure Local_16_Bare_SetSelectionFilter()
    begin
        Check(RunLocal(16), 'own');
    end;

    [Test]
    procedure Local_17_Bare_ObjectId()
    begin
        Check(RunLocal(17), 'own');
    end;

    [Test]
    procedure Local_18_Bare_Run()
    begin
        Check(RunLocal(18), 'own');
    end;

    [Test]
    procedure Local_19_Bare_RunModal()
    begin
        Check(RunLocal(19), 'own');
    end;

    local procedure RunAccess(Cell: Integer): Text
    var
        Page_: TestPage "NB12339 Access";
    begin
        Prepare(Cell);
        Page_.OpenView();
        Page_.Go.Invoke();
        exit(Log.Take());
    end;

    [Test]
    procedure Access_Public_CurrPage_SaveRecord()
    begin
        Check(RunAccess(1), '');
    end;

    [Test]
    procedure Access_Internal_CurrPage_Update()
    begin
        Check(RunAccess(2), '');
    end;

    [Test]
    procedure Access_Protected_CurrPage_SetSelectionFilter()
    begin
        Check(RunAccess(3), '');
    end;

    [Test]
    procedure Access_PageVariable_SaveRecord()
    var
        Variable: Page "NB12339 Access";
    begin
        Prepare(0);
        Variable.SaveRecord();
        Check(Log.Take(), 'own');
    end;

    [Test]
    procedure Access_PageVariable_Update()
    var
        Variable: Page "NB12339 Access";
    begin
        Prepare(0);
        Variable.Update();
        Check(Log.Take(), 'own');
    end;

    local procedure RunList(Cell: Integer): Text
    var
        Page_: TestPage "NB12339 List";
    begin
        Prepare(Cell);
        Page_.OpenView();
        Page_.Go.Invoke();
        exit(Log.Take());
    end;

    [Test]
    procedure NoParentheses_SaveRecord()
    begin
        Check(RunList(1), '');
    end;

    [Test]
    procedure NoParentheses_Update()
    begin
        Check(RunList(2), '');
    end;

    [Test]
    procedure NoParentheses_ObjectId()
    begin
        Check(RunList(3), '');
    end;

    [Test]
    procedure NoParentheses_Close()
    begin
        Check(RunList(4), 'own');
    end;

    local procedure RunExtension(Cell: Integer): Text
    var
        Page_: TestPage "NB12339 In Extension";
    begin
        Prepare(Cell);
        Page_.OpenView();
        Page_.GoExt.Invoke();
        exit(Log.Take());
    end;

    [Test]
    procedure Extension_01_CurrPage_SaveRecord()
    begin
        Check(RunExtension(1), '');
    end;

    [Test]
    procedure Extension_02_CurrPage_Update()
    begin
        Check(RunExtension(2), '');
    end;

    [Test]
    procedure Extension_04_CurrPage_Close()
    begin
        Check(RunExtension(4), '');
    end;

    [Test]
    procedure Extension_05_CurrPage_SetSelectionFilter()
    begin
        Check(RunExtension(5), '');
    end;

    [Test]
    procedure Extension_06_CurrPage_ObjectId()
    begin
        Check(RunExtension(6), '');
    end;

    [Test]
    procedure Extension_08_Bare_SaveRecord()
    begin
        Check(RunExtension(8), 'own');
    end;

    local procedure RunProtectedBase(Cell: Integer): Text
    var
        Page_: TestPage "NB12339 Protected In Base";
    begin
        Prepare(Cell);
        Page_.OpenView();
        Page_.GoExt.Invoke();
        exit(Log.Take());
    end;

    [Test]
    procedure ProtectedBase_CurrPage_SaveRecord()
    begin
        Check(RunProtectedBase(1), '');
    end;

    [Test]
    procedure ProtectedBase_CurrPage_Update()
    begin
        Check(RunProtectedBase(2), '');
    end;

    [Test]
    procedure ProtectedBase_CurrPage_Close()
    begin
        Check(RunProtectedBase(3), '');
    end;

    [Test]
    procedure ProtectedBase_Bare_SaveRecord()
    begin
        Check(RunProtectedBase(4), 'base');
    end;

    [Test]
    procedure Unmeasured_OtherSignature_CurrPage_SaveRecord_Measured()
    var
        Page_: TestPage "NB12339 Other Signature";
    begin
        // Measured: an own procedure with one more parameter leaves the platform method.
        Prepare(0);
        Page_.OpenView();
        Page_.Go.Invoke();
        Check(Log.Take(), '');
    end;

    [Test]
    procedure Unmeasured_TwoProcedures()
    var
        Page_: TestPage "NB12339 Two Procedures";
    begin
        Prepare(0);
        Page_.OpenView();
        Page_.Go.Invoke();
        Check(Log.Take(), 'own');
    end;

    [Test]
    procedure Unmeasured_AttributedProcedure()
    var
        Page_: TestPage "NB12339 Attributed";
    begin
        Prepare(0);
        Page_.OpenView();
        Page_.Go.Invoke();
        Check(Log.Take(), 'own');
    end;

    local procedure RunBaseAccess(Cell: Integer): Text
    var
        Page_: TestPage "NB12339 Base Access";
    begin
        Prepare(Cell);
        Page_.OpenView();
        Page_.GoExt.Invoke();
        exit(Log.Take());
    end;

    [Test]
    procedure Unmeasured_ExtensionCallsPublicBase()
    begin
        Check(RunBaseAccess(1), 'base');
    end;

    [Test]
    procedure Unmeasured_ExtensionCallsInternalBase()
    begin
        Check(RunBaseAccess(2), 'base');
    end;

    [Test]
    procedure Unmeasured_ExtensionOwnPublic()
    begin
        Check(RunBaseAccess(3), 'own');
    end;

    [Test]
    procedure Pinned_ListPartInternal_SaveRecord()
    var
        Host: TestPage "NB12339 Part Host";
    begin
        Prepare(0);
        Host.OpenView();
        Host.Lines.Go.Invoke();
        Check(Log.Take(), '');
    end;

    [Test]
    procedure Kept_ListPartInternalReturnValue_SaveRecord()
    var
        Host: TestPage "NB12339 Return Host";
    begin
        Prepare(0);
        Host.OpenView();
        Host.Lines.Go.Invoke();
        Check(Log.Take(), '');
    end;

    [Test]
    procedure Kept_ListPartInternalTwoProcedures_SaveRecord()
    var
        Host: TestPage "NB12339 Two Host";
    begin
        Prepare(0);
        Host.OpenView();
        Host.Lines.Go.Invoke();
        Check(Log.Take(), '');
    end;

    local procedure RunIntegerArgument(Cell: Integer): Text
    var
        Page_: TestPage "NB12339 Integer Argument";
    begin
        Prepare(Cell);
        Page_.OpenView();
        Page_.Go.Invoke();
        exit(Log.Take());
    end;

    [Test]
    procedure Unmeasured_CurrPage_UpdateInteger()
    begin
        Check(RunIntegerArgument(1), 'own');
    end;

    [Test]
    procedure Unmeasured_Bare_UpdateInteger()
    begin
        Check(RunIntegerArgument(2), 'own');
    end;

    // Declared last: main refuses these three calls, and a refused test flags the tests that run after it.
    [Test]
    procedure Local_03_CurrPage_UpdateFalse()
    var
        Page_: TestPage "NB12339 Local";
    begin
        Prepare(0);
        Page_.OpenView();
        Page_.GoFalse.Invoke();
        Check(Log.Take(), '');
    end;

    [Test]
    procedure Local_14_Bare_UpdateFalse()
    var
        Page_: TestPage "NB12339 Local";
    begin
        Prepare(0);
        Page_.OpenView();
        Page_.GoBareFalse.Invoke();
        Check(Log.Take(), '');
    end;

    [Test]
    procedure Extension_03_CurrPage_UpdateFalse()
    var
        Page_: TestPage "NB12339 In Extension";
    begin
        Prepare(0);
        Page_.OpenView();
        Page_.GoExtFalse.Invoke();
        Check(Log.Take(), '');
    end;

}

// The platform Run and RunModal of an open page: a codeunit of their own, the runner refuses them.
codeunit 50121 "NB12339 Run Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB12339 Log";

    local procedure RunLocal(Cell: Integer)
    var
        Page_: TestPage "NB12339 Local";
    begin
        Log.Take();
        Log.SetCell(Cell);
        Page_.OpenView();
        Page_.Go.Invoke();
    end;

    local procedure CheckUi()
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> 'ui' then
            Error('got [%1] expected [ui]', Actual);
    end;

    [Test]
    [HandlerFunctions('LocalPageHandler')]
    procedure Local_06_CurrPage_Run()
    begin
        RunLocal(6);
        CheckUi();
    end;

    [Test]
    [HandlerFunctions('LocalModalPageHandler')]
    procedure Local_07_CurrPage_RunModal()
    begin
        RunLocal(7);
        CheckUi();
    end;

    [Test]
    [HandlerFunctions('ExtensionPageHandler')]
    procedure Extension_07_CurrPage_Run()
    var
        Page_: TestPage "NB12339 In Extension";
    begin
        Log.Take();
        Log.SetCell(7);
        Page_.OpenView();
        Page_.GoExt.Invoke();
        CheckUi();
    end;

    [PageHandler]
    procedure LocalPageHandler(var Opened: TestPage "NB12339 Local")
    begin
        Log.Add('ui');
    end;

    [ModalPageHandler]
    procedure LocalModalPageHandler(var Opened: TestPage "NB12339 Local")
    begin
        Log.Add('ui');
    end;

    [PageHandler]
    procedure ExtensionPageHandler(var Opened: TestPage "NB12339 In Extension")
    begin
        Log.Add('ui');
    end;
}

// Refused before and after: a codeunit of its own, so that no other cell runs after a refused test.
codeunit 50122 "NB12339 Kept Refusal Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Kept_CardInternalReturnValue_SaveRecord()
    var
        Page_: TestPage "NB12339 Return Card";
    begin
        Page_.OpenView();
        Page_.Go.Invoke();
    end;
}
