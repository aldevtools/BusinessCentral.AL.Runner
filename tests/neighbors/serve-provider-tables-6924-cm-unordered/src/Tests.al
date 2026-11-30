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

    // A control that reads no row of the tie: main proves no order of D1-D4 and runs no test; head runs it.
    [Test]
    procedure ATestThatReadsNoLogRunsOnHead()
    var
        M: Record "CodeUnit Metadata";
    begin
        M.Get(69490);
    end;
}
