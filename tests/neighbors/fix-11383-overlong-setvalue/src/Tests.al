codeunit 78620 "NB OVL Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "NB OVL Row";
    begin
        Row.DeleteAll();
        Row."No." := 'K1';
        Row.Insert();
        Row."No." := 'K2';
        Row.Insert();
    end;

    local procedure Open(var P: TestPage "NB OVL Card")
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('K1');
    end;

    local procedure Is(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1> got <%2>', Expected, Actual);
    end;

    local procedure LastIs(Code: Text; Part: Text)
    begin
        Is(GetLastErrorCode(), Code);
        if StrPos(GetLastErrorText(), Part) = 0 then
            Error('expected <%1> in <%2>', Part, GetLastErrorText());
    end;

    [Test]
    procedure Served_Plain_Close()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Close();
        LastIs('TestWrapped', 'less than or equal to 10');
        P.Close();
    end;

    [Test]
    procedure Served_Plain_ValueRead()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        P.Plain.SetValue('abcdefghijkl');
        Is(P.Plain.Value(), 'abcdefghijkl');
    end;

    [Test]
    procedure Served_Plain_Next_Stays()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        P.Plain.SetValue('abcdefghijkl');
        Is(Format(P.Next()), Format(false));
        Is(P."No.".Value(), 'K1');
    end;

    [Test]
    procedure Served_Plain_New_Stays()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        P.Plain.SetValue('abcdefghijkl');
        P.New();
        Is(P."No.".Value(), 'K1');
    end;

    [Test]
    procedure Served_Plain_Action_NotRun()
    var
        P: TestPage "NB OVL Card";
        Row: Record "NB OVL Row";
    begin
        Open(P);
        P.Plain.SetValue('abcdefghijkl');
        P.Act.Invoke();
        Row.Get('K1');
        Is(Row.Other, '');
    end;

    [Test]
    [HandlerFunctions('PlainOk')]
    procedure Served_Modal_OK_NoError()
    var
        Row: Record "NB OVL Row";
    begin
        Seed();
        Row.Get('K1');
        Page.RunModal(Page::"NB OVL Card", Row);
        Row.Get('K1');
        Is(Row.Plain, '');
    end;

    [ModalPageHandler]
    procedure PlainOk(var P: TestPage "NB OVL Card")
    begin
        P.Plain.SetValue('abcdefghijkl');
        P.OK().Invoke();
    end;

    [Test]
    procedure Served_PageVarCode_UpperCased()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        asserterror P.VarCode.SetValue('abcdefghijkl');
        LastIs('TestValidation', 'Value: ABCDEFGHIJKL');
    end;

    [Test]
    procedure Served_NumericTableField_Letters()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        asserterror P.Numr.SetValue('abcdefghijkl');
        Is(GetLastErrorCode(), 'TestValidation');
        if StrPos(GetLastErrorText(), 'length of the string') > 0 then
            Error('length message');
    end;

    [Test]
    procedure Served_Part_HostSetValue_Fails()
    var
        H: TestPage "NB OVL Host";
    begin
        Seed();
        H.OpenEdit();
        H.Lines.First();
        H.Lines.Plain.SetValue('abcdefghijkl');
        asserterror H.Other.SetValue('x');
        LastIs('TestValidation', 'less than or equal to 10');
    end;

    [Test]
    procedure Served_NoSource_GlobalRecCode_Lower()
    var
        P: TestPage "NB OVL No Source";
    begin
        P.OpenEdit();
        asserterror P.GCode.SetValue('abcdefghijkl');
        LastIs('TestValidation', 'Value: ABCDEFGHIJKL');
    end;

    [Test]
    procedure Main_NoSource_GlobalRecCode_Upper()
    var
        P: TestPage "NB OVL No Source";
    begin
        P.OpenEdit();
        asserterror P.GCode.SetValue('ABCDEFGHIJKL');
        LastIs('TestValidation', 'Value: ABCDEFGHIJKL');
    end;

    [Test]
    procedure Main_Validated_FailsAtSetValue()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        asserterror P.Trig.SetValue('abcdefghijkl');
        LastIs('TestValidation', 'less than or equal to 10');
    end;

    [Test]
    procedure Main_KeyFieldCode()
    var
        P: TestPage "NB OVL Card";
    begin
        Seed();
        P.OpenNew();
        asserterror P."No.".SetValue('abcdefghijkl');
        Is(GetLastErrorCode(), 'StringLengthExceeded');
    end;

    [Test]
    procedure Main_NonTextArg_CloseFails()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        P.Tiny.SetValue(12345);
        asserterror P.Close();
        LastIs('TestWrapped', 'less than or equal to 2');
    end;

    [Test]
    procedure Main_SecondHeldControl_Fails()
    var
        P: TestPage "NB OVL Card";
    begin
        Open(P);
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Other.SetValue('abcdefghijkl');
        LastIs('TestValidation', 'less than or equal to 10');
    end;

    [Test]
    [HandlerFunctions('RequestText')]
    procedure Main_RequestPage_VarText()
    begin
        Report.Run(Report::"NB OVL Report");
    end;

    [RequestPageHandler]
    procedure RequestText(var P: TestRequestPage "NB OVL Report")
    begin
        asserterror P.VarText.SetValue('abcdefghijkl');
        LastIs('TestValidation', 'less than or equal to 10');
    end;

    [Test]
    [HandlerFunctions('RequestCode')]
    procedure Main_RequestPage_VarCode()
    begin
        Report.Run(Report::"NB OVL Report");
    end;

    [RequestPageHandler]
    procedure RequestCode(var P: TestRequestPage "NB OVL Report")
    begin
        asserterror P.VarCode.SetValue('abcdefghijkl');
        Is(GetLastErrorCode(), 'StringLengthExceeded');
    end;

    [Test]
    [HandlerFunctions('RequestGlobalUpper')]
    procedure Main_RequestPage_GlobalRecCode_Upper()
    begin
        Report.Run(Report::"NB OVL Report");
    end;

    [RequestPageHandler]
    procedure RequestGlobalUpper(var P: TestRequestPage "NB OVL Report")
    begin
        asserterror P.GCode.SetValue('ABCDEFGHIJKL');
        LastIs('TestValidation', 'Value: ABCDEFGHIJKL');
    end;

    [Test]
    [HandlerFunctions('RequestGlobalLower')]
    procedure Refused_RequestPage_GlobalRecCode_Lower()
    begin
        Report.Run(Report::"NB OVL Report");
    end;

    [RequestPageHandler]
    procedure RequestGlobalLower(var P: TestRequestPage "NB OVL Report")
    begin
        asserterror P.GCode.SetValue('abcdefghijkl');
    end;
}
