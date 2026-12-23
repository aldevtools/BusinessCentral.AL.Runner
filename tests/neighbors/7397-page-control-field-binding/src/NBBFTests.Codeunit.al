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
