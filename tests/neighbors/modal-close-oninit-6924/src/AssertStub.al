codeunit 50140 Assert
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Error('DIFF %1: got %2', Msg, Actual);
    end;
}
