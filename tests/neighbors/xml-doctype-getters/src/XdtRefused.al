codeunit 78621 "XDT Refused"
{
    Subtype = Test;

    var
        Dt: XmlDocumentType;

    // A subset with one identifier: no cell, not written.
    [Test]
    procedure PublicAndSubsetIsNotWritten()
    var
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r', 'p');
        Dt.SetInternalSubset('i');
        Dt.WriteTo(M);
        Error('got %1', M);
    end;

    [Test]
    procedure SystemAndSubsetIsNotWritten()
    var
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetSystemId('s');
        Dt.SetInternalSubset('i');
        Dt.WriteTo(M);
        Error('got %1', M);
    end;

    // A quoted identifier without all three parts: no cell.
    [Test]
    procedure QuotedIdentifierWithoutSubset()
    var
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r', 'a"b');
        Dt.WriteTo(M);
        Error('got %1', M);
    end;

    [Test]
    procedure QuotedIdentifierAfterASetter()
    var
        M: Text;
    begin
        Dt := XmlDocumentType.Create('r');
        Dt.SetSystemId('a"b');
        Dt.WriteTo(M);
        Error('got %1', M);
    end;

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
