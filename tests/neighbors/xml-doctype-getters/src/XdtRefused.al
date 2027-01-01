codeunit 78621 "XDT Refused"
{
    Subtype = Test;

    var
        Dt: XmlDocumentType;

    // `with` on a document type stays refused.
    [Test]
    procedure With1()
    var
        N: Text;
    begin
        Dt := XmlDocumentType.Create('r');
        with Dt do
            GetName(N);
        if N <> 'r' then
            Error('got %1', N);
    end;
}
