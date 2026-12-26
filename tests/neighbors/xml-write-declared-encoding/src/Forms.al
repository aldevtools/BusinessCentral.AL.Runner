// WriteTo(OutStream) of other documents and with other XmlWriteOptions, measured on BC 28.5 (one test per cell, the values
// are BC's). The declaration goes to the stream's position; when it names an encoding, the root element goes to the end of the
// old content or right behind the declaration, whichever is later, and the next write goes there.
// Name: O + number of old bytes (t: after WriteText('12345')), then the form (WriteDoc) and the encoding.
codeunit 79609 "WDE Forms"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Actual: Text;
        TempBlob: Codeunit "Temp Blob";
        Other: Codeunit "Temp Blob";

    local procedure Doc(Form: Text; Enc: Text; Root: Text) Result: XmlDocument
    var
        LF: Text;
        Xml: Text;
    begin
        LF := ' ';
        LF[1] := 10;
        case Form of
            'P':
                Xml := '<?xml version="1.0" encoding="' + Enc + '"?><' + Root + '/>';
            'L':
                Xml := '<?xml version="1.0" encoding="' + Enc + '"?>' + LF + '<' + Root + '/>';
            'PY':
                Xml := '<?xml version="1.0" encoding="' + Enc + '" standalone="yes"?><' + Root + '/>';
            'PN':
                Xml := '<?xml version="1.0"?><' + Root + '/>';
            'LN':
                Xml := '<?xml version="1.0"?>' + LF + '<' + Root + '/>';
            'PO':
                Xml := '<?xml version="1.0" encoding="' + Enc + '" standalone="no"?><' + Root + '/>';
            'C':
                Xml := '<?xml version="1.0" encoding="' + Enc + '"?><!--c--><' + Root + '/>';
            'CA':
                Xml := '<?xml version="1.0" encoding="' + Enc + '"?><' + Root + '/><!--c-->';
            'I':
                Xml := '<?xml version="1.0" encoding="' + Enc + '"?><?p q?><' + Root + '/>';
            'T':
                Xml := '<?xml version="1.0" encoding="' + Enc + '"?><!DOCTYPE ' + Root + '><' + Root + '/>';
            'K':
                Xml := '<?xml version="1.0" encoding="' + Enc + '"?><' + Root + ' a="1"><b>t</b><c/></' + Root + '>';
            'NC':
                Xml := '<!--c--><' + Root + '/>';
            'N':
                Xml := '<' + Root + '/>';
            'X', 'XY':
                begin
                    Result := XmlDocument.Create();
                    if Form = 'X' then
                        Result.SetDeclaration(XmlDeclaration.Create('1.0', Enc, ''))
                    else
                        Result.SetDeclaration(XmlDeclaration.Create('1.0', Enc, 'yes'));
                    Result.Add(XmlElement.Create(Root));
                    exit;
                end;
        end;
        XmlDocument.ReadFrom(Xml, Result);
    end;

    // Form: the document of Doc; a leading n = through an XmlNode, o = XmlWriteOptions without, p = with PreserveWhitespace;
    // E = XmlElement.
    local procedure WriteDoc(Form: Text; Enc: Text; Root: Text; var OutS: OutStream)
    var
        D: XmlDocument;
        El: XmlElement;
        N: XmlNode;
        Opt: XmlWriteOptions;
        Via: Text;
    begin
        if Form[1] in ['n', 'o', 'p', 'd', 't'] then begin
            Via := CopyStr(Form, 1, 1);
            Form := CopyStr(Form, 2);
        end;
        case Via of
            'o':
                Opt.PreserveWhitespace(false);
            'p':
                Opt.PreserveWhitespace(true);
            't':
                begin
                    Opt.PreserveWhitespace(true);
                    Opt.PreserveWhitespace(false);
                end;
        end;
        if Form = 'E' then begin
            El := XmlElement.Create(Root);
            case Via of
                '':
                    El.WriteTo(OutS);
                'n':
                    begin
                        N := El.AsXmlNode();
                        N.WriteTo(OutS);
                    end;
                else
                    El.WriteTo(Opt, OutS);
            end;
            exit;
        end;
        D := Doc(Form, Enc, Root);
        case Via of
            '':
                D.WriteTo(OutS);
            'n':
                begin
                    N := D.AsXmlNode();
                    N.WriteTo(OutS);
                end;
            else
                D.WriteTo(Opt, OutS);
        end;
    end;

    local procedure Next(How: Text; var OutS: OutStream)
    var
        J: JsonObject;
        InS: InStream;
        OtherOut: OutStream;
    begin
        case How of
            '':
                ;
            'W':
                OutS.WriteText('ABC');
            'JSON':
                begin
                    J.Add('k', 7);
                    J.WriteTo(OutS);
                end;
            'COPY':
                begin
                    Clear(Other);
                    Other.CreateOutStream(OtherOut);
                    OtherOut.WriteText('ABCDEF');
                    Other.CreateInStream(InS);
                    CopyStream(OutS, InS);
                end;
        end;
    end;

    local procedure Old(Length: Integer) Result: Text
    begin
        while StrLen(Result) < Length do
            Result += 'abcdefghij';
        exit(CopyStr(Result, 1, Length));
    end;

    // The Blob holds Length old bytes; a new OutStream writes Before, the document, then How.
    local procedure Over(Length: Integer; Before: Text; Form: Text; Enc: Text; How: Text)
    begin
        OverRoot(Length, Before, Form, Enc, 'r', How);
    end;

    local procedure OverRoot(Length: Integer; Before: Text; Form: Text; Enc: Text; Root: Text; How: Text)
    var
        First: OutStream;
        OutS: OutStream;
        L1: Integer;
    begin
        Clear(TempBlob);
        if Length > 0 then begin
            TempBlob.CreateOutStream(First);
            First.WriteText(Old(Length));
        end;
        TempBlob.CreateOutStream(OutS);
        if Before <> '' then
            OutS.WriteText(Before);
        WriteDoc(Form, Enc, Root, OutS);
        L1 := TempBlob.Length();
        Next(How, OutS);
        Report(L1);
    end;

    // Both OutStreams are opened first; the old bytes come through the other one.
    local procedure OverOpenBefore(Length: Integer; Form: Text; Enc: Text; How: Text)
    var
        First: OutStream;
        OutS: OutStream;
        L1: Integer;
    begin
        Clear(TempBlob);
        TempBlob.CreateOutStream(First);
        TempBlob.CreateOutStream(OutS);
        First.WriteText(Old(Length));
        WriteDoc(Form, Enc, 'r', OutS);
        L1 := TempBlob.Length();
        Next(How, OutS);
        Report(L1);
    end;

    // Two documents through one OutStream, over Length old bytes.
    local procedure Two(Length: Integer; Form: Text; Enc: Text; Root: Text; Form2: Text; Enc2: Text; How: Text)
    var
        First: OutStream;
        OutS: OutStream;
        L1: Integer;
    begin
        Clear(TempBlob);
        if Length > 0 then begin
            TempBlob.CreateOutStream(First);
            First.WriteText(Old(Length));
        end;
        TempBlob.CreateOutStream(OutS);
        WriteDoc(Form, Enc, Root, OutS);
        L1 := TempBlob.Length();
        WriteDoc(Form2, Enc2, 'second', OutS);
        Next(How, OutS);
        Report(L1);
    end;

    local procedure OverFile(Length: Integer; Form: Text; Enc: Text; How: Text)
    var
        F: File;
        First: OutStream;
        OutS: OutStream;
        InS: InStream;
        Path: Text;
        Result: Text;
        L1: Integer;
    begin
        Path := TemporaryPath() + 'xwdeold.bin';
        if File.Exists(Path) then
            File.Erase(Path);
        F.Create(Path);
        F.CreateOutStream(First);
        First.WriteText(Old(Length));
        F.Seek(0);
        F.CreateOutStream(OutS);
        WriteDoc(Form, Enc, 'r', OutS);
        L1 := F.Len();
        Next(How, OutS);
        F.Close();
        F.Open(Path);
        F.CreateInStream(InS);
        Result := Format(F.Len()) + ':' + Dump(InS);
        F.Close();
        File.Erase(Path);
        Actual := StrSubstNo('first=%1 file=%2', L1, Result);
    end;

    local procedure Report(L1: Integer)
    var
        InS: InStream;
    begin
        TempBlob.CreateInStream(InS);
        Actual := StrSubstNo('first=%1 blob=%2:%3', L1, TempBlob.Length(), Dump(InS));
    end;

    local procedure Dump(var InS: InStream) Result: Text
    var
        B: Byte;
    begin
        while not InS.EOS() do begin
            InS.Read(B);
            Result += CopyStr('0123456789ABCDEF', B div 16 + 1, 1) + CopyStr('0123456789ABCDEF', B mod 16 + 1, 1);
        end;
    end;

    local procedure Is(Expected: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, actual <%2>', Expected, Actual);
    end;

    [Test]
    procedure O0_oPN()
    begin
        Over(0, '', 'oPN', '', 'W');
        Is('first=46 blob=46:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E3C72202F3E');
    end;

    [Test]
    procedure O0_oLN()
    begin
        Over(0, '', 'oLN', '', 'W');
        Is('first=48 blob=48:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_oL_w1252()
    begin
        Over(0, '', 'oL', 'windows-1252', 'W');
        Is('first=52 blob=52:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E41424372202F3E');
    end;

    [Test]
    procedure O0_oL_utf8()
    begin
        Over(0, '', 'oL', 'utf-8', 'W');
        Is('first=48 blob=48:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E41424372202F3E');
    end;

    [Test]
    procedure O0_oPY_w1252()
    begin
        Over(0, '', 'oPY', 'windows-1252', 'W');
        Is('first=67 blob=67:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D3132353222207374616E64616C6F6E653D22796573223F3E4142432F3E');
    end;

    [Test]
    procedure O0_oXY_iso1()
    begin
        Over(0, '', 'oXY', 'iso-8859-1', 'W');
        Is('first=65 blob=65:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2269736F2D383835392D3122207374616E64616C6F6E653D22796573223F3E4142432F3E');
    end;

    [Test]
    procedure O0_pPN()
    begin
        Over(0, '', 'pPN', '', 'W');
        Is('first=46 blob=46:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E3C72202F3E');
    end;

    [Test]
    procedure O0_pLN()
    begin
        Over(0, '', 'pLN', '', 'W');
        Is('first=48 blob=48:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_pL_w1252()
    begin
        Over(0, '', 'pL', 'windows-1252', 'W');
        Is('first=52 blob=52:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E41424372202F3E');
    end;

    [Test]
    procedure O0_pL_utf8()
    begin
        Over(0, '', 'pL', 'utf-8', 'W');
        Is('first=48 blob=48:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E41424372202F3E');
    end;

    [Test]
    procedure O0_pPY_w1252()
    begin
        Over(0, '', 'pPY', 'windows-1252', 'W');
        Is('first=67 blob=67:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D3132353222207374616E64616C6F6E653D22796573223F3E4142432F3E');
    end;

    [Test]
    procedure O0_pXY_iso1()
    begin
        Over(0, '', 'pXY', 'iso-8859-1', 'W');
        Is('first=65 blob=65:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2269736F2D383835392D3122207374616E64616C6F6E653D22796573223F3E4142432F3E');
    end;

    [Test]
    procedure O0_dPN()
    begin
        Over(0, '', 'dPN', '', 'W');
        Is('first=48 blob=48:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_dLN()
    begin
        Over(0, '', 'dLN', '', 'W');
        Is('first=48 blob=48:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_dL_w1252()
    begin
        Over(0, '', 'dL', 'windows-1252', 'W');
        Is('first=54 blob=54:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A41424372202F3E');
    end;

    [Test]
    procedure O0_dL_utf8()
    begin
        Over(0, '', 'dL', 'utf-8', 'W');
        Is('first=50 blob=50:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A41424372202F3E');
    end;

    [Test]
    procedure O0_dPY_w1252()
    begin
        Over(0, '', 'dPY', 'windows-1252', 'W');
        Is('first=69 blob=69:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D3132353222207374616E64616C6F6E653D22796573223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_dXY_iso1()
    begin
        Over(0, '', 'dXY', 'iso-8859-1', 'W');
        Is('first=67 blob=67:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2269736F2D383835392D3122207374616E64616C6F6E653D22796573223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_dP_w1252()
    begin
        Over(0, '', 'dP', 'windows-1252', 'W');
        Is('first=52 blob=52:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_dP_utf8()
    begin
        Over(0, '', 'dP', 'utf-8', 'W');
        Is('first=48 blob=48:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_dX_utf8()
    begin
        Over(0, '', 'dX', 'utf-8', 'W');
        Is('first=62 blob=62:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D3822207374616E64616C6F6E653D22223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_dN()
    begin
        Over(0, '', 'dN', '', 'W');
        Is('first=48 blob=48:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_tP_w1252()
    begin
        Over(0, '', 'tP', 'windows-1252', 'W');
        Is('first=52 blob=52:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_tP_utf8()
    begin
        Over(0, '', 'tP', 'utf-8', 'W');
        Is('first=48 blob=48:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_tX_utf8()
    begin
        Over(0, '', 'tX', 'utf-8', 'W');
        Is('first=62 blob=62:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D3822207374616E64616C6F6E653D22223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_tN()
    begin
        Over(0, '', 'tN', '', 'W');
        Is('first=48 blob=48:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_nPN()
    begin
        Over(0, '', 'nPN', '', 'W');
        Is('first=48 blob=48:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_nL_w1252()
    begin
        Over(0, '', 'nL', 'windows-1252', 'W');
        Is('first=54 blob=54:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A41424372202F3E');
    end;

    [Test]
    procedure O0_nPY_w1252()
    begin
        Over(0, '', 'nPY', 'windows-1252', 'W');
        Is('first=69 blob=69:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D3132353222207374616E64616C6F6E653D22796573223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O200_oN()
    begin
        Over(200, '', 'oN', '', 'W');
        Is('first=200 blob=200:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E3C72202F3E6768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A');
    end;

    [Test]
    procedure O200_oE()
    begin
        Over(200, '', 'oE', '', 'W');
        Is('first=200 blob=200:4142433C72202F3E696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A');
    end;

    [Test]
    procedure O200_nN()
    begin
        Over(200, '', 'nN', '', 'W');
        Is('first=200 blob=200:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A');
    end;

    [Test]
    procedure O200_nE()
    begin
        Over(200, '', 'nE', '', 'W');
        Is('first=200 blob=200:4142433C72202F3E696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A');
    end;

    [Test]
    procedure O0_oE()
    begin
        Over(0, '', 'oE', '', 'W');
        Is('first=8 blob=8:4142433C72202F3E');
    end;

    [Test]
    procedure O0_nE()
    begin
        Over(0, '', 'nE', '', 'W');
        Is('first=8 blob=8:4142433C72202F3E');
    end;

    [Test]
    procedure O5t_N()
    begin
        Over(5, '12345', 'N', '', 'W');
        Is('first=50 blob=50:31323334354142436D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O5t_E()
    begin
        Over(5, '12345', 'E', '', 'W');
        Is('first=10 blob=10:31323334354142432F3E');
    end;

    [Test]
    procedure O200t_E()
    begin
        Over(200, '12345', 'E', '', 'W');
        Is('first=200 blob=200:31323334354142432F3E6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A');
    end;

    [Test]
    procedure O5t_oN()
    begin
        Over(5, '12345', 'oN', '', 'W');
        Is('first=48 blob=48:31323334354142436D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E3C72202F3E');
    end;

    [Test]
    procedure O0_PY_w1252()
    begin
        Over(0, '', 'PY', 'windows-1252', 'W');
        Is('first=69 blob=69:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D3132353222207374616E64616C6F6E653D22796573223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_PY_utf8()
    begin
        Over(0, '', 'PY', 'utf-8', 'W');
        Is('first=65 blob=65:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D3822207374616E64616C6F6E653D22796573223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_PO_w1252()
    begin
        Over(0, '', 'PO', 'windows-1252', 'W');
        Is('first=68 blob=68:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D3132353222207374616E64616C6F6E653D226E6F223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_PO_utf8()
    begin
        Over(0, '', 'PO', 'utf-8', 'W');
        Is('first=64 blob=64:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D3822207374616E64616C6F6E653D226E6F223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_C_w1252()
    begin
        Over(0, '', 'C', 'windows-1252', 'W');
        Is('first=62 blob=62:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A4142432D632D2D3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_C_utf8()
    begin
        Over(0, '', 'C', 'utf-8', 'W');
        Is('first=58 blob=58:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A4142432D632D2D3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_CA_w1252()
    begin
        Over(0, '', 'CA', 'windows-1252', 'W');
        Is('first=62 blob=62:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A4142432F3E0D0A3C212D2D632D2D3E');
    end;

    [Test]
    procedure O0_CA_utf8()
    begin
        Over(0, '', 'CA', 'utf-8', 'W');
        Is('first=58 blob=58:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A4142432F3E0D0A3C212D2D632D2D3E');
    end;

    [Test]
    procedure O0_I_w1252()
    begin
        Over(0, '', 'I', 'windows-1252', 'W');
        Is('first=61 blob=61:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A41424320713F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_I_utf8()
    begin
        Over(0, '', 'I', 'utf-8', 'W');
        Is('first=57 blob=57:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A41424320713F3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_T_w1252()
    begin
        Over(0, '', 'T', 'windows-1252', 'W');
        Is('first=52 blob=52:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_T_utf8()
    begin
        Over(0, '', 'T', 'utf-8', 'W');
        Is('first=48 blob=48:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O0_K_w1252()
    begin
        Over(0, '', 'K', 'windows-1252', 'W');
        Is('first=83 blob=83:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A414243613D2231223E0D0A20203C623E743C2F623E0D0A20203C63202F3E0D0A3C2F723E');
    end;

    [Test]
    procedure O0_K_utf8()
    begin
        Over(0, '', 'K', 'utf-8', 'W');
        Is('first=79 blob=79:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A414243613D2231223E0D0A20203C623E743C2F623E0D0A20203C63202F3E0D0A3C2F723E');
    end;

    [Test]
    procedure O0_NC()
    begin
        Over(0, '', 'NC', '', 'W');
        Is('first=58 blob=58:4142433C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C212D2D632D2D3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O0_oK_w1252()
    begin
        Over(0, '', 'oK', 'windows-1252', 'W');
        Is('first=71 blob=71:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E414243613D2231223E3C623E743C2F623E3C63202F3E3C2F723E');
    end;

    [Test]
    procedure O0_dK_w1252()
    begin
        Over(0, '', 'dK', 'windows-1252', 'W');
        Is('first=83 blob=83:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A414243613D2231223E0D0A20203C623E743C2F623E0D0A20203C63202F3E0D0A3C2F723E');
    end;

    [Test]
    procedure O0_XY_utf8()
    begin
        Over(0, '', 'XY', 'utf-8', 'W');
        Is('first=65 blob=65:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D3822207374616E64616C6F6E653D22796573223F3E0D0A4142432F3E');
    end;

    [Test]
    procedure O200_C_w1252()
    begin
        Over(200, '', 'C', 'windows-1252', 'W');
        Is('first=215 blob=215:3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A68696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A4142432D632D2D3E0D0A3C72202F3E');
    end;

    [Test]
    procedure O200_K_utf8()
    begin
        Over(200, '', 'K', 'utf-8', 'W');
        Is('first=236 blob=236:EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A6465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A6162636465666768696A414243613D2231223E0D0A20203C623E743C2F623E0D0A20203C63202F3E0D0A3C2F723E');
    end;
}
