codeunit 50391 "KM Assert"
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Error('%1: expected %2, was %3', Msg, Expected, Actual);
    end;

    procedure IsFalse(Value: Boolean; Msg: Text)
    begin
        if Value then
            Error('%1: is true', Msg);
    end;
}
