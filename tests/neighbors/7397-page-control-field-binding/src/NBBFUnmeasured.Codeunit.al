// The expected values here are not measured. Every test is refused before it reads one.
codeunit 77318 "NB BF Unmeasured"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The page of al-runner issue 7397: a NavigatePage over a temporary table, a CaptionClass procedure and an OnValidate.
    [Test]
    procedure Refused_Wizard_TemporaryTable()
    var
        Seen: Codeunit "NB BF Seen";
        Wizard: TestPage "NB BF Wizard";
    begin
        Wizard.OpenEdit();
        Check('100.00', Wizard.AmountCtl.Value());
        Check('Row Amount Cap', Wizard.AmountCtl.Caption());
        Wizard.AmountCtl.SetValue('42');
        Check('42/42', Seen.Get());
        Check('42.00', Wizard.AmountCtl.Value());
        Wizard.Close();
    end;

    [Test]
    procedure Refused_List_Repeater()
    var
        Rows: TestPage "NB BF List";
    begin
        Seed();
        Rows.OpenView();
        Rows.First();
        Check('rec desc', Rows.DescCtl.Value());
        Check('Row Desc Cap', Rows.DescCtl.Caption());
        Rows.Close();
    end;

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
    procedure Refused_Boolean()
    var
        Card: TestPage "NB BF Boolean";
    begin
        Seed();
        Card.OpenView();
        Check('Yes', Card.ActiveCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_Date()
    var
        Card: TestPage "NB BF Date";
    begin
        Seed();
        Card.OpenView();
        Check('01/02/26', Card.DateCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_Integer()
    var
        Card: TestPage "NB BF Integer";
    begin
        Seed();
        Card.OpenView();
        Check('5', Card.QtyCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Refused_TextVar()
    var
        Card: TestPage "NB BF Text Var";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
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
    procedure Refused_FlowField()
    var
        Card: TestPage "NB BF Flow Field";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.TotalCtl.Value());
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
    procedure Refused_Group()
    var
        Card: TestPage "NB BF Group";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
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
    procedure Refused_ExtBaseVar()
    var
        Card: TestPage "NB BF Ext Base Var";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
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
