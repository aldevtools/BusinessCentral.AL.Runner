// The asserts of the RX AFP tests (this app has no test library).
codeunit 80414 "RX AFP Assert"
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected, 0, 9) <> Format(Actual, 0, 9) then
            Error('%1: expected <%2>, actual <%3>', Msg, Expected, Actual);
    end;

    procedure ExpectedError(Expected: Text)
    begin
        if StrPos(GetLastErrorText(), Expected) = 0 then
            Error('error: expected <%1>, actual <%2>', Expected, GetLastErrorText());
    end;

    procedure IsTrue(Actual: Boolean; Msg: Text)
    begin
        AreEqual(true, Actual, Msg);
    end;

    procedure IsFalse(Actual: Boolean; Msg: Text)
    begin
        AreEqual(false, Actual, Msg);
    end;
}
