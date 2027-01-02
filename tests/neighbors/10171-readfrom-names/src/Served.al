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
    procedure Element_BetweenLetters_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + 'b/>';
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
    procedure LongName_Element2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<ab' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 4.'' at line 1 and position 4.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_Element8()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 10.'' at line 1 and position 10.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_Element20()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<abcdefghijklmnopqrst' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 22.'' at line 1 and position 22.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_Element8_UFFFE()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer' + Ch(65534) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(65534) + ''' character, hexadecimal value 0xFFFE, cannot be included in a name. Line 1, position 10.'' at line 1 and position 10.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_LettersAfter1_20()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + 'abcdefghijklmnopqrst/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_LettersAfter1_20_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + 'abcdefghijklmnopqrst/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 3.'' at line 1 and position 3.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_LettersAfter8_4()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer' + Ch(1) + 'Name/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 10.'' at line 1 and position 10.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_LettersAfter8_4_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer' + Ch(1) + 'Name/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 10.'' at line 1 and position 10.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_LettersAfter20_20()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<abcdefghijklmnopqrst' + Ch(1) + 'abcdefghijklmnopqrst/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 22.'' at line 1 and position 22.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_LettersAfter20_20_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<abcdefghijklmnopqrst' + Ch(1) + 'abcdefghijklmnopqrst/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''The ''' + Ch(1) + ''' character, hexadecimal value 0x01, cannot be included in a name. Line 1, position 22.'' at line 1 and position 22.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_Attribute1_2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a bc' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 6.'' at line 1 and position 6.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_Attribute2_1()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<ab c' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 6.'' at line 1 and position 6.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_Attribute8_2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer No' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 13.'' at line 1 and position 13.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_Attribute1_20()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a abcdefghijklmnopqrst' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 24.'' at line 1 and position 24.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LongName_Attribute8_20()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer abcdefghijklmnopqrst' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
        if GetLastErrorText() <> 'The following exception was encountered when processing XML data: ''''' + Ch(1) + ''' is an unexpected token. The expected token is ''=''. Line 1, position 31.'' at line 1 and position 31.' then
            Error('other text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Xml:Xml' then
            Error('other code: %1', GetLastErrorCode());
    end;

    var
        Store: Record "XRN Store";
}
