codeunit 60021 Assert
{
    procedure AreEqual(Expected: Text; Actual: Text; Msg: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, was %3', Msg, Expected, Actual);
    end;

    procedure IsTrue(Condition: Boolean; Msg: Text)
    begin
        if not Condition then
            Error(Msg);
    end;
}
