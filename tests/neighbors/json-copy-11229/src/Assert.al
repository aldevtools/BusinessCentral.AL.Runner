codeunit 66814 Assert
{
    procedure AreEqual(Expected: Text; Actual: Text; Msg: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, actual <%3>', Msg, Expected, Actual);
    end;
}
