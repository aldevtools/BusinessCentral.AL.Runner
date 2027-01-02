// A used result whose error text is not read: a clean pass on main and here. In a codeunit of its own, so that no refused test runs before it.
codeunit 69973 "XRN Boolean Only"
{
    Subtype = Test;

    local procedure Ch(Code: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := Code;
        exit(C);
    end;

    local procedure Stream(Source: Text; var InS: InStream; Encoding: TextEncoding)
    var
        OutS: OutStream;
    begin
        Clear(Store);
        Store.Body.CreateOutStream(OutS, Encoding);
        OutS.WriteText(Source);
        Store.Body.CreateInStream(InS, Encoding);
    end;

    [Test]
    procedure LongName_LettersAfter8_4_BooleanOnly()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer' + Ch(1) + 'Name/>';
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
    end;

    var
        Store: Record "XRN Store";
}
