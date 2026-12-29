// Two File.CreateOutStream streams on one File. BC gives each its own position, from 0, over one content (corpus PR 2976,
// File_SecondStream_*); each expected value is that rule. The runner keeps one position, so it must give main's result here.
// Steps: O makes the second stream; 1x / 2x writes x through the first / second stream; Z is WriteText('ZZ').
codeunit 79614 "WDE Two Streams"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Early_TextSecond_MarkerFirst()
    begin
        Check('O,2W,1Z', 'ZZC');
    end;

    [Test]
    procedure Early_QueryFirst_MarkerSecond()
    begin
        Check('O,1Q,2Z', 'ZZ~BF' + Alone('Q'));
    end;

    [Test]
    procedure Early_QueryBoth_MarkerFirst()
    begin
        Check('O,1Q,2Q,1Z', 'ZZ~BF' + Alone('Q'));
    end;

    [Test]
    procedure Early_TextFirst_QuerySecond_MarkerFirst()
    begin
        Check('O,1W,2Q,1Z', '~EF~BB~BFZZ' + Alone('Q').Substring(3));
    end;

    [Test]
    procedure Late_Query_MarkerSecond()
    begin
        Check('1Q,O,2Z', 'ZZ~BF' + Alone('Q'));
    end;

    [Test]
    procedure Late_Report_MarkerSecond()
    begin
        Check('1R,O,2Z', 'ZZ~BF' + Alone('R'));
    end;

    [Test]
    procedure Late_Media_MarkerSecond()
    begin
        Check('1M,O,2Z', 'ZZDIA');
    end;

    [Test]
    procedure Late_Query_CsvSecond()
    begin
        Check('1Q,O,2QC', Alone('QC') + Alone('Q').Substring(StrLen(Alone('QC')) - 2));
    end;

    [Test]
    procedure Early_Media_MarkerSecond()
    begin
        Check('O,1M,2Z', 'ZZDIA');
    end;

    [Test]
    procedure Early_Element_MarkerSecond()
    begin
        Check('O,1E,2Z', 'ZZ' + Alone('E').Substring(3));
    end;

    [Test]
    procedure Early_Document_MarkerSecond()
    begin
        Check('O,1D8,2Z', 'ZZ~BF' + Alone('D8'));
    end;

    [Test]
    procedure Early_Windows1252Document_MarkerSecond()
    begin
        Check('O,1Dw,2Z', 'ZZ' + Alone('Dw').Substring(3));
    end;

    [Test]
    procedure Early_Text_XmlPortSecond()
    begin
        Check('O,1W,2P', '~FF~FE' + Alone('P'));
    end;

    [Test]
    procedure Early_CsvSecond_OnEmpty()
    begin
        Check('O,2QC', Alone('QC'));
    end;

    [Test]
    procedure Early_QueryFirst_CsvSecond()
    begin
        Check('O,1Q,2QC', Alone('QC') + Alone('Q').Substring(StrLen(Alone('QC')) - 2));
    end;

    [Test]
    procedure Early_TextFirst_CsvSecond()
    begin
        Check('O,1W,2QC', Alone('QC'));
    end;

    // The runner keeps the second mark of two XML exports (main's bytes), so SaveAsCsv behind them keeps main's refusal.
    [Test]
    procedure ExportsMarkKept_CsvBehind()
    var
        Blob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Blob.CreateOutStream(OutS);
        Write('P', OutS);
        Write('Q', OutS);
        Write('QC', OutS);
        Error('served behind a mark that BC does not write');
    end;

    local procedure Check(Steps: Text; Expected: Text)
    var
        F: File;
        First: OutStream;
        Second: OutStream;
        InS: InStream;
        Path: Text;
        Step: Text;
        Actual: Text;
    begin
        Path := TemporaryPath() + 'wde-two.bin';
        if File.Exists(Path) then
            File.Erase(Path);
        F.Create(Path);
        F.CreateOutStream(First);
        foreach Step in Steps.Split(',') do
            case true of
                Step = 'O':
                    F.CreateOutStream(Second);
                Step.StartsWith('1'):
                    Write(Step.Substring(2), First);
                else
                    Write(Step.Substring(2), Second);
            end;
        F.Close();
        F.Open(Path);
        F.CreateInStream(InS);
        Actual := Dump(InS);
        F.Close();
        File.Erase(Path);
        if Actual <> Expected then
            Error('%1: expected <<%2>> was <<%3>>', Steps, CopyStr(Expected, 1, 80), CopyStr(Actual, 1, 80));
    end;

    procedure Write(Code: Text; var Target: OutStream)
    var
        Rec: Record "WDE Rec";
        Source: Codeunit "Temp Blob";
        SourceOut: OutStream;
        SourceIn: InStream;
        Element: XmlElement;
        Doc: XmlDocument;
        Q: Query "WDE Query";
    begin
        Rec.DeleteAll();
        Rec.PK := 5;
        Rec.Txt := 'q';
        Rec.Insert();
        case Code of
            'Z':
                Target.WriteText('ZZ');
            'W':
                Target.WriteText('ABC');
            'B':
                Target.Write(1094795585);
            'E':
                begin
                    Element := XmlElement.Create('r');
                    Element.WriteTo(Target);
                end;
            'D8':
                begin
                    XmlDocument.ReadFrom('<?xml version="1.0" encoding="utf-8"?><r/>', Doc);
                    Doc.WriteTo(Target);
                end;
            'Dw':
                begin
                    XmlDocument.ReadFrom('<?xml version="1.0" encoding="windows-1252"?><r/>', Doc);
                    Doc.WriteTo(Target);
                end;
            'Q':
                Q.SaveAsXml(Target);
            'QC':
                Q.SaveAsCsv(Target);
            'R':
                Report.SaveAs(Report::"WDE Report", '', ReportFormat::Xml, Target);
            'P':
                Xmlport.Export(Xmlport::"WDE Port", Target);
            'M':
                begin
                    Source.CreateOutStream(SourceOut);
                    SourceOut.WriteText('MEDIA');
                    Source.CreateInStream(SourceIn);
                    Rec.Pic.ImportStream(SourceIn, 'm', 'text/plain');
                    Rec.Pic.ExportStream(Target);
                end;
        end;
    end;

    local procedure Alone(Code: Text) Result: Text
    var
        Own: Codeunit "Temp Blob";
        OwnOut: OutStream;
        InS: InStream;
    begin
        Own.CreateOutStream(OwnOut);
        Write(Code, OwnOut);
        Own.CreateInStream(InS);
        Result := Dump(InS);
        exit(Result.Replace('~FF~FE', '').Replace('~EF~BB~BF', ''));
    end;

    // Every byte: a printable character as it is, any other as ~XX.
    procedure Dump(var InS: InStream) Result: Text
    var
        B: Byte;
        Hex: Text;
        C: Char;
    begin
        Hex := '0123456789ABCDEF';
        while not InS.EOS() do begin
            InS.Read(B);
            C := B;
            if (B >= 32) and (B < 127) then
                Result += Format(C)
            else
                Result += '~' + CopyStr(Hex, (B div 16) + 1, 1) + CopyStr(Hex, (B mod 16) + 1, 1);
        end;
    end;
}
