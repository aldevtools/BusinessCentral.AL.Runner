codeunit 60021 Assert
{
    procedure AreEqual(Expected: Text; Actual: Text; Msg: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, was %3', Msg, Expected, Actual);
    end;
}
