codeunit 77317 "NB BF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Card_NoVariableOfThatName()
    var
        Card: TestPage "NB BF No Clash";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Card_ReadAndWrite()
    var
        Row: Record "NB BF Row";
        Card: TestPage "NB BF Card";
    begin
        Seed();
        Card.OpenEdit();
        Check('100.00', Card.AmountCtl.Value());
        Check('Row Amount Cap', Card.AmountCtl.Caption());
        Card.AmountCtl.SetValue('42');
        Card.UnitCtl.SetValue('TYPU');
        Card.Close();
        Row.Get('R1');
        Check('42/TYPU', Format(Row.Amount) + '/' + Row."Unit Code");
    end;

    // The page of al-runner issue 7397: a NavigatePage over a temporary table, a CaptionClass procedure and an OnValidate.
    [Test]
    procedure Assumed_Wizard_TemporaryTable()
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
    procedure Assumed_List_Repeater()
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
    procedure Assumed_Boolean()
    var
        Card: TestPage "NB BF Boolean";
    begin
        Seed();
        Card.OpenView();
        Check('Yes', Card.ActiveCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Assumed_Date()
    var
        Card: TestPage "NB BF Date";
    begin
        Seed();
        Card.OpenView();
        Check('1/2/2026', Card.DateCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Assumed_Integer()
    var
        Card: TestPage "NB BF Integer";
    begin
        Seed();
        Card.OpenView();
        Check('5', Card.QtyCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Assumed_TextVar()
    var
        Card: TestPage "NB BF Text Var";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Assumed_FlowField()
    var
        Card: TestPage "NB BF Flow Field";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.TotalCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Assumed_Group()
    var
        Card: TestPage "NB BF Group";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
    end;

    [Test]
    procedure Assumed_ExtBaseVar()
    var
        Card: TestPage "NB BF Ext Base Var";
    begin
        Seed();
        Card.OpenView();
        Check('100.00', Card.AmountCtl.Value());
        Card.Close();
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
