codeunit 86059 Assert
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected, 0, 9) <> Format(Actual, 0, 9) then
            Error('%1: expected <%2> actual <%3>', Msg, Expected, Actual);
    end;

    procedure IsFalse(Condition: Boolean; Msg: Text)
    begin
        if Condition then
            Error('%1: expected false', Msg);
    end;
}
