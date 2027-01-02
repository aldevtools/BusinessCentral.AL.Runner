// Shapes nobody measured: the head binary answers as main does.
codeunit 69972 "XRN Kept"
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
    procedure Element_Used_BeforeTheEnd()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> '' then
            Error('text: %1', GetLastErrorText());
    end;

    [Test]
    procedure Element_EndOfText()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1);
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_BeforeClose()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_LetterThenAttribute()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + 'b c="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_UFFFE_BetweenLetters()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(65534) + 'b/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_AfterADeclaration()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<?xml version="1.0"?><a' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_AfterALineFeed()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := Ch(10) + '<a' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_ChildAfterCarriageReturn()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a>' + Ch(13) + '<b' + Ch(1) + '/></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_Duplicate()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b="1" b' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_EndOfText()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b' + Ch(1);
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_BlankBehind()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b' + Ch(1) + ' ="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_AfterALineFeed()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(10) + 'b' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_Inner_SecondLine()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a>' + Ch(10) + '<bc' + Ch(1) + '/></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_BeforeAttribute()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + ' b="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_Second()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b="1" c' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_Character2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(2) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_Character11()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(11) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_Character31()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(31) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_Character65535()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(65535) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_Character2_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(2) + '/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> '' then
            Error('text: %1', GetLastErrorText());
    end;

    [Test]
    procedure Element_AllowedCharacter160()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(160) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_Prefixed()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<p:a' + Ch(1) + ' xmlns:p="u"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_AtTheStart()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<' + Ch(1) + 'a/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_ClosingTag()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a></a' + Ch(1) + '>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_ClosingTag_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a></a' + Ch(1) + '>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> '' then
            Error('text: %1', GetLastErrorText());
    end;

    [Test]
    procedure Attribute_Character2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b' + Ch(2) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_Character11()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b' + Ch(11) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_Character65534()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b' + Ch(65534) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_Prefixed()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a xmlns:p="u" p:b' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_NamespaceDeclaration()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a xmlns' + Ch(1) + '="u"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_AtTheStart()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a ' + Ch(1) + 'b="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_AfterABlank()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b ' + Ch(1) + '="1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_AfterTheEqualsSign()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b=' + Ch(1) + '"1"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_AfterTheValue()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b="1"' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Target_ProcessingInstruction()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><?t' + Ch(1) + ' x?></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Declaration_Attribute()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<?xml version' + Ch(1) + '="1.0"?><a/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Doctype_Name()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<!DOCTYPE a' + Ch(1) + '><a/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Element_StreamWithDeclaration()
    var
        Doc: XmlDocument;
        InS: InStream;
        Source: Text;
    begin
        Source := '<?xml version="1.0" encoding="utf-8"?><a' + Ch(1) + '/>';
        Stream(Source, InS, TextEncoding::UTF8);
        asserterror XmlDocument.ReadFrom(InS, Doc);
    end;

    [Test]
    procedure Element_StreamUtf16()
    var
        Doc: XmlDocument;
        InS: InStream;
        Source: Text;
    begin
        Source := '<a' + Ch(1) + '/>';
        Stream(Source, InS, TextEncoding::UTF16);
        asserterror XmlDocument.ReadFrom(InS, Doc);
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
        if GetLastErrorText() <> '' then
            Error('text: %1', GetLastErrorText());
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
        if GetLastErrorText() <> '' then
            Error('text: %1', GetLastErrorText());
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
    end;

    [Test]
    procedure Element_UFFFE_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a' + Ch(65534) + '/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> '' then
            Error('text: %1', GetLastErrorText());
    end;

    [Test]
    procedure Value_Comment_Character2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><!--x' + Ch(2) + 'y--></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_Comment_Character31()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><!--x' + Ch(31) + 'y--></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_Comment_Character65535()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><!--x' + Ch(65535) + 'y--></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_CData_Character2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><![CDATA[x' + Ch(2) + 'y]]></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_CData_Character31()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><![CDATA[x' + Ch(31) + 'y]]></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_CData_Character65535()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><![CDATA[x' + Ch(65535) + 'y]]></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_ProcessingInstruction_Character2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><?t x' + Ch(2) + 'y?></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_ProcessingInstruction_Character31()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><?t x' + Ch(31) + 'y?></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_ProcessingInstruction_Character65535()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a><?t x' + Ch(65535) + 'y?></a>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_BeforeRoot_Character2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '' + Ch(2) + '<a/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_BeforeRoot_Character11()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '' + Ch(11) + '<a/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_BeforeRoot_Character65534()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '' + Ch(65534) + '<a/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_AfterRoot_Character2()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a/>' + Ch(2) + '';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_AfterRoot_Character11()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a/>' + Ch(11) + '';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Value_AfterRoot_Character65534()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a/>' + Ch(65534) + '';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure LongName_Element8_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer' + Ch(1) + '/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> '' then
            Error('text: %1', GetLastErrorText());
    end;

    [Test]
    procedure LongName_Attribute8_2_Used()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer No' + Ch(1) + '="1"/>';
        ClearLastError();
        if XmlDocument.ReadFrom(Source, Doc) then
            Error('read');
        if GetLastErrorText() <> '' then
            Error('text: %1', GetLastErrorText());
    end;

    [Test]
    procedure LongName_Element8_Options()
    var
        Doc: XmlDocument;
        Options: XmlReadOptions;
        Source: Text;
    begin
        Source := '<Customer' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Options, Doc);
    end;

    [Test]
    procedure LongName_Element8_Stream()
    var
        Doc: XmlDocument;
        InS: InStream;
        Source: Text;
    begin
        Source := '<Customer' + Ch(1) + '/>';
        Stream(Source, InS, TextEncoding::UTF8);
        asserterror XmlDocument.ReadFrom(InS, Doc);
    end;

    [Test]
    procedure LongName_Digit()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a1' + Ch(1) + '/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure LongName_Child()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<Customer><No' + Ch(1) + '/></Customer>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    [Test]
    procedure Attribute_OtherValue()
    var
        Doc: XmlDocument;
        Source: Text;
    begin
        Source := '<a b' + Ch(1) + '="2"/>';
        asserterror XmlDocument.ReadFrom(Source, Doc);
    end;

    var
        Store: Record "XRN Store";
}
