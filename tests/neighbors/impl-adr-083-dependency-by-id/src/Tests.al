codeunit 58360 "ARD After By Id Subscriber"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_Pass()
    begin
    end;

    [Test]
    procedure B_Fail()
    begin
        Error('fails on its own');
    end;
}
