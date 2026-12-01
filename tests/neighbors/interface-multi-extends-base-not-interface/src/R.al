codeunit 50002 "IMB Plain"
{
}

interface "IMB Derived" extends "IMB Plain"
{
}

codeunit 50001 "IMB Tests"
{
    Subtype = Test;

    [Test]
    procedure BaseIsACodeunit()
    begin
    end;
}
