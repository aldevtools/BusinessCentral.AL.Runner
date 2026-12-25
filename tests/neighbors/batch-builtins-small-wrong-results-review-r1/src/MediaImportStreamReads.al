// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/media/media-importstream-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: what reads an InStream gives after Media.ImportStream.
table 59968 "LT Import Read Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50]) { }
        field(4; Doc; Media) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

xmlport 59967 "LT Import Read Xml"
{
    Direction = Import;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "LT Import Read Row")
            {
                UseTemporary = true;
                fieldelement(Id; Row.Id) { }
                fieldelement(Name; Row.Name) { }

                trigger OnBeforeInsertRecord()
                begin
                    Seen += Format(Row.Id) + ':' + Row.Name + ';';
                end;
            }
        }
    }

    var
        Seen: Text;

    procedure GetSeen(): Text
    begin
        exit(Seen);
    end;
}

xmlport 59968 "LT Import Read Csv"
{
    Direction = Import;
    Format = VariableText;
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "LT Import Read Row")
            {
                UseTemporary = true;
                fieldelement(Id; Row.Id) { }
                fieldelement(Name; Row.Name) { }

                trigger OnBeforeInsertRecord()
                begin
                    Seen += Format(Row.Id) + ':' + Row.Name + ';';
                end;
            }
        }
    }

    var
        Seen: Text;

    procedure GetSeen(): Text
    begin
        exit(Seen);
    end;
}

codeunit 59968 "LT Media Import Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Holder: Codeunit "Temp Blob";

    // Skip: characters read first. Import: Media.ImportStream before the read.
    local procedure Cell(Op: Text; Content: Text; Skip: Integer; Import: Boolean; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "LT Import Read Row" temporary;
        InS: InStream;
        OutS: OutStream;
        Skipped: Text;
        R: Text;
        N, I : Integer;
        B: Byte;
    begin
        Clear(Holder);
        Holder.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Sample(Content));
        Holder.CreateInStream(InS, TextEncoding::UTF8);
        if Skip > 0 then
            InS.Read(Skipped, Skip);
        if Import then begin
            Row.Init();
            Row.Id := 1;
            Row.Insert();
            Row.Doc.ImportStream(InS, '');
        end;
        R := StrSubstNo('pos=%1', Format(InS.Position(), 0, 9));
        case Op of
            'BYTE':
                begin
                    N := InS.Read(B);
                    I := B;
                    R += StrSubstNo('|n=%1|v=%2', N, I);
                end;
            'INT':
                begin
                    N := InS.Read(I);
                    R += StrSubstNo('|n=%1|v=%2', N, Format(I, 0, 9));
                end;
            'XMLDOC':
                R += '|' + XmlDoc(InS);
            'XMLPORT':
                R += '|' + XmlPortXml(InS);
            'CSV':
                R += '|' + XmlPortCsv(InS);
        end;
        R += StrSubstNo('|pos=%1|eos=%2', Format(InS.Position(), 0, 9), InS.EOS());
        Observer.Observe('result', R);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    local procedure Sample(Content: Text): Text
    var
        NewLine: Text;
    begin
        NewLine := 'xx';
        NewLine[1] := 13;
        NewLine[2] := 10;
        case Content of
            'ABC':
                exit('abcdefghij');
            'XML':
                exit('<Root><Row><Id>1</Id><Name>a</Name></Row></Root>');
            'XMLPAD':
                exit('    <Root><Row><Id>1</Id><Name>a</Name></Row></Root>');
            'CSV':
                exit('1,a' + NewLine + '2,b' + NewLine);
        end;
    end;

    local procedure XmlDoc(var InS: InStream): Text
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        if not TryReadDoc(InS, Doc) then
            exit('raised:' + GetLastErrorText());
        if not Doc.GetRoot(Root) then
            exit('ran,noroot');
        exit('ran,root=' + Root.Name());
    end;

    [TryFunction]
    local procedure TryReadDoc(var InS: InStream; var Doc: XmlDocument)
    begin
        if not XmlDocument.ReadFrom(InS, Doc) then
            Error('ReadFrom answered false');
    end;

    local procedure XmlPortXml(var InS: InStream): Text
    var
        Port: XmlPort "LT Import Read Xml";
    begin
        Port.SetSource(InS);
        if not TryImportXml(Port) then
            exit('raised:' + GetLastErrorText() + ',rows=' + Port.GetSeen());
        exit('ran,rows=' + Port.GetSeen());
    end;

    [TryFunction]
    local procedure TryImportXml(var Port: XmlPort "LT Import Read Xml")
    begin
        Port.Import();
    end;

    local procedure XmlPortCsv(var InS: InStream): Text
    var
        Port: XmlPort "LT Import Read Csv";
    begin
        Port.SetSource(InS);
        if not TryImportCsv(Port) then
            exit('raised:' + GetLastErrorText() + ',rows=' + Port.GetSeen());
        exit('ran,rows=' + Port.GetSeen());
    end;

    [TryFunction]
    local procedure TryImportCsv(var Port: XmlPort "LT Import Read Csv")
    begin
        Port.Import();
    end;

    [Test]
    procedure BYTE_AFTER_IMPORT()
    begin
        Cell('BYTE', 'ABC', 0, true, 'pos=1|n=1|v=97|pos=2|eos=No');
    end;

    [Test]
    procedure BYTE_NO_IMPORT()
    begin
        Cell('BYTE', 'ABC', 0, false, 'pos=1|n=1|v=97|pos=2|eos=No');
    end;

    [Test]
    procedure INT_AFTER_IMPORT()
    begin
        Cell('INT', 'ABC', 0, true, 'pos=1|n=4|v=1684234849|pos=5|eos=No');
    end;

    [Test]
    procedure INT_NO_IMPORT()
    begin
        Cell('INT', 'ABC', 0, false, 'pos=1|n=4|v=1684234849|pos=5|eos=No');
    end;

    [Test]
    procedure XMLDOC_AFTER_IMPORT()
    begin
        Cell('XMLDOC', 'XML', 0, true, 'pos=1|ran,root=Root|pos=1|eos=No');
    end;

    [Test]
    procedure XMLDOC_NO_IMPORT()
    begin
        Cell('XMLDOC', 'XML', 0, false, 'pos=1|ran,root=Root|pos=1|eos=No');
    end;

    [Test]
    procedure XMLPORT_AFTER_IMPORT()
    begin
        Cell('XMLPORT', 'XML', 0, true, 'pos=1|ran,rows=1:a;|pos=1|eos=No');
    end;

    [Test]
    procedure XMLPORT_NO_IMPORT()
    begin
        Cell('XMLPORT', 'XML', 0, false, 'pos=1|ran,rows=1:a;|pos=1|eos=No');
    end;

    [Test]
    procedure CSV_AFTER_IMPORT()
    begin
        Cell('CSV', 'CSV', 0, true, 'pos=1|ran,rows=1:a;2:b;|pos=1|eos=No');
    end;

    [Test]
    procedure CSV_NO_IMPORT()
    begin
        Cell('CSV', 'CSV', 0, false, 'pos=1|ran,rows=1:a;2:b;|pos=1|eos=No');
    end;

    [Test]
    procedure XMLPORT_INSIDE_AT4_IMPORT()
    begin
        Cell('XMLPORT', 'XML', 4, true, 'pos=5|ran,rows=1:a;|pos=5|eos=No');
    end;

    [Test]
    procedure XMLPORT_INSIDE_AT4_NO_IMPORT()
    begin
        Cell('XMLPORT', 'XML', 4, false, 'pos=5|ran,rows=1:a;|pos=5|eos=No');
    end;

    [Test]
    procedure XMLPORT_PADDED_AT4_IMPORT()
    begin
        Cell('XMLPORT', 'XMLPAD', 4, true, 'pos=5|ran,rows=1:a;|pos=5|eos=No');
    end;

    [Test]
    procedure XMLPORT_PADDED_AT4_NO_IMPORT()
    begin
        Cell('XMLPORT', 'XMLPAD', 4, false, 'pos=5|ran,rows=1:a;|pos=5|eos=No');
    end;

    [Test]
    procedure CSV_AT4_IMPORT()
    begin
        Cell('CSV', 'CSV', 4, true, 'pos=5|ran,rows=2:b;|pos=5|eos=No');
    end;

    [Test]
    procedure CSV_AT4_NO_IMPORT()
    begin
        Cell('CSV', 'CSV', 4, false, 'pos=5|ran,rows=2:b;|pos=5|eos=No');
    end;
}
