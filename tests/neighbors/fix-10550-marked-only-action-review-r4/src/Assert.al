codeunit 60021 Assert
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Error('%1 Expected <%2> Actual <%3>', Msg, Expected, Actual);
    end;
}
