enumextension 81420 "LCR8 Enum Later" extends "LCR8 Enum Kind"
{
    value(81420; Added) { }
}

codeunit 81421 "LCR8 Enum Tests"
{
    Subtype = Test;

    // The login at the publish of the partner app had no value Added. Must not end with a value.
    [Test]
    procedure Test_ReadsState()
    var
        Login: Codeunit "LCR8 Enum Login";
    begin
        Error('state=%1', Login.Stored());
    end;
}
