codeunit 69520 "CMFK TT Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallOfAnAppOfUnknownOrderLogsTestType()
    var
        Log: Record "CMFK TT D1 Log";
    begin
        Log.Get('TT');
    end;

    [Test]
    procedure ATestThatReadsNoLogRunsOnHead()
    begin
    end;
}
