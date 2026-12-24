// The expected values here are not measured. Every test is refused before it reads one.
codeunit 77318 "NB BF Unmeasured"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_Card_TableOfAnotherApp()
    var
        Row: Record "NB BF Other Row";
        Card: TestPage "NB BF Other App Table";
    begin
        Row.DeleteAll();
        Row."No." := 'O1';
        Row.Amount := 8;
        Row.Insert();
        Card.OpenView();
        Check('8.00', Card.AmountCtl.Value());
        Check('Other Amount Cap', Card.AmountCtl.Caption());
        Card.Close();
    end;

    [Test]
    procedure Refused_ArrayVar()
    var
        Card: TestPage "NB BF Array Var";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_LabelVar()
    var
        Card: TestPage "NB BF Label Var";
    begin
        Seed();
        Card.OpenView();
        Check('rec desc', Card.DescCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_ExtField()
    var
        Card: TestPage "NB BF Ext Field";
    begin
        Seed();
        Card.OpenView();
        Check('7.00', Card.ExtCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_NoPageType()
    var
        Card: TestPage "NB BF No Page Type";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_Protected()
    var
        Card: TestPage "NB BF Protected";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_ExtOwnVar()
    var
        Card: TestPage "NB BF Ext Own Var";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_NestedGroup_TemporaryTable()
    var
        Card: TestPage "NB BF Nested Temp";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_Grid()
    var
        Card: TestPage "NB BF Grid";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_TableExtensionProcedure()
    var
        Card: TestPage "NB BF Table Ext Proc";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_PageExtensionProcedure()
    var
        Card: TestPage "NB BF Page Ext Proc";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_ProcedureOfAnotherPageExtension()
    var
        Card: TestPage "NB BF Other Ext Proc";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_PageExtensionVariable()
    var
        Card: TestPage "NB BF Page Ext Var";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_VariableOfAnotherPageExtension()
    var
        Card: TestPage "NB BF Other Ext Var";
    begin
        Seed();
        Card.OpenView();
        Check('RECU', Card.UnitCtl.Value());
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure Refused_RequestPage()
    begin
        Seed();
        Commit();
        Report.Run(Report::"NB BF Request");
    end;

    [RequestPageHandler]
    procedure RequestHandler(var RequestPage: TestRequestPage "NB BF Request")
    begin
        Check('100.00', RequestPage.AmountCtl.Value());
        RequestPage.OK().Invoke();
    end;

    local procedure Seed()
    var
        Row: Record "NB BF Row";
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Insert(true);
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
