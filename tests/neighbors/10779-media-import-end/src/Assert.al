codeunit 60021 Assert
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Error('OBS<%1>', Format(Actual));
    end;
}
