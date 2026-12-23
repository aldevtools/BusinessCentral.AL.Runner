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

    // The page of al-runner issue 7397: a NavigatePage over a temporary table, a CaptionClass procedure and an OnValidate.
    [Test]
    procedure Wizard_TemporaryTable()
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
    procedure List_Repeater()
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
    procedure Card_TableOfAnotherApp()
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
