// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/media/media-importstream-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160), resources under res/bi
// BC versions: 27.5, 28.5, 29.0

// Area: the position of an InStream after Media.ImportStream, per source and content.
table 59967 "LT Media Source Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(4; Doc; Media) { }
        field(5; Docs; MediaSet) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 59967 "LT Media Import Sources"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stored: Record "LT Media Source Row";
        Content: HttpContent;

    local procedure ResourceName(Kind: Text): Text
    begin
        case Kind of
            'PNG':
                exit('bi/pic.png');
            'JPG':
                exit('bi/pic.jpg');
        end;
        exit('bi/doc.docx');
    end;

    local procedure Make(Source: Text; Kind: Text; var InS: InStream)
    var
        ResS: InStream;
        OutS: OutStream;
    begin
        case Source of
            'RES':
                NavApp.GetResource(ResourceName(Kind), InS);
            'BLOB':
                begin
                    NavApp.GetResource(ResourceName(Kind), ResS);
                    Stored.DeleteAll();
                    Stored.Init();
                    Stored.Id := 1;
                    Stored.Data.CreateOutStream(OutS);
                    CopyStream(OutS, ResS);
                    Stored.Insert();
                    Stored.Get(1);
                    Stored.CalcFields(Data);
                    Stored.Data.CreateInStream(InS);
                end;
            'HTTP':
                begin
                    NavApp.GetResource(ResourceName(Kind), ResS);
                    Content.WriteFrom(ResS);
                    Content.ReadAs(InS);
                end;
        end;
    end;

    // Half: read half of the stream byte by byte first. UseSet: import into a MediaSet, then import the same stream again.
    local procedure Cell(Source: Text; Content: Text; Half: Boolean; UseSet: Boolean; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        Target, Exp : Codeunit "Temp Blob";
        Row: Record "LT Media Source Row" temporary;
        InS: InStream;
        OutS, ExpS : OutStream;
        Full, Pos0, Pos1, I : Integer;
        B: Byte;
        R: Text;
    begin
        Make(Source, Content, InS);
        Full := InS.Length();
        if Half then
            for I := 1 to Full div 2 do
                InS.Read(B);
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Pos0 := InS.Position();
        if UseSet then
            Row.Docs.ImportStream(InS, '')
        else
            Row.Doc.ImportStream(InS, '');
        Pos1 := InS.Position();
        R := StrSubstNo('len=%1|pos=%2>%3|eos=%4', Format(Full, 0, 9), Format(Pos0, 0, 9), Format(Pos1, 0, 9), InS.EOS());
        if UseSet then
            R += '|count=' + Format(Row.Docs.Count());
        if UseSet then begin
            Row.Docs.ImportStream(InS, '');
            R += StrSubstNo('|second: count=%1,pos=%2', Row.Docs.Count(), Format(InS.Position(), 0, 9));
        end else begin
            Exp.CreateOutStream(ExpS);
            Row.Doc.ExportStream(ExpS);
            R += '|media=' + Rel(Exp.Length(), Full);
            Target.CreateOutStream(OutS);
            CopyStream(OutS, InS);
            R += StrSubstNo('|copy=%1|pos=%2|eos=%3', Format(Target.Length(), 0, 9), Format(InS.Position(), 0, 9), InS.EOS());
        end;
        Observer.Observe('result', R);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    // Control: CopyStream twice without an import. Skip: bytes read first.
    local procedure CopyOnly(Source: Text; Content: Text; Skip: Integer; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
        R: Text;
        I: Integer;
        B: Byte;
    begin
        Make(Source, Content, InS);
        for I := 1 to Skip do
            InS.Read(B);
        R := StrSubstNo('len=%1|pos=%2', Format(InS.Length(), 0, 9), Format(InS.Position(), 0, 9));
        for I := 1 to 2 do begin
            Clear(Target);
            Target.CreateOutStream(OutS);
            CopyStream(OutS, InS);
            R += StrSubstNo('|copy=%1|pos=%2|eos=%3', Format(Target.Length(), 0, 9), Format(InS.Position(), 0, 9), InS.EOS());
        end;
        Observer.Observe('result', R);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    local procedure Rel(V: Integer; Full: Integer): Text
    begin
        if V = 0 then
            exit('zero');
        if V = Full then
            exit('full');
        exit('other');
    end;

    [Test]
    procedure BLOB_PNG()
    begin
        Cell('BLOB', 'PNG', false, false, 'len=73|pos=1>1|eos=No|media=other|copy=73|pos=74|eos=Yes');
    end;

    [Test]
    procedure BLOB_JPG()
    begin
        Cell('BLOB', 'JPG', false, false, 'len=633|pos=1>1|eos=No|media=other|copy=633|pos=634|eos=Yes');
    end;

    [Test]
    procedure BLOB_DOCX()
    begin
        Cell('BLOB', 'DOCX', false, false, 'len=1711|pos=1>1|eos=No|media=full|copy=1711|pos=1712|eos=Yes');
    end;

    [Test]
    procedure RES_PNG()
    begin
        Cell('RES', 'PNG', false, false, 'len=73|pos=1>1|eos=No|media=other|copy=73|pos=1|eos=No');
    end;

    [Test]
    procedure RES_JPG()
    begin
        Cell('RES', 'JPG', false, false, 'len=633|pos=1>1|eos=No|media=other|copy=633|pos=1|eos=No');
    end;

    [Test]
    procedure RES_DOCX()
    begin
        Cell('RES', 'DOCX', false, false, 'len=1711|pos=1>1|eos=No|media=full|copy=1711|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_PNG()
    begin
        Cell('HTTP', 'PNG', false, false, 'len=73|pos=1>1|eos=No|media=other|copy=73|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_JPG()
    begin
        Cell('HTTP', 'JPG', false, false, 'len=633|pos=1>1|eos=No|media=other|copy=633|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_DOCX()
    begin
        Cell('HTTP', 'DOCX', false, false, 'len=1711|pos=1>1|eos=No|media=full|copy=1711|pos=1|eos=No');
    end;

    [Test]
    procedure BLOB_PNG_HALF()
    begin
        Cell('BLOB', 'PNG', true, false, 'len=73|pos=37>37|eos=No|media=other|copy=37|pos=74|eos=Yes');
    end;

    [Test]
    procedure RES_DOCX_HALF()
    begin
        Cell('RES', 'DOCX', true, false, 'len=1711|pos=856>856|eos=No|media=other|copy=856|pos=1712|eos=Yes');
    end;

    [Test]
    procedure HTTP_JPG_HALF()
    begin
        Cell('HTTP', 'JPG', true, false, 'len=633|pos=317>317|eos=No|media=other|copy=317|pos=634|eos=Yes');
    end;

    [Test]
    procedure RES_PNG_HALF()
    begin
        Cell('RES', 'PNG', true, false, 'len=73|pos=37>37|eos=No|media=other|copy=37|pos=74|eos=Yes');
    end;

    [Test]
    procedure RES_PNG_SET()
    begin
        Cell('RES', 'PNG', false, true, 'len=73|pos=1>1|eos=No|count=1|second: count=2,pos=1');
    end;

    [Test]
    procedure BLOB_DOCX_SET()
    begin
        Cell('BLOB', 'DOCX', false, true, 'len=1711|pos=1>1|eos=No|count=1|second: count=2,pos=1');
    end;

    [Test]
    procedure HTTP_JPG_SET()
    begin
        Cell('HTTP', 'JPG', false, true, 'len=633|pos=1>1|eos=No|count=1|second: count=2,pos=1');
    end;

    [Test]
    procedure RES_PNG_SET_HALF()
    begin
        Cell('RES', 'PNG', true, true, 'len=73|pos=37>37|eos=No|count=1|second: count=2,pos=37');
    end;

    [Test]
    procedure BLOB_PNG_NO_IMPORT()
    begin
        CopyOnly('BLOB', 'PNG', 0, 'len=73|pos=1|copy=73|pos=74|eos=Yes|copy=0|pos=74|eos=Yes');
    end;

    [Test]
    procedure BLOB_PNG_READ1_NO_IMPORT()
    begin
        CopyOnly('BLOB', 'PNG', 1, 'len=73|pos=2|copy=72|pos=74|eos=Yes|copy=0|pos=74|eos=Yes');
    end;

    [Test]
    procedure RES_PNG_NO_IMPORT()
    begin
        CopyOnly('RES', 'PNG', 0, 'len=73|pos=1|copy=73|pos=1|eos=No|copy=73|pos=1|eos=No');
    end;

    [Test]
    procedure RES_PNG_READ1_NO_IMPORT()
    begin
        CopyOnly('RES', 'PNG', 1, 'len=73|pos=2|copy=72|pos=74|eos=Yes|copy=0|pos=74|eos=Yes');
    end;

    [Test]
    procedure HTTP_PNG_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'PNG', 0, 'len=73|pos=1|copy=73|pos=1|eos=No|copy=73|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_PNG_READ1_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'PNG', 1, 'len=73|pos=2|copy=72|pos=74|eos=Yes|copy=0|pos=74|eos=Yes');
    end;
}
