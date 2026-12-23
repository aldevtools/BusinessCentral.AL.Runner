codeunit 79610 "NBL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ws_Validate_1Row()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(1);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_Validate_3Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_Validate_5Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(5);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_Validate_60Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(60);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_ExtensionField_3Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.XHdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure List_Validate_3Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL List";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure ListPlus_Validate_3Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Plus";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure FindPage_Validate_3Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Find";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_Action_3Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Fill.Invoke();
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_NopThenAction_3Rows()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Nop.SetValue('x');
        P.Fill.Invoke();
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_TestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        L.Fill(R);
        if P.First() then Error('First is Yes, Id %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_CodeLeavesViewEmpty_TestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Nop.SetValue('x');
        L.Fill(R);
        if P.First() then Error('First is Yes, Id %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_ActionFills_ActionClears_TestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Fill.Invoke();
        P.Clear.Invoke();
        L.Fill(R);
        if P.First() then Error('First is Yes, Id %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_ValidateFills_ActionClears_TestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        P.Clear.Invoke();
        L.Fill(R);
        if P.First() then Error('First is Yes, Id %1', P.Id.Value());
    end;

    [Test]
    procedure FindPage_CodeLeavesViewEmpty_TestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Find";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Nop.SetValue('x');
        L.Fill(R);
        if P.First() then Error('First is Yes, Id %1', P.Id.Value());
    end;

    [Test]
    procedure List_CodeLeavesViewEmpty_TestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL List";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Nop.SetValue('x');
        L.Fill(R);
        if P.First() then Error('First is Yes, Id %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_TestInserts_ThenPlainField()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        L.Fill(R);
        P.Pln.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_TestInserts_ThenNopValidate()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        L.Fill(R);
        P.Nop.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_PlainField_ThenTestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Pln.SetValue('x');
        L.Fill(R);
        if P.First() then Error('First is Yes, Id %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_ActionFills_TestDeletes_TestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Fill.Invoke();
        R.DeleteAll();
        L.Fill(R);
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    procedure Ws_ValidateFills_TestDeletes_TestInserts()
    var R: Record "NBL Row"; L: Codeunit "NBL Lib"; P: TestPage "NBL Ws";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        R.DeleteAll();
        L.Fill(R);
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;

    [Test]
    [HandlerFunctions('RunHandler')]
    procedure Ws_PageRun_Validate_3Rows()
    var L: Codeunit "NBL Lib";
    begin
        L.Start(3);
        Page.Run(Page::"NBL Ws");
    end;

    [PageHandler]
    procedure RunHandler(var P: TestPage "NBL Ws")
    begin
        P.Hdr.SetValue('x');
        if not P.First() then Error('First is No');
        if P.Id.Value() <> '1' then Error('Id is %1', P.Id.Value());
    end;
}
