interface "IMM Iface"
{
    procedure Do();
}

codeunit 50000 "IMM Impl" implements "IMM Iface"
{
}

codeunit 50001 "IMM Tests"
{
    Subtype = Test;

    [Test]
    procedure ImplementationLacksTheMember()
    begin
    end;
}
