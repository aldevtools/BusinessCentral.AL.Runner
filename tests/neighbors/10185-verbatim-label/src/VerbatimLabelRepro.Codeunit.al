// The reporter's repro of issue 10185, unchanged.
codeunit 50110 "Verbatim Label Repro"
{
    Subtype = Test;

    var
        OneLineLbl: Label @'abc', Locked = true;
        JsonLbl: Label @'{
  "a": "b"
}', Locked = true;

    [Test]
    procedure VerbatimLabelText()
    begin
        if OneLineLbl <> 'abc' then
            Error('expected [abc] but got [%1] (%2 characters)', OneLineLbl, StrLen(OneLineLbl));
    end;

    [Test]
    procedure VerbatimLiteralText()
    begin
        if @'abc' <> 'abc' then
            Error('expected [abc] but got [%1]', @'abc');
    end;

    [Test]
    procedure VerbatimLabelJsonReadFrom()
    var
        Token: JsonToken;
    begin
        if not Token.ReadFrom(JsonLbl) then
            Error('ReadFrom returned false');
        if not Token.IsObject() then
            Error('not an object');
    end;
}
