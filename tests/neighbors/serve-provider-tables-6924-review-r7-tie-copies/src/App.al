codeunit 69600 "CMFK R7 Tests"
{
    Subtype = Test;

    local procedure TestSessionTestType(): Text
    var
        M: Record "CodeUnit Metadata";
    begin
        M.Get(69611);
        exit(Format(M.TestType));
    end;

    [Test]
    procedure CopyByAssign()
    var
        Log: Record "CMFK R7 D1 Log";
    begin
        Log.Get('ASSIGN');
        if Log.Value <> TestSessionTestType() then
            Error('TestType in install: %1, in the test session: %2', Log.Value, TestSessionTestType());
    end;

    [Test]
    procedure CopyByTransferFields()
    var
        Log: Record "CMFK R7 D1 Log";
    begin
        Log.Get('TRANSFER');
        if Log.Value <> TestSessionTestType() then
            Error('TestType in install: %1, in the test session: %2', Log.Value, TestSessionTestType());
    end;

    [Test]
    procedure CopyByTemporaryByValueParameter()
    var
        Log: Record "CMFK R7 D1 Log";
    begin
        Log.Get('BYVALTEMP');
        if Log.Value <> TestSessionTestType() then
            Error('TestType in install: %1, in the test session: %2', Log.Value, TestSessionTestType());
    end;

    [Test]
    procedure ReadAfterTheKeyChanged()
    var
        Log: Record "CMFK R7 D1 Log";
    begin
        Log.Get('KEYCHG');
        if Log.Value <> TestSessionTestType() then
            Error('TestType in install: %1, in the test session: %2', Log.Value, TestSessionTestType());
    end;

    [Test]
    procedure TwoAppTieOtherInstallStands()
    var
        Log: Record "CMFK R7 D2 Log";
    begin
        Log.Get('D2');
    end;
}
