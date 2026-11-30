codeunit 69490 "CMFK Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallCountsTheCodeunitsOfAnAppOfUnknownOrder()
    var
        L1: Record "CMFK D1 Log";
    begin
        L1.Get('TESTS');
    end;
}
