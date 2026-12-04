// A Label @'...' whose source line end is CRLF (this file has CRLF line ends).
codeunit 50112 "Verbatim Label Crlf"
{
    Subtype = Test;

    var
        CrlfLbl: Label @'a
b', Locked = true;

    [Test]
    procedure CrlfLineEnd()
    var
        Nl: Text[2];
    begin
        Nl[1] := 13;
        Nl[2] := 10;
        if CrlfLbl <> 'a' + Nl + 'b' then
            Error('got %1 characters', StrLen(CrlfLbl));
    end;
}
