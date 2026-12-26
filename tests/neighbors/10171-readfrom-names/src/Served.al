// Shapes the change serves: the character right after a name in a start tag.
codeunit 69971 "XRN Served"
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
    procedure Element_Statement()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_BetweenLetters()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + 'b/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_UFFFE()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(65534) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(65534) + ''' character, hexadecimal value 0xFFFE, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_Options()
    var
        Doc: XmlDocument;
        Options: XmlReadOptions;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Options, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_Stream()
    var
        Doc: XmlDocument;
        InS: InStream;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '/>';
        Stream(Source, InS, TextEncoding::UTF8);
        asserterror XmlDocument.ReadFrom(InS, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_StreamOptions()
    var
        Doc: XmlDocument;
        Options: XmlReadOptions;
        InS: InStream;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '/>';
        Stream(Source, InS, TextEncoding::UTF8);
        asserterror XmlDocument.ReadFrom(InS, Options, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_Stream_Used()
    var
        Doc: XmlDocument;
        InS: InStream;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '/>';
        Stream(Source, InS, TextEncoding::UTF8);
        ClearLastError();
        if XmlDocument.ReadFrom(InS, Doc) then
            Error('read');
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_Inner_SecondLine()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a>' + Ch(10) + '<bc' + Ch(1) + '/></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 2, position 4.'' at line 2 and position 4.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Element_BeforeAttribute()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + ' b="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Attribute_Statement()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 5.'' at line 1 and position 5.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Attribute_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b' + Ch(1) + '="1"/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 5.'' at line 1 and position 5.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Attribute_Options()
    var
        Doc: XmlDocument;
        Options: XmlReadOptions;
        Source: Text;
    begin
        Source := '<a b' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Options, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 5.'' at line 1 and position 5.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Attribute_Stream()
    var
        Doc: XmlDocument;
        InS: InStream;
        Source: Text;
    begin
        Source := '<a b' + Ch(1) + '="1"/>';
        Stream(Source, InS, TextEncoding::UTF8);
        asserterror XmlDocument.ReadFrom(InS, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 5.'' at line 1 and position 5.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Attribute_StreamOptions()
    var
        Doc: XmlDocument;
        Options: XmlReadOptions;
        InS: InStream;
        Source: Text;
    begin
        Source := '<a b' + Ch(1) + '="1"/>';
        Stream(Source, InS, TextEncoding::UTF8);
        asserterror XmlDocument.ReadFrom(InS, Options, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 5.'' at line 1 and position 5.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure Attribute_Second()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b="1" c' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 11.'' at line 1 and position 11.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    var
        Store: Record "XRN Store";
}
