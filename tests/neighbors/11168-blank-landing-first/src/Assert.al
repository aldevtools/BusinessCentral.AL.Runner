// The four checks the BLPR tests use, under the corpus fixture's name.
codeunit 79607 Assert
{
    procedure IsTrue(Condition: Boolean; Msg: Text)
    begin
        if not Condition then
            Error('%1: expected Yes', Msg);
    end;

    procedure IsFalse(Condition: Boolean; Msg: Text)
    begin
        if Condition then
            Error('%1: expected No', Msg);
    end;

    procedure AreEqual(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Error('%1: expected <%2>, got <%3>', Msg, Expected, Actual);
    end;

    procedure ExpectedError(Expected: Text)
    begin
        if StrPos(GetLastErrorText(), Expected) = 0 then
            Error('expected an error with <%1>, got <%2>', Expected, GetLastErrorText());
    end;
}
