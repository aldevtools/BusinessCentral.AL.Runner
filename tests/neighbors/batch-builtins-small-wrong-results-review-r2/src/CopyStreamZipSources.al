// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-copystream-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160), res/bi/doc.docx, plain.zip, sheet.xlsx, slides.pptx, fake.zip
// BC versions: 27.5, 28.5, 29.0

// Area: CopyStream twice from an InStream of HttpContent.ReadAs or NavApp.GetResource that holds a ZIP package.
codeunit 59976 "LT CopyStream Zip Sources"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Content: HttpContent;

    local procedure CopyOnly(Source: Text; FileName: Text; Skip: Integer; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "Temp Blob";
        ResS: InStream;
        InS: InStream;
        OutS: OutStream;
        R: Text;
        I: Integer;
        B: Byte;
    begin
        if Source = 'HTTP' then begin
            NavApp.GetResource(FileName, ResS);
            Content.WriteFrom(ResS);
            Content.ReadAs(InS);
        end else
            NavApp.GetResource(FileName, InS);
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

    [Test]
    procedure HTTP_ZIP_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/plain.zip', 0, 'len=136|pos=1|copy=136|pos=1|eos=No|copy=136|pos=1|eos=No');
    end;

    [Test]
    procedure RES_ZIP_NO_IMPORT()
    begin
        CopyOnly('RES', 'bi/plain.zip', 0, 'len=136|pos=1|copy=136|pos=1|eos=No|copy=136|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_ZIP_READ1_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/plain.zip', 1, 'len=136|pos=2|copy=135|pos=137|eos=Yes|copy=0|pos=137|eos=Yes');
    end;

    [Test]
    procedure HTTP_XLSX_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/sheet.xlsx', 0, 'len=880|pos=1|copy=880|pos=1|eos=No|copy=880|pos=1|eos=No');
    end;

    [Test]
    procedure RES_XLSX_NO_IMPORT()
    begin
        CopyOnly('RES', 'bi/sheet.xlsx', 0, 'len=880|pos=1|copy=880|pos=1|eos=No|copy=880|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_XLSX_READ1_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/sheet.xlsx', 1, 'len=880|pos=2|copy=879|pos=881|eos=Yes|copy=0|pos=881|eos=Yes');
    end;

    [Test]
    procedure HTTP_PPTX_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/slides.pptx', 0, 'len=875|pos=1|copy=875|pos=1|eos=No|copy=875|pos=1|eos=No');
    end;

    [Test]
    procedure RES_PPTX_NO_IMPORT()
    begin
        CopyOnly('RES', 'bi/slides.pptx', 0, 'len=875|pos=1|copy=875|pos=1|eos=No|copy=875|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_PPTX_READ1_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/slides.pptx', 1, 'len=875|pos=2|copy=874|pos=876|eos=Yes|copy=0|pos=876|eos=Yes');
    end;

    [Test]
    procedure HTTP_FAKEZIP_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/fake.zip', 0, 'len=31|pos=1|copy=31|pos=1|eos=No|copy=31|pos=1|eos=No');
    end;

    [Test]
    procedure RES_FAKEZIP_NO_IMPORT()
    begin
        CopyOnly('RES', 'bi/fake.zip', 0, 'len=31|pos=1|copy=31|pos=1|eos=No|copy=31|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_DOCX_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/doc.docx', 0, 'len=1711|pos=1|copy=1711|pos=1|eos=No|copy=1711|pos=1|eos=No');
    end;

    [Test]
    procedure RES_DOCX_NO_IMPORT()
    begin
        CopyOnly('RES', 'bi/doc.docx', 0, 'len=1711|pos=1|copy=1711|pos=1|eos=No|copy=1711|pos=1|eos=No');
    end;

    [Test]
    procedure HTTP_DOCX_READ1_NO_IMPORT()
    begin
        CopyOnly('HTTP', 'bi/doc.docx', 1, 'len=1711|pos=2|copy=1710|pos=1712|eos=Yes|copy=0|pos=1712|eos=Yes');
    end;
}
