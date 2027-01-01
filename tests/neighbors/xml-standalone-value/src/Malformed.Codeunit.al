// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/xmldocument/xmldocument-readfrom-text-xmldocument-method
// Scope: in-scope. What XmlDocument.ReadFrom gives for a malformed XML declaration: a tab in version or standalone, an unknown or
//   misplaced name without '=', a quote that is never closed, and a name directly after a version value.
// Forms: 1 Text, 2 InStream (UTF-8 bytes), 3 Text with XmlReadOptions, 4 InStream with XmlReadOptions; each with its return value
//   used and as a statement.
// Fixtures used: Temp Blob; self-contained codeunit 77396.
// Probe: written for al-runner issue 12872, observed on BC 28.5. Every literal asserted below is what BC produced.
// BC versions: 27, 28, 29

codeunit 54873 "NB XDM Declaration"
{
    Subtype = Test;

    // Not asserted by the corpus: after a foreign encoding name an InStream keeps main's answer.
    [Test]
    procedure Foreign_Encoding_ThenVersion_Stream()
    var
        Doc: XmlDocument;
    begin
        Old(Doc);
        if Read(2, Source('version="1.0" encoding="iso-8859-1" version="9.9"'), Doc) then
            Error('read the document');
        Check(2, Doc, 'Version number ''9.9'' is invalid.', 52);
    end;

    // ~ stands for a tab.
    local procedure Source(Attributes: Text): Text
    var
        Tab: Char;
    begin
        Tab := 9;
        exit('<?xml ' + Attributes.Replace('~', Format(Tab)) + '?><r />');
    end;

    local procedure Old(var Doc: XmlDocument)
    begin
        XmlDocument.ReadFrom('<old />', Doc);
        ClearLastError();
    end;

    local procedure Blob(Content: Text; var TempBlob: Codeunit "Temp Blob"; var InS: InStream)
    var
        Out: OutStream;
    begin
        TempBlob.CreateOutStream(Out, TextEncoding::UTF8);
        Out.WriteText(Content);
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
    end;

    local procedure Read(Form: Integer; Content: Text; var Doc: XmlDocument): Boolean
    var
        TempBlob: Codeunit "Temp Blob";
        Options: XmlReadOptions;
        InS: InStream;
    begin
        Blob(Content, TempBlob, InS);
        case Form of
            1:
                exit(XmlDocument.ReadFrom(Content, Doc));
            2:
                exit(XmlDocument.ReadFrom(InS, Doc));
            3:
                exit(XmlDocument.ReadFrom(Content, Options, Doc));
            else
                exit(XmlDocument.ReadFrom(InS, Options, Doc));
        end;
    end;

    [TryFunction]
    local procedure Statement(Form: Integer; Content: Text; var Doc: XmlDocument)
    var
        TempBlob: Codeunit "Temp Blob";
        Options: XmlReadOptions;
        InS: InStream;
    begin
        Blob(Content, TempBlob, InS);
        case Form of
            1:
                XmlDocument.ReadFrom(Content, Doc);
            2:
                XmlDocument.ReadFrom(InS, Doc);
            3:
                XmlDocument.ReadFrom(Content, Options, Doc);
            else
                XmlDocument.ReadFrom(InS, Options, Doc);
        end;
    end;

    local procedure Check(Form: Integer; Doc: XmlDocument; What: Text; Position: Integer)
    var
        Root: XmlElement;
        Expected: Text;
    begin
        Expected := StrSubstNo(
            'The following exception was encountered when processing XML data: ''%1 Line 1, position %2.'' at line 1 and position %2.',
            What, Position);
        if (GetLastErrorText() <> Expected) or (GetLastErrorCode() <> 'Xml:Xml') then
            Error('Form %1: %2 [%3]', Form, GetLastErrorText(), GetLastErrorCode());
        Doc.GetRoot(Root);
        if Root.Name() <> 'old' then
            Error('Form %1 replaced the document', Form);
    end;

    local procedure Refused(Attributes: Text; What: Text; Position: Integer)
    var
        Doc: XmlDocument;
        Form: Integer;
    begin
        for Form := 1 to 4 do begin
            Old(Doc);
            if Read(Form, Source(Attributes), Doc) then
                Error('Form %1 read the document', Form);
            Check(Form, Doc, What, Position);
            Old(Doc);
            if Statement(Form, Source(Attributes), Doc) then
                Error('Form %1 statement raised no error', Form);
            Check(Form, Doc, What, Position);
        end;
    end;

    local procedure Syntax(Attributes: Text; Position: Integer)
    begin
        Refused(Attributes, 'Syntax for an XML declaration is invalid.', Position);
    end;

    local procedure Utf16Syntax(Attributes: Text; Position: Integer)
    begin
        Utf16Refused(Attributes, 'Syntax for an XML declaration is invalid.', Position);
    end;

    // InStream forms on UTF-16 bytes, without and with a byte order mark.
    local procedure Utf16Refused(Attributes: Text; What: Text; Position: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        Doc: XmlDocument;
        Out: OutStream;
        InS: InStream;
        First: Byte;
        Second: Byte;
        Marked: Boolean;
    begin
        for Marked := false to true do begin
            Clear(TempBlob);
            TempBlob.CreateOutStream(Out, TextEncoding::UTF16);
            if Marked then begin
                First := 255;
                Second := 254;
                Out.Write(First);
                Out.Write(Second);
            end;
            Out.WriteText(Source(Attributes));
            TempBlob.CreateInStream(InS, TextEncoding::UTF16);
            Old(Doc);
            if XmlDocument.ReadFrom(InS, Doc) then
                Error('Byte order mark %1: read the document', Marked);
            Check(2, Doc, What, Position);
        end;
    end;

    [Test]
    procedure NameNotQuoted_Utf16()
    begin
        Utf16Refused('version=1.0 encoding="abc', '''1.0'' is an unexpected token. The expected token is ''"'' or ''''''.', 15);
    end;

    [Test]
    procedure OtherVersion_Utf16()
    begin
        Utf16Refused('version="9.9" encoding="abc', 'Version number ''9.9'' is invalid.', 16);
    end;

    [Test]
    procedure OtherVersion_NameWithoutBlank()
    begin
        Refused('version="9.9"encoding="utf-8"', 'Version number ''9.9'' is invalid.', 16);
    end;

    [Test]
    procedure Standalone_Tab()
    begin
        Syntax('version="1.0" standalone="y~es"', 33);
        Syntax('version="1.0" standalone="yes~"', 33);
        Syntax('version="1.0" standalone="y~&#101;s"', 33);
        Syntax('version="1.0" standalone="&#121;~es"', 33);
        Syntax('version="1.0" standalone="y~<"', 33);
    end;

    [Test]
    procedure Version_Tab()
    begin
        Syntax('version="1.~0"', 16);
        Syntax('version="1.~&#48;"', 16);
    end;

    [Test]
    procedure Name_WithoutEquals()
    begin
        Syntax('version="1.0" bogus', 21);
        Syntax('version="1.0" bogus "1"', 21);
        Syntax('version="1.0" bogus="1', 21);
        Syntax('version="1.0" bogus=1', 21);
        Syntax('version="1.0" version', 21);
        Syntax('version="1.0" standalone="yes" encoding', 38);
        Syntax('bogus', 7);
        Syntax('encoding', 7);
    end;

    [Test]
    procedure Quote_NeverClosed()
    begin
        Syntax('version="1.0', 16);
        Syntax('version="9.9', 16);
        Syntax('version="1.0" encoding="utf-8', 31);
        Syntax('version="1.0" encoding="', 31);
        Syntax('version="1.0" standalone="yes', 33);
        Syntax('version="1.0" standalone="', 33);
    end;

    [Test]
    procedure Quote_NeverClosed_Utf16()
    begin
        Utf16Syntax('version="1.0" encoding="', 31);
        Utf16Syntax('version="1.0" encoding=''', 31);
        Utf16Syntax('version="1.0" encoding="utf-16', 31);
        Utf16Syntax('version="1.0" encoding="utf-8', 31);
        Utf16Syntax('version="1.0" encoding="abc', 31);
    end;

    [Test]
    procedure Version_NameWithoutBlank()
    begin
        Refused('version="1.0 encoding="utf-8"', '''utf-8'' is an unexpected token. The expected token is ''?>''.', 30);
    end;

    // Refused by main and by this change: no order rule serves a name without '=' in UTF-16 bytes. Last in
    // the codeunit, so that no later test is flagged as ran after a refused one.
    [Test]
    procedure Name_WithoutEquals_Utf16()
    begin
        Utf16Syntax('version="1.0" standalone encoding="utf-8"', 32);
    end;
}
