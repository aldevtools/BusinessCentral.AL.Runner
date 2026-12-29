codeunit 78667 "Neighbors BE Write Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('AddInPage')]
    procedure VetoedWrite_PageRunHandler()
    begin
        Seed();
        asserterror Page.Run(Page::"Neighbors BE VList");
        CheckCode('TestValidation');
        CheckNotStored(1);
    end;

    [Test]
    [HandlerFunctions('AddInModal')]
    procedure VetoedWrite_ModalByVariable()
    var
        L: Page "Neighbors BE VList";
    begin
        Seed();
        asserterror L.RunModal();
        CheckCode('TestValidation');
        CheckNotStored(1);
    end;

    [Test]
    [HandlerFunctions('AddInModal')]
    procedure VetoedWrite_LookupByVariable()
    var
        L: Page "Neighbors BE VList";
    begin
        Seed();
        L.LookupMode(true);
        L.RunModal();
        CheckNotStored(1);
    end;

    [Test]
    [HandlerFunctions('CatchInPage')]
    procedure VetoedWrite_HandlerCatches()
    begin
        Seed();
        Page.Run(Page::"Neighbors BE VList");
        CheckNotStored(1);
    end;

    [Test]
    procedure VetoedWrite_TempScopeEnd()
    begin
        Seed();
        asserterror TempScope();
        CheckCode('DB:RecordNotFound');
    end;

    [Test]
    procedure StoredKey_AtTheWrite()
    var
        P: TestPage "Neighbors BE VCard";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(2);
        asserterror P.Name.SetValue('b');
        CheckCode('TestValidation');
        P.Close();
    end;

    [Test]
    procedure VetoedWrite_OnValidateRaises()
    var
        P: TestPage "Neighbors BE VBoom";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(1);
        asserterror P.Name.SetValue('b');
        CheckCode('TestValidation');
        P.Close();
        CheckNotStored(1);
    end;

    [Test]
    procedure VetoedWrite_KeyRefused()
    var
        P: TestPage "Neighbors BE VBoom";
    begin
        Seed();
        P.OpenNew();
        asserterror P.Id.SetValue(9);
        asserterror P.Name.SetValue('b');
        CheckCode('TestValidation');
        P.Close();
    end;

    [Test]
    procedure VetoedModify_NamedPrevious()
    var
        P: TestPage "Neighbors BE VNamed";
    begin
        Seed();
        P.OpenEdit();
        P.Name.SetValue('b');
        P.Next();
        P.Previous();
        if P.Name.Value() <> 'b' then
            Error('Previous shows %1', P.Name.Value());
        P.Close();
    end;

    [Test]
    procedure VetoedModify_NamedExitPrevious()
    var
        P: TestPage "Neighbors BE VNamedExit";
    begin
        Seed();
        P.OpenEdit();
        P.Name.SetValue('b');
        P.Next();
        P.Previous();
    end;

    local procedure TempScope()
    var
        P: TestPage "Neighbors BE VTemp";
    begin
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
    end;

    [PageHandler]
    procedure AddInPage(var P: TestPage "Neighbors BE VList")
    begin
        P.New();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
    end;

    [ModalPageHandler]
    procedure AddInModal(var P: TestPage "Neighbors BE VList")
    begin
        P.New();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.OK().Invoke();
    end;

    [PageHandler]
    procedure CatchInPage(var P: TestPage "Neighbors BE VList")
    begin
        P.New();
        P.Id.SetValue(1);
        asserterror P.Name.SetValue('b');
    end;

    local procedure Seed()
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.DeleteAll();
        Row.Id := 2;
        Row.Name := 'a';
        Row.Insert();
        Row.Id := 3;
        Row.Name := 'c';
        Row.Insert();
        Commit();
    end;

    local procedure CheckCode(Expected: Text)
    begin
        if GetLastErrorCode() <> Expected then
            Error('error %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure CheckNotStored(Id: Integer)
    var
        Row: Record "Neighbors BE Row";
    begin
        if Row.Get(Id) then
            Error('row %1 is stored', Id);
    end;
}
