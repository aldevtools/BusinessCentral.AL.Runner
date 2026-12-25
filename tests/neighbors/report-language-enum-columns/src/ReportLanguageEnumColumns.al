// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/reportinstance-language-property
// Scope: in-scope
// Fixtures used: Probe Observer (69160); Temp Blob (System Application); own enum, table, report and codeunits 50202 - 50206, report 50213.
// local object: the captions per language, the columns and the trigger that sets the language are what the tests measure.
// Probe (al-runner issue 6924): what an Enum and an Option column write in the dataset when the language of the report is not the language of the session.
//   ReportLanguageNotRunFormats.al has an Option column without captions, and ReportColumn_OptionCaptionML_CaptionPerLanguage (XTablePropsTests.al) changes the
//   session language only. The reporter's reports set CurrReport.Language in OnAfterGetRecord and have an Enum column in the same data item and in a child of it.
// Area (one test per cell):
//   language: 2067 (NLB, in every CaptionML), 1031 (DEU, in every CaptionML), 1036 (French, no caption), 1043 (Dutch of the Netherlands, no caption of its own next to NLB);
//   where it is set: CurrReport.Language in OnInitReport, OnPreReport, OnAfterGetRecord, or in OnAfterGetRecord of the first row and 1033 from the second row on;
//   Language of the report variable; GlobalLanguage in OnPreReport; the session only; the session, with CurrReport.Language := 1033 in OnPreReport; nowhere (control);
//   start: SaveAs of a report variable as Xml; the static Report.SaveAs for OnPreReport with 2067 and 1031.
//   columns: EnumF = Enum field (member Invoice has ENU, NLB and DEU, Plain one Caption, Bare no caption); EnumV = Enum variable; EnumT = Format of the Enum;
//   OptF = Option field with OptionCaptionML; OptC = the same field with OptionCaptionML on the column; OptP = Option field with OptionCaption;
//   OptB = Option field without captions; OptT = Format of OptF; Cap = FieldCaption of the Enum field; EnumK = the Enum field of the parent in a child data item.
//   ChildDataItemOwnField tests, second report: the parent item has OwnQ = Row.Kind; the child item, over the same table, has ChildOwn = Kind, ChildOwnQ = Line.Kind,
//     ChildOpt = Opt and ChildParent = Row.Kind.
// Observed: r1 to r4 = the columns of the rows (members Invoice, Plain, Bare and the blank one), langs = the language attribute of every DataItem element;
//   error = the error text when SaveAs returns false; raw = the start of the output when no row was found in it.
// Not measured: an enum value that is no member, an enum extension, translation files, a request page, layouts other than Xml, FormatRegion.
// Results (BC 27.5, 28.5 and 29.0 gave the same values):
//   - The language of the report decides, wherever it is set. The language attribute of the DataItem elements names the same language.
//   - CurrReport.Language wins over the language of the session. A change in OnAfterGetRecord counts from that row on.
//   - EnumF, OptF and OptC write the caption in the language of the report. A language without a caption (1036, 1043) writes the ENU caption; 1043 does not take NLB.
//   - EnumV (a variable) and EnumK (the field of the parent, in a child data item) write the name of the member in every language.
//   - EnumT and OptT (Format) and Cap (FieldCaption) follow the language of the report too. OptC writes the captions of the column, not those of the field.
//   - A member without a caption writes its name; the blank member writes one space.
//   - Predicted, not confirmed by BC yet: the four ChildDataItemOwnField tests.
// BC versions: 27, 28, 29

enum 50202 "LT RLE Kind"
{
    Extensible = false;

    value(0; " ") { Caption = ' ', Locked = true; }
    value(1; Invoice) { CaptionML = ENU = 'Invoice en', NLB = 'Invoice be', DEU = 'Invoice de'; }
    value(2; Plain) { Caption = 'Plain one'; }
    value(3; Bare) { }
}

table 50203 "LT RLE Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Enum "LT RLE Kind") { CaptionML = ENU = 'Kind en', NLB = 'Kind be', DEU = 'Kind de'; }
        field(3; Opt; Option)
        {
            OptionMembers = " ",Invoice,Plain,Bare;
            OptionCaptionML = ENU = ' ,O1 en,O2 en,O3 en', NLB = ' ,O1 be,O2 be,O3 be', DEU = ' ,O1 de,O2 de,O3 de';
        }
        field(4; OptPlain; Option)
        {
            OptionMembers = " ",Invoice,Plain,Bare;
            OptionCaption = ' ,P1,P2,P3';
        }
        field(5; OptBare; Option)
        {
            OptionMembers = " ",Invoice,Plain,Bare;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 50205 "LT RLE Mode"
{
    SingleInstance = true;

    var
        Place: Text;
        LanguageId: Integer;

    procedure SetMode(NewPlace: Text; NewLanguageId: Integer)
    begin
        Place := NewPlace;
        LanguageId := NewLanguageId;
    end;

    procedure Is(Value: Text): Boolean
    begin
        exit(Place = Value);
    end;

    procedure GetLanguageId(): Integer
    begin
        exit(LanguageId);
    end;
}

report 50204 "LT RLE Rpt"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "LT RLE Row")
        {
            DataItemTableView = sorting("Entry No.");
            column(EnumF; Kind) { }
            column(EnumV; KindVar) { }
            column(EnumT; Format(Kind)) { }
            column(OptF; Opt) { }
            column(OptC; Opt) { OptionCaptionML = ENU = ' ,C1 en,C2 en,C3 en', NLB = ' ,C1 be,C2 be,C3 be', DEU = ' ,C1 de,C2 de,C3 de'; }
            column(OptP; OptPlain) { }
            column(OptB; OptBare) { }
            column(OptT; Format(Opt)) { }
            column(Cap; FieldCaption(Kind)) { }
            dataitem(Kid; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(EnumK; Row.Kind) { }
            }

            trigger OnAfterGetRecord()
            begin
                KindVar := Kind;
                if Mode.Is('row') then
                    CurrReport.Language := Mode.GetLanguageId();
                if Mode.Is('row then back') then
                    if "Entry No." = 1 then
                        CurrReport.Language := Mode.GetLanguageId()
                    else
                        CurrReport.Language := 1033;
            end;
        }
    }

    var
        Mode: Codeunit "LT RLE Mode";
        KindVar: Enum "LT RLE Kind";

    trigger OnInitReport()
    begin
        if Mode.Is('init') then
            CurrReport.Language := Mode.GetLanguageId();
    end;

    trigger OnPreReport()
    begin
        if Mode.Is('pre') then
            CurrReport.Language := Mode.GetLanguageId();
        if Mode.Is('global') then
            GlobalLanguage(Mode.GetLanguageId());
        if Mode.Is('session, report 1033') then
            CurrReport.Language := 1033;
    end;
}

report 50213 "LT RLE Child Rpt"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "LT RLE Row")
        {
            DataItemTableView = sorting("Entry No.");
            column(OwnQ; Row.Kind) { }
            dataitem(Line; "LT RLE Row")
            {
                DataItemLink = "Entry No." = field("Entry No.");
                DataItemTableView = sorting("Entry No.");
                column(ChildOwn; Kind) { }
                column(ChildOwnQ; Line.Kind) { }
                column(ChildOpt; Opt) { }
                column(ChildParent; Row.Kind) { }
            }

            trigger OnAfterGetRecord()
            begin
                CurrReport.Language := Mode.GetLanguageId();
            end;
        }
    }

    var
        Mode: Codeunit "LT RLE Mode";
}

codeunit 50206 "LT RLE Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "LT RLE Mode";

    local procedure Initialize()
    var
        Row: Record "LT RLE Row";
    begin
        Row.DeleteAll(false);
        Seed(1, Enum::"LT RLE Kind"::Invoice);
        Seed(2, Enum::"LT RLE Kind"::Plain);
        Seed(3, Enum::"LT RLE Kind"::Bare);
        Seed(4, Enum::"LT RLE Kind"::" ");
    end;

    local procedure Seed(EntryNo: Integer; Kind: Enum "LT RLE Kind")
    var
        Row: Record "LT RLE Row";
    begin
        Row.Init();
        Row."Entry No." := EntryNo;
        Row.Kind := Kind;
        Row.Opt := Kind.AsInteger();
        Row.OptPlain := Kind.AsInteger();
        Row.OptBare := Kind.AsInteger();
        Row.Insert(false);
    end;

    local procedure Run(var Observer: Codeunit "Probe Observer"; Place: Text; LanguageId: Integer; Static: Boolean)
    var
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLE Rpt";
        OutS: OutStream;
        SessionLanguage: Integer;
        Saved: Boolean;
        ErrorText: Text;
    begin
        Initialize();
        Mode.SetMode(Place, LanguageId);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        SessionLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        if Place in ['session', 'session, report 1033'] then
            GlobalLanguage(LanguageId);
        if Place = 'variable' then
            Rpt.Language := LanguageId;
        if Static then
            Saved := Report.SaveAs(Report::"LT RLE Rpt", '', ReportFormat::Xml, OutS)
        else
            Saved := Rpt.SaveAs('', ReportFormat::Xml, OutS);
        if not Saved then
            ErrorText := GetLastErrorText();
        GlobalLanguage(SessionLanguage);
        Mode.SetMode('', 0);
        Observer.Observe('saved', Format(Saved, 0, 9));
        if not Saved then
            Observer.Observe('error', ErrorText);
        ObserveDataset(Observer, TempBlob);
    end;

    // The columns of a row in one line, "<name>=<value>;...": the elements are <Column name="x">value</Column> or <Column name="x" />.
    local procedure ObserveDataset(var Observer: Codeunit "Probe Observer"; var TempBlob: Codeunit "Temp Blob")
    var
        InS: InStream;
        Line: Text;
        Raw: Text;
        RowText: Text;
        Langs: Text;
        RowNo: Integer;
    begin
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Raw += Line;
            Line := Line.Trim();
            if Line.StartsWith('<DataItem ') then
                Langs += Between(Line, 'language="', '"') + ' ';
            if Line.StartsWith('<Column name="') then begin
                if Line.StartsWith('<Column name="EnumF"') then begin
                    if RowNo > 0 then
                        Observer.Observe('r' + Format(RowNo), RowText);
                    RowNo += 1;
                    RowText := '';
                end;
                RowText += Between(Line, 'name="', '"') + '=' + Between(Line, '>', '</Column>') + ';';
            end;
        end;
        if RowNo > 0 then
            Observer.Observe('r' + Format(RowNo), RowText)
        else
            Observer.Observe('raw', CopyStr(Raw, 1, 1200));
        Observer.Observe('langs', Langs.TrimEnd());
    end;

    local procedure Between(Line: Text; StartMark: Text; EndMark: Text): Text
    var
        Rest: Text;
        EndPos: Integer;
    begin
        if not Line.Contains(StartMark) then
            exit('');
        Rest := Line.Substring(Line.IndexOf(StartMark) + StrLen(StartMark));
        EndPos := Rest.IndexOf(EndMark);
        if EndPos = 0 then
            exit(Rest);
        exit(CopyStr(Rest, 1, EndPos - 1));
    end;

    local procedure RunChild(var Observer: Codeunit "Probe Observer"; LanguageId: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLE Child Rpt";
        InS: InStream;
        OutS: OutStream;
        Line: Text;
        RowText: Text;
        RowNo: Integer;
        SessionLanguage: Integer;
        Saved: Boolean;
    begin
        Initialize();
        Mode.SetMode('', LanguageId);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        SessionLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Saved := Rpt.SaveAs('', ReportFormat::Xml, OutS);
        GlobalLanguage(SessionLanguage);
        Mode.SetMode('', 0);
        Observer.Observe('saved', Format(Saved, 0, 9));
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Line := Line.Trim();
            if Line.StartsWith('<Column name="OwnQ"') and (RowText <> '') then begin
                RowNo += 1;
                Observer.Observe('r' + Format(RowNo), RowText);
                RowText := '';
            end;
            if Line.StartsWith('<Column name="') then
                RowText += Between(Line, 'name="', '"') + '=' + Between(Line, '>', '</Column>') + ';';
        end;
        Observer.Observe('r' + Format(RowNo + 1), RowText);
    end;

    [Test]
    procedure EnumColumn_NoLanguage_CaptionsENU()
    // CLAIM: control: the session language is 1033 and the report sets nothing: the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'none', 1033, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'en-US  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnInitReport_2067_CaptionsNLB()
    // CLAIM: CurrReport.Language is set to 2067 in OnInitReport (with captions): the captions are NLB; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'init', 2067, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice be;EnumV=Invoice;EnumT=Invoice be;OptF=O1 be;OptC=C1 be;OptP=P1;OptB=Invoice;OptT=O1 be;Cap=Kind be;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 be;OptC=C2 be;OptP=P2;OptB=Plain;OptT=O2 be;Cap=Kind be;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 be;OptC=C3 be;OptP=P3;OptB=Bare;OptT=O3 be;Cap=Kind be;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind be;EnumK= ;');
        Observer.Expect('langs', 'nl-BE  nl-BE  nl-BE  nl-BE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnInitReport_1031_CaptionsDEU()
    // CLAIM: CurrReport.Language is set to 1031 in OnInitReport (with captions): the captions are DEU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'init', 1031, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice de;EnumV=Invoice;EnumT=Invoice de;OptF=O1 de;OptC=C1 de;OptP=P1;OptB=Invoice;OptT=O1 de;Cap=Kind de;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 de;OptC=C2 de;OptP=P2;OptB=Plain;OptT=O2 de;Cap=Kind de;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 de;OptC=C3 de;OptP=P3;OptB=Bare;OptT=O3 de;Cap=Kind de;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind de;EnumK= ;');
        Observer.Expect('langs', 'de-DE  de-DE  de-DE  de-DE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnInitReport_1036_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1036 in OnInitReport (without a caption): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'init', 1036, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'fr-FR  fr-FR  fr-FR  fr-FR');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnInitReport_1043_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1043 in OnInitReport (without a caption, NLB has one): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'init', 1043, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'nl-NL  nl-NL  nl-NL  nl-NL');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnPreReport_2067_CaptionsNLB()
    // CLAIM: CurrReport.Language is set to 2067 in OnPreReport (with captions): the captions are NLB; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'pre', 2067, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice be;EnumV=Invoice;EnumT=Invoice be;OptF=O1 be;OptC=C1 be;OptP=P1;OptB=Invoice;OptT=O1 be;Cap=Kind be;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 be;OptC=C2 be;OptP=P2;OptB=Plain;OptT=O2 be;Cap=Kind be;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 be;OptC=C3 be;OptP=P3;OptB=Bare;OptT=O3 be;Cap=Kind be;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind be;EnumK= ;');
        Observer.Expect('langs', 'nl-BE  nl-BE  nl-BE  nl-BE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnPreReport_1031_CaptionsDEU()
    // CLAIM: CurrReport.Language is set to 1031 in OnPreReport (with captions): the captions are DEU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'pre', 1031, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice de;EnumV=Invoice;EnumT=Invoice de;OptF=O1 de;OptC=C1 de;OptP=P1;OptB=Invoice;OptT=O1 de;Cap=Kind de;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 de;OptC=C2 de;OptP=P2;OptB=Plain;OptT=O2 de;Cap=Kind de;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 de;OptC=C3 de;OptP=P3;OptB=Bare;OptT=O3 de;Cap=Kind de;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind de;EnumK= ;');
        Observer.Expect('langs', 'de-DE  de-DE  de-DE  de-DE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnPreReport_1036_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1036 in OnPreReport (without a caption): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'pre', 1036, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'fr-FR  fr-FR  fr-FR  fr-FR');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnPreReport_1043_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1043 in OnPreReport (without a caption, NLB has one): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'pre', 1043, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'nl-NL  nl-NL  nl-NL  nl-NL');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnAfterGetRecord_2067_CaptionsNLB()
    // CLAIM: CurrReport.Language is set to 2067 in OnAfterGetRecord of the parent data item (with captions): the captions are NLB; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'row', 2067, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice be;EnumV=Invoice;EnumT=Invoice be;OptF=O1 be;OptC=C1 be;OptP=P1;OptB=Invoice;OptT=O1 be;Cap=Kind be;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 be;OptC=C2 be;OptP=P2;OptB=Plain;OptT=O2 be;Cap=Kind be;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 be;OptC=C3 be;OptP=P3;OptB=Bare;OptT=O3 be;Cap=Kind be;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind be;EnumK= ;');
        Observer.Expect('langs', 'nl-BE  nl-BE  nl-BE  nl-BE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnAfterGetRecord_1031_CaptionsDEU()
    // CLAIM: CurrReport.Language is set to 1031 in OnAfterGetRecord of the parent data item (with captions): the captions are DEU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'row', 1031, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice de;EnumV=Invoice;EnumT=Invoice de;OptF=O1 de;OptC=C1 de;OptP=P1;OptB=Invoice;OptT=O1 de;Cap=Kind de;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 de;OptC=C2 de;OptP=P2;OptB=Plain;OptT=O2 de;Cap=Kind de;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 de;OptC=C3 de;OptP=P3;OptB=Bare;OptT=O3 de;Cap=Kind de;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind de;EnumK= ;');
        Observer.Expect('langs', 'de-DE  de-DE  de-DE  de-DE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnAfterGetRecord_1036_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1036 in OnAfterGetRecord of the parent data item (without a caption): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'row', 1036, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'fr-FR  fr-FR  fr-FR  fr-FR');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnAfterGetRecord_1043_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1043 in OnAfterGetRecord of the parent data item (without a caption, NLB has one): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'row', 1043, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'nl-NL  nl-NL  nl-NL  nl-NL');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_FirstRowOnly_2067_CaptionsNLBThenENU()
    // CLAIM: CurrReport.Language is set to 2067 in OnAfterGetRecord of the first row, and to 1033 from the second row on (with captions): the captions of the first row are NLB, those of the other rows ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'row then back', 2067, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice be;EnumV=Invoice;EnumT=Invoice be;OptF=O1 be;OptC=C1 be;OptP=P1;OptB=Invoice;OptT=O1 be;Cap=Kind be;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'nl-BE  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_FirstRowOnly_1031_CaptionsDEUThenENU()
    // CLAIM: CurrReport.Language is set to 1031 in OnAfterGetRecord of the first row, and to 1033 from the second row on (with captions): the captions of the first row are DEU, those of the other rows ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'row then back', 1031, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice de;EnumV=Invoice;EnumT=Invoice de;OptF=O1 de;OptC=C1 de;OptP=P1;OptB=Invoice;OptT=O1 de;Cap=Kind de;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'de-DE  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_FirstRowOnly_1036_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1036 in OnAfterGetRecord of the first row, and to 1033 from the second row on (without a caption): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'row then back', 1036, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'fr-FR  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_FirstRowOnly_1043_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1043 in OnAfterGetRecord of the first row, and to 1033 from the second row on (without a caption, NLB has one): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'row then back', 1043, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'nl-NL  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_ReportVariable_2067_CaptionsNLB()
    // CLAIM: Language of the report variable is set to 2067 before SaveAs (with captions): the captions are NLB; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'variable', 2067, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice be;EnumV=Invoice;EnumT=Invoice be;OptF=O1 be;OptC=C1 be;OptP=P1;OptB=Invoice;OptT=O1 be;Cap=Kind be;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 be;OptC=C2 be;OptP=P2;OptB=Plain;OptT=O2 be;Cap=Kind be;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 be;OptC=C3 be;OptP=P3;OptB=Bare;OptT=O3 be;Cap=Kind be;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind be;EnumK= ;');
        Observer.Expect('langs', 'nl-BE  nl-BE  nl-BE  nl-BE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_ReportVariable_1031_CaptionsDEU()
    // CLAIM: Language of the report variable is set to 1031 before SaveAs (with captions): the captions are DEU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'variable', 1031, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice de;EnumV=Invoice;EnumT=Invoice de;OptF=O1 de;OptC=C1 de;OptP=P1;OptB=Invoice;OptT=O1 de;Cap=Kind de;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 de;OptC=C2 de;OptP=P2;OptB=Plain;OptT=O2 de;Cap=Kind de;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 de;OptC=C3 de;OptP=P3;OptB=Bare;OptT=O3 de;Cap=Kind de;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind de;EnumK= ;');
        Observer.Expect('langs', 'de-DE  de-DE  de-DE  de-DE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_ReportVariable_1036_CaptionsENU()
    // CLAIM: Language of the report variable is set to 1036 before SaveAs (without a caption): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'variable', 1036, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'fr-FR  fr-FR  fr-FR  fr-FR');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_ReportVariable_1043_CaptionsENU()
    // CLAIM: Language of the report variable is set to 1043 before SaveAs (without a caption, NLB has one): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'variable', 1043, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'nl-NL  nl-NL  nl-NL  nl-NL');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_GlobalLanguageInReport_2067_CaptionsNLB()
    // CLAIM: OnPreReport sets GlobalLanguage to 2067 (with captions): the captions are NLB; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'global', 2067, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice be;EnumV=Invoice;EnumT=Invoice be;OptF=O1 be;OptC=C1 be;OptP=P1;OptB=Invoice;OptT=O1 be;Cap=Kind be;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 be;OptC=C2 be;OptP=P2;OptB=Plain;OptT=O2 be;Cap=Kind be;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 be;OptC=C3 be;OptP=P3;OptB=Bare;OptT=O3 be;Cap=Kind be;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind be;EnumK= ;');
        Observer.Expect('langs', 'nl-BE  nl-BE  nl-BE  nl-BE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_GlobalLanguageInReport_1031_CaptionsDEU()
    // CLAIM: OnPreReport sets GlobalLanguage to 1031 (with captions): the captions are DEU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'global', 1031, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice de;EnumV=Invoice;EnumT=Invoice de;OptF=O1 de;OptC=C1 de;OptP=P1;OptB=Invoice;OptT=O1 de;Cap=Kind de;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 de;OptC=C2 de;OptP=P2;OptB=Plain;OptT=O2 de;Cap=Kind de;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 de;OptC=C3 de;OptP=P3;OptB=Bare;OptT=O3 de;Cap=Kind de;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind de;EnumK= ;');
        Observer.Expect('langs', 'de-DE  de-DE  de-DE  de-DE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_GlobalLanguageInReport_1036_CaptionsENU()
    // CLAIM: OnPreReport sets GlobalLanguage to 1036 (without a caption): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'global', 1036, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'fr-FR  fr-FR  fr-FR  fr-FR');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_GlobalLanguageInReport_1043_CaptionsENU()
    // CLAIM: OnPreReport sets GlobalLanguage to 1043 (without a caption, NLB has one): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'global', 1043, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'nl-NL  nl-NL  nl-NL  nl-NL');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_SessionOnly_2067_CaptionsNLB()
    // CLAIM: GlobalLanguage is 2067 before SaveAs and the report sets nothing (with captions): the captions are NLB; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'session', 2067, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice be;EnumV=Invoice;EnumT=Invoice be;OptF=O1 be;OptC=C1 be;OptP=P1;OptB=Invoice;OptT=O1 be;Cap=Kind be;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 be;OptC=C2 be;OptP=P2;OptB=Plain;OptT=O2 be;Cap=Kind be;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 be;OptC=C3 be;OptP=P3;OptB=Bare;OptT=O3 be;Cap=Kind be;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind be;EnumK= ;');
        Observer.Expect('langs', 'nl-BE  nl-BE  nl-BE  nl-BE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_SessionOnly_1031_CaptionsDEU()
    // CLAIM: GlobalLanguage is 1031 before SaveAs and the report sets nothing (with captions): the captions are DEU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'session', 1031, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice de;EnumV=Invoice;EnumT=Invoice de;OptF=O1 de;OptC=C1 de;OptP=P1;OptB=Invoice;OptT=O1 de;Cap=Kind de;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 de;OptC=C2 de;OptP=P2;OptB=Plain;OptT=O2 de;Cap=Kind de;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 de;OptC=C3 de;OptP=P3;OptB=Bare;OptT=O3 de;Cap=Kind de;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind de;EnumK= ;');
        Observer.Expect('langs', 'de-DE  de-DE  de-DE  de-DE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_SessionOnly_1036_CaptionsENU()
    // CLAIM: GlobalLanguage is 1036 before SaveAs and the report sets nothing (without a caption): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'session', 1036, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'fr-FR  fr-FR  fr-FR  fr-FR');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_SessionOnly_1043_CaptionsENU()
    // CLAIM: GlobalLanguage is 1043 before SaveAs and the report sets nothing (without a caption, NLB has one): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'session', 1043, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'nl-NL  nl-NL  nl-NL  nl-NL');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_SessionButReport1033_2067_CaptionsENU()
    // CLAIM: GlobalLanguage is 2067 before SaveAs and OnPreReport sets CurrReport.Language to 1033 (with captions): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'session, report 1033', 2067, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'en-US  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_SessionButReport1033_1031_CaptionsENU()
    // CLAIM: GlobalLanguage is 1031 before SaveAs and OnPreReport sets CurrReport.Language to 1033 (with captions): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'session, report 1033', 1031, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'en-US  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_SessionButReport1033_1036_CaptionsENU()
    // CLAIM: GlobalLanguage is 1036 before SaveAs and OnPreReport sets CurrReport.Language to 1033 (without a caption): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'session, report 1033', 1036, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'en-US  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_SessionButReport1033_1043_CaptionsENU()
    // CLAIM: GlobalLanguage is 1043 before SaveAs and OnPreReport sets CurrReport.Language to 1033 (without a caption, NLB has one): the captions are ENU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'session, report 1033', 1043, false);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice en;EnumV=Invoice;EnumT=Invoice en;OptF=O1 en;OptC=C1 en;OptP=P1;OptB=Invoice;OptT=O1 en;Cap=Kind en;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 en;OptC=C2 en;OptP=P2;OptB=Plain;OptT=O2 en;Cap=Kind en;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 en;OptC=C3 en;OptP=P3;OptB=Bare;OptT=O3 en;Cap=Kind en;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind en;EnumK= ;');
        Observer.Expect('langs', 'en-US  en-US  en-US  en-US');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnPreReport_2067_StaticSaveAs_CaptionsNLB()
    // CLAIM: CurrReport.Language is set to 2067 in OnPreReport (with captions), started by the static Report.SaveAs: the captions are NLB; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'pre', 2067, true);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice be;EnumV=Invoice;EnumT=Invoice be;OptF=O1 be;OptC=C1 be;OptP=P1;OptB=Invoice;OptT=O1 be;Cap=Kind be;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 be;OptC=C2 be;OptP=P2;OptB=Plain;OptT=O2 be;Cap=Kind be;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 be;OptC=C3 be;OptP=P3;OptB=Bare;OptT=O3 be;Cap=Kind be;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind be;EnumK= ;');
        Observer.Expect('langs', 'nl-BE  nl-BE  nl-BE  nl-BE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_OnPreReport_1031_StaticSaveAs_CaptionsDEU()
    // CLAIM: CurrReport.Language is set to 1031 in OnPreReport (with captions), started by the static Report.SaveAs: the captions are DEU; the Enum variable and the Enum field of the parent write the member name.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Run(Observer, 'pre', 1031, true);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'EnumF=Invoice de;EnumV=Invoice;EnumT=Invoice de;OptF=O1 de;OptC=C1 de;OptP=P1;OptB=Invoice;OptT=O1 de;Cap=Kind de;EnumK=Invoice;');
        Observer.Expect('r2', 'EnumF=Plain one;EnumV=Plain;EnumT=Plain one;OptF=O2 de;OptC=C2 de;OptP=P2;OptB=Plain;OptT=O2 de;Cap=Kind de;EnumK=Plain;');
        Observer.Expect('r3', 'EnumF=Bare;EnumV=Bare;EnumT=Bare;OptF=O3 de;OptC=C3 de;OptP=P3;OptB=Bare;OptT=O3 de;Cap=Kind de;EnumK=Bare;');
        Observer.Expect('r4', 'EnumF= ;EnumV= ;EnumT= ;OptF= ;OptC= ;OptP= ;OptB= ;OptT= ;Cap=Kind de;EnumK= ;');
        Observer.Expect('langs', 'de-DE  de-DE  de-DE  de-DE');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_ChildDataItemOwnField_2067_CaptionsNLB()
    // CLAIM: CurrReport.Language is set to 2067 in OnAfterGetRecord of the parent data item (with captions): an Enum field of the record of the child data item writes the NLB caption; the field of the parent writes the member name there.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunChild(Observer, 2067);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'OwnQ=Invoice be;ChildOwn=Invoice be;ChildOwnQ=Invoice be;ChildOpt=O1 be;ChildParent=Invoice;');
        Observer.Expect('r2', 'OwnQ=Plain one;ChildOwn=Plain one;ChildOwnQ=Plain one;ChildOpt=O2 be;ChildParent=Plain;');
        Observer.Expect('r3', 'OwnQ=Bare;ChildOwn=Bare;ChildOwnQ=Bare;ChildOpt=O3 be;ChildParent=Bare;');
        Observer.Expect('r4', 'OwnQ= ;ChildOwn= ;ChildOwnQ= ;ChildOpt= ;ChildParent= ;');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_ChildDataItemOwnField_1031_CaptionsDEU()
    // CLAIM: CurrReport.Language is set to 1031 in OnAfterGetRecord of the parent data item (with captions): an Enum field of the record of the child data item writes the DEU caption; the field of the parent writes the member name there.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunChild(Observer, 1031);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'OwnQ=Invoice de;ChildOwn=Invoice de;ChildOwnQ=Invoice de;ChildOpt=O1 de;ChildParent=Invoice;');
        Observer.Expect('r2', 'OwnQ=Plain one;ChildOwn=Plain one;ChildOwnQ=Plain one;ChildOpt=O2 de;ChildParent=Plain;');
        Observer.Expect('r3', 'OwnQ=Bare;ChildOwn=Bare;ChildOwnQ=Bare;ChildOpt=O3 de;ChildParent=Bare;');
        Observer.Expect('r4', 'OwnQ= ;ChildOwn= ;ChildOwnQ= ;ChildOpt= ;ChildParent= ;');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_ChildDataItemOwnField_1036_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1036 in OnAfterGetRecord of the parent data item (without a caption): an Enum field of the record of the child data item writes the ENU caption; the field of the parent writes the member name there.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunChild(Observer, 1036);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'OwnQ=Invoice en;ChildOwn=Invoice en;ChildOwnQ=Invoice en;ChildOpt=O1 en;ChildParent=Invoice;');
        Observer.Expect('r2', 'OwnQ=Plain one;ChildOwn=Plain one;ChildOwnQ=Plain one;ChildOpt=O2 en;ChildParent=Plain;');
        Observer.Expect('r3', 'OwnQ=Bare;ChildOwn=Bare;ChildOwnQ=Bare;ChildOpt=O3 en;ChildParent=Bare;');
        Observer.Expect('r4', 'OwnQ= ;ChildOwn= ;ChildOwnQ= ;ChildOpt= ;ChildParent= ;');
        Observer.Verify();
    end;

    [Test]
    procedure EnumColumn_ChildDataItemOwnField_1043_CaptionsENU()
    // CLAIM: CurrReport.Language is set to 1043 in OnAfterGetRecord of the parent data item (without a caption, NLB has one): an Enum field of the record of the child data item writes the ENU caption; the field of the parent writes the member name there.
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunChild(Observer, 1043);
        Observer.Expect('saved', 'true');
        Observer.Expect('r1', 'OwnQ=Invoice en;ChildOwn=Invoice en;ChildOwnQ=Invoice en;ChildOpt=O1 en;ChildParent=Invoice;');
        Observer.Expect('r2', 'OwnQ=Plain one;ChildOwn=Plain one;ChildOwnQ=Plain one;ChildOpt=O2 en;ChildParent=Plain;');
        Observer.Expect('r3', 'OwnQ=Bare;ChildOwn=Bare;ChildOwnQ=Bare;ChildOpt=O3 en;ChildParent=Bare;');
        Observer.Expect('r4', 'OwnQ= ;ChildOwn= ;ChildOwnQ= ;ChildOpt= ;ChildParent= ;');
        Observer.Verify();
    end;
}
