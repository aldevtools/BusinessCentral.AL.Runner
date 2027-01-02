codeunit 76999 Assert
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected, 0, 9) <> Format(Actual, 0, 9) then
            Error('Assert.AreEqual failed. Expected:<%1>. Actual:<%2>. %3', Expected, Actual, Msg);
    end;

    procedure AreNotEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected, 0, 9) = Format(Actual, 0, 9) then
            Error('Assert.AreNotEqual failed. %1', Msg);
    end;
}
