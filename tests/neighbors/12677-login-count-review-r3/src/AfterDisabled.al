/// A codeunit that starts from what a Disabled one left: the login of the first one already counted in its data.
table 81308 "LCR Left Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
    }
}

codeunit 81308 "LCR Disabled First"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Test_Left1_Mode()
    var
        LeftRow: Record "LCR Left Row";
        Api: Codeunit "LCR Api";
    begin
        LeftRow."Entry No." := 1;
        LeftRow.Insert();
        if Api.Value('Mode') <> 'again' then
            Error('got %1', Api.Value('Mode'));
    end;
}

codeunit 81309 "LCR After Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    // Must not end with a value.
    [Test]
    procedure Test_Left2_Count()
    var
        LeftRow: Record "LCR Left Row";
        Api: Codeunit "LCR Api";
    begin
        LeftRow.Get(1);
        Error('Count %1', Api.Value('Count'));
    end;
}
