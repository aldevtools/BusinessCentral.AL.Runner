// Neighbors of runner issue 10171: the calls the corpus measured.
codeunit 69981 "XFN Served"
{
    Subtype = Test;

    [Test]
    procedure Name_ElementCreate()
    var
        El: XmlElement;
    begin
        asserterror El := XmlElement.Create('x' + C(1) + 'y');
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''' + C(1) + ''' character, hexadecimal value 0x01, cannot be included in a name.'' at line 0 and position 2.');
    end;

    [Test]
    procedure Name_ElementCreate_AtTheEnd()
    var
        El: XmlElement;
    begin
        asserterror El := XmlElement.Create('ab' + C(11));
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''' + C(11) + ''' character, hexadecimal value 0x0B, cannot be included in a name.'' at line 0 and position 3.');
    end;

    [Test]
    procedure Name_ElementCreate_LineFeed()
    var
        El: XmlElement;
    begin
        asserterror El := XmlElement.Create('x' + C(10) + 'y');
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''\'' character, hexadecimal value 0x0A, cannot be included in a name.'' at line 0 and position 2.');
    end;

    [Test]
    procedure Name_ElementCreate_HighHalf()
    var
        El: XmlElement;
    begin
        asserterror El := XmlElement.Create('x' + C(55296) + 'y');
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''' + C(55296) + 'y'' character, hexadecimal value 0xFFFF2479, cannot be included in a name.'' at line 0 and position 2.');
    end;

    [Test]
    procedure Name_ElementCreate_LowHalf()
    var
        El: XmlElement;
    begin
        asserterror El := XmlElement.Create('x' + C(56320) + 'y');
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''' + C(56320) + ''' character, hexadecimal value 0xDC00, cannot be included in a name.'' at line 0 and position 2.');
    end;

    [Test]
    procedure Name_SetAttribute()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('a');
        asserterror El.SetAttribute('x' + C(1) + 'y', 'z');
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''' + C(1) + ''' character, hexadecimal value 0x01, cannot be included in a name.'' at line 0 and position 2.');
    end;

    [Test]
    procedure Name_SetAttribute_HighHalf()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('a');
        asserterror El.SetAttribute('x' + C(55296) + 'y', 'z');
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''' + C(55296) + 'y'' character, hexadecimal value 0xFFFF2479, cannot be included in a name.'' at line 0 and position 2.');
    end;

    [Test]
    procedure Name_AttributeCreate()
    var
        At: XmlAttribute;
    begin
        asserterror At := XmlAttribute.Create('x' + C(65534) + 'y', 'z');
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''' + C(65534) + ''' character, hexadecimal value 0xFFFE, cannot be included in a name.'' at line 0 and position 2.');
    end;

    [Test]
    procedure Name_ProcessingInstruction()
    var
        PI: XmlProcessingInstruction;
    begin
        asserterror PI := XmlProcessingInstruction.Create('x' + C(9) + 'y', 'd');
        Expect('Xml:Xml', 'The following exception was encountered when processing XML data: ''The ''' + C(9) + ''' character, hexadecimal value 0x09, cannot be included in a name.'' at line 0 and position 2.');
    end;

    [Test]
    procedure Half_Element_WriteToText()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        asserterror El.WriteTo(S);
        Expect('Argument', 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
    end;

    [Test]
    procedure Half_Document_WriteToText()
    var
        Doc: XmlDocument;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        asserterror Doc.WriteTo(S);
        Expect('Argument', 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
    end;

    [Test]
    procedure Half_Document_WriteToStream()
    var
        Doc: XmlDocument;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Blob.CreateOutStream(OutS);
        asserterror Doc.WriteTo(OutS);
        Expect('Argument', 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
    end;

    [Test]
    procedure Half_Text_WriteToText()
    var
        Tx: XmlText;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Tx := XmlText.Create(V);
        asserterror Tx.WriteTo(S);
        Expect('Argument', 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
    end;

    [Test]
    procedure Half_AddedComment_WriteToText()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.Add(XmlComment.Create(V));
        asserterror El.WriteTo(S);
        Expect('Argument', 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
    end;

    [Test]
    procedure Half_SetAttributeNamespace_WriteToText()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.SetAttribute('b', 'urn:x', V);
        asserterror El.WriteTo(S);
        Expect('Argument', 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
    end;

    local procedure Expect(ErrorCode: Text; ErrorText: Text)
    begin
        if GetLastErrorCode() <> ErrorCode then
            Error('Code %1', GetLastErrorCode());
        if GetLastErrorText() <> ErrorText then
            Error('Another text');
    end;

    procedure C(Code: Integer): Text
    var
        T: Text[1];
    begin
        T[1] := Code;
        exit(T);
    end;
}
