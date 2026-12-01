interface "IMR Base"
{
    procedure First();
}

interface "IMR Derived" extends "IMR Base"
{
    procedure First();
}

codeunit 50000 "IMR Tests"
{
    Subtype = Test;

    [Test]
    procedure DerivedRedeclaresBaseMember()
    begin
    end;
}
