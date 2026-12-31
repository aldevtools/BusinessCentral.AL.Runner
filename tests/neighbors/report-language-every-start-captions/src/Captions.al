// A SaveAs that starts in the Language the instance holds translates its captions and labels (session en-US). Each expected
// text is what BC 28 gave: the dataset's language, the IncludeCaption label, the labels block text, the Language column.
codeunit 50250 "CAP Log"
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

table 50251 "P Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(3; Amt; Decimal) { Caption = 'AmtCap'; }
    }
}

table 50252 "CAP Ml"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amt; Decimal) { CaptionML = ENU = 'MlCap', DEU = 'MlCap-DE'; }
    }
}

report 50253 "A C"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(R; "P Row")
        {
            column(Amt; Amt) { IncludeCaption = true; }
            column(Lg; CurrReport.Language) { }
        }
    }

    labels
    {
        LblA = 'Alpha';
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
        Log: Codeunit "CAP Log";
}

report 50254 "CAP Ml Report"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(R; "CAP Ml")
        {
            column(Amt; Amt) { IncludeCaption = true; }
            column(Lg; CurrReport.Language) { }
        }
    }

    trigger OnInitReport()
    begin
        CurrReport.Language := 1031;
    end;
}

// A label of a report extension in an app that translates: its text in a held language is not measured (source text).
report 50256 "CAP X Base"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(R; "P Row")
        {
            column(Lg; CurrReport.Language) { }
        }
    }

    trigger OnInitReport()
    begin
        CurrReport.Language := 1031;
    end;
}

reportextension 50257 "CAP X Ext" extends "CAP X Base"
{
    labels
    {
        LblX = 'Xtra';
    }
}

// Held 2057: only the en-US file has a unit for the label, so a session in 2057 does not read it (source text).
report 50258 "CAP Sib"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(R; "P Row")
        {
            column(Lg; CurrReport.Language) { }
        }
    }

    labels
    {
        LblB = 'Beta';
    }

    trigger OnInitReport()
    begin
        CurrReport.Language := 2057;
    end;
}

codeunit 50255 "CAP Cells"
{
    Subtype = Test;

    [Test]
    procedure Held_1031()
    begin
        Run(1031, 0, 'de-DE|AmtCap-DE|Alpha-DE|1031');
    end;

    [Test]
    procedure Held_3079()
    begin
        Run(3079, 0, 'de-AT|AmtCap-AT|Alpha-AT|3079');
    end;

    [Test]
    procedure Held_1031_PreSame()
    begin
        Run(1031, 1031, 'de-DE|AmtCap-DE|Alpha-DE|1031');
    end;

    [Test]
    procedure Held_1031_PreOther()
    begin
        Run(1031, 2057, 'de-DE|AmtCap-DE|Alpha-DE|1031');
    end;

    [Test]
    procedure Held_3079_PreOther()
    begin
        Run(3079, 2057, 'de-AT|AmtCap-AT|Alpha-AT|3079');
    end;

    [Test]
    procedure Held_2057_PreSame()
    begin
        Run(2057, 2057, 'en-GB|AmtCap|Alpha|2057');
    end;

    [Test]
    procedure Held_none()
    begin
        Run(0, 0, 'en-US|AmtCap|Alpha|1033');
    end;

    // A CaptionML in a held language is not measured: its ENU entry stays, as main writes it.
    [Test]
    procedure Held_1031_CaptionML()
    var
        Row: Record "CAP Ml";
        Out: OutStream;
    begin
        GlobalLanguage(1033);
        Row.Id := 1;
        if Row.Insert() then;
        Clear(Tmp);
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Report.SaveAs(Report::"CAP Ml Report", '', ReportFormat::Xml, Out);
        Expect('de-DE|MlCap||1031', Dataset('AmtCaption'));
    end;

    [Test]
    procedure Held_1031_ExtensionLabel()
    var
        Row: Record "P Row";
        Out: OutStream;
    begin
        GlobalLanguage(1033);
        Row.Id := 1;
        if Row.Insert() then;
        Clear(Tmp);
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Report.SaveAs(Report::"CAP X Base", '', ReportFormat::Xml, Out);
        Expect('de-DE|Xtra', LanguageAndLabel('LblX'));
    end;

    [Test]
    procedure Held_2057_UnitOfAnotherCulture()
    var
        Row: Record "P Row";
        Out: OutStream;
    begin
        GlobalLanguage(1033);
        Row.Id := 1;
        if Row.Insert() then;
        Clear(Tmp);
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Report.SaveAs(Report::"CAP Sib", '', ReportFormat::Xml, Out);
        Expect('en-GB|Beta', LanguageAndLabel('LblB'));
    end;

    var
        Tmp: Record "P Row" temporary;
        Log: Codeunit "CAP Log";

    local procedure Run(Init: Integer; Pre: Integer; Expected: Text)
    var
        Row: Record "P Row";
        Out: OutStream;
    begin
        GlobalLanguage(1033);
        Row.Id := 1;
        if Row.Insert() then;
        Log.Set(Init, Pre);
        Clear(Tmp);
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Report.SaveAs(Report::"A C", '', ReportFormat::Xml, Out);
        Expect(Expected, Dataset('AmtCaption'));
    end;

    local procedure LanguageAndLabel(Name: Text): Text
    var
        Xml: Text;
    begin
        Xml := Written();
        exit(Between(Xml, ' language="', '"') + '|' + Between(Xml, '<Label name="' + Name + '">', '<'));
    end;

    local procedure Written() Xml: Text
    var
        InS: InStream;
        Line: Text;
    begin
        Tmp.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Xml += Line;
        end;
    end;

    // language|the IncludeCaption label|the LblA label|the Lg column of the Xml dataset.
    local procedure Dataset(Caption: Text): Text
    var
        Xml: Text;
    begin
        Xml := Written();
        exit(Between(Xml, ' language="', '"') + '|' + Between(Xml, '<Label name="' + Caption + '">', '<') + '|' +
            Between(Xml, '<Label name="LblA">', '<') + '|' + Between(Xml, '<Column name="Lg">', '<'));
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
