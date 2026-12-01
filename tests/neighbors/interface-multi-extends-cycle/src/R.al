interface "IMC A" extends "IMC B"
{
}

interface "IMC B" extends "IMC A"
{
}

codeunit 50001 "IMC Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoInterfacesExtendEachOther()
    begin
    end;
}
