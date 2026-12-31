// A SaveAs that starts in the Language the instance holds (session en-US). Each expected text is what BC 28 gave:
// the dataset's language and formatRegion, the Language column, then R.Language after the run.
codeunit 50240 "C1H Log"
{
    SingleInstance = true;

    var
        VInit: Integer;
        VPre: Integer;

    procedure Set(NewInit: Integer; NewPre: Integer)
    begin
        VInit := NewInit;
        VPre := NewPre;
    end;

    procedure Init(): Integer
    begin
        exit(VInit);
    end;

    procedure Pre(): Integer
    begin
        exit(VPre);
    end;
}

table 50241 "C1H Store"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Data; Blob) { }
    }
}

report 50242 "C1H Held"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(I; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Lg; CurrReport.Language) { }
        }
    }

    trigger OnInitReport()
    begin
        if Log.Init() <> 0 then
            CurrReport.Language := Log.Init();
    end;

    trigger OnPreReport()
    begin
        if Log.Pre() <> 0 then
            CurrReport.Language := Log.Pre();
    end;

    var
        Log: Codeunit "C1H Log";
}

report 50244 "C1H Labels"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(I; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Lg; CurrReport.Language) { }
        }
    }

    labels
    {
        LblA = 'Alpha';
    }

    trigger OnInitReport()
    begin
        CurrReport.Language := 2057;
    end;
}

codeunit 50243 "C1H Cells"
{
    Subtype = Test;

    var
        Log: Codeunit "C1H Log";
        Tmp: Record "C1H Store" temporary;
        Global: Report "C1H Held";

    [Test]
    procedure H_1031()
    begin
        Cell(1031, 0, 'de-DE|en-US|1031|1031');
    end;

    [Test]
    procedure H_2057()
    begin
        Cell(2057, 0, 'en-GB|en-US|2057|2057');
    end;

    [Test]
    procedure H_3079()
    begin
        Cell(3079, 0, 'de-AT|en-US|3079|3079');
    end;

    [Test]
    procedure H_1031_Pre1033()
    begin
        Cell(1031, 1033, 'de-DE|en-US|1031|1033');
    end;

    [Test]
    procedure H_2057_Pre1031()
    begin
        Cell(2057, 1031, 'en-GB|en-US|2057|1031');
    end;

    [Test]
    procedure H_None_Pre1031()
    begin
        Cell(0, 1031, 'de-DE|en-US|1031|1031');
    end;

    [Test]
    procedure H_2057_Caller1033()
    var
        R: Report "C1H Held";
        Out: OutStream;
    begin
        Start(2057, 0, Out);
        R.Language := 1033;
        R.SaveAs('', ReportFormat::Xml, Out);
        Expect('en-US|en-US|1033', Dataset());
    end;

    [Test]
    procedure H_2057_Static()
    var
        Out: OutStream;
    begin
        Start(2057, 0, Out);
        Report.SaveAs(Report::"C1H Held", '', ReportFormat::Xml, Out);
        Expect('en-GB|en-US|2057', Dataset());
    end;

    [Test]
    procedure H_2057_Labels()
    var
        R: Report "C1H Labels";
        Out: OutStream;
    begin
        Start(0, 0, Out);
        R.SaveAs('', ReportFormat::Xml, Out);
        Expect('en-GB|en-US|2057|2057', Dataset() + '|' + Format(R.Language));
    end;

    // The next two run in this order: the variable keeps the Language its OnInitReport set.
    [Test]
    procedure H_Global_1()
    begin
        Log.Set(1031, 0);
        Expect('1031', Format(Global.Language));
    end;

    [Test]
    procedure H_Global_2()
    var
        Out: OutStream;
    begin
        Start(0, 0, Out);
        Global.SaveAs('', ReportFormat::Xml, Out);
        Expect('de-DE|en-US|1031|1031', Dataset() + '|' + Format(Global.Language));
    end;

    local procedure Cell(Init: Integer; Pre: Integer; Expected: Text)
    var
        R: Report "C1H Held";
        Out: OutStream;
    begin
        Start(Init, Pre, Out);
        R.SaveAs('', ReportFormat::Xml, Out);
        Expect(Expected, Dataset() + '|' + Format(R.Language));
    end;

    local procedure Start(Init: Integer; Pre: Integer; var Out: OutStream)
    begin
        GlobalLanguage(1033);
        Log.Set(Init, Pre);
        Clear(Tmp);
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
    end;

    // language|formatRegion|the Lg column of the Xml dataset.
    local procedure Dataset(): Text
    var
        InS: InStream;
        Line: Text;
        Xml: Text;
    begin
        Tmp.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Xml += Line;
        end;
        exit(Between(Xml, ' language="', '"') + '|' + Between(Xml, 'formatRegion="', '"') + '|' + Between(Xml, '<Column name="Lg">', '<'));
    end;

    local procedure Between(Xml: Text; Before: Text; After: Text): Text
    var
        P: Integer;
    begin
        P := StrPos(Xml, Before);
        if P = 0 then
            exit('');
        Xml := CopyStr(Xml, P + StrLen(Before));
        exit(CopyStr(Xml, 1, StrPos(Xml, After) - 1));
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected %1 got %2', Expected, Actual);
    end;
}
