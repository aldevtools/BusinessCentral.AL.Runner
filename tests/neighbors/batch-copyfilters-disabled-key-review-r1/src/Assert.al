codeunit 79719 Assert
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Error('%1: expected <%2>, actual <%3>', Msg, Expected, Actual);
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
