// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/reportinstance-language-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-captionml-property
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// Area: the text an Enum or Option column of a report writes in another language, by the source of the column, and where a language that
//   OnInitReport sets is in force. The next cells to ReportLanguageEnumColumns.al, which measures the columns over an own field.
//   Column sources: a field of the own data item (bare, Item.Field, in a column of a report extension), a field of a parent data item, a
//   global record, a variable, a function and a literal; Format() of a field, a parent field, a field of a global record, a variable, a
//   function and a literal of an Enum type, and of an Option variable; FieldCaption as a column. In 1033, 2067, 1031, 1036, and with the
//   format region de-DE.
//   OnInitReport sets 2067: SaveAs, static Run, Run and RunModal of a variable, SaveAs in a trigger of another report, and Language of the
//   report variable read and set before the SaveAs.
//   FirstUse: reading or setting Language or FormatRegion of a report variable before and after a Run and a SaveAs, with an OnInitReport
//   that sets a language or a region, quits, or raises an error. In a report without OnInitReport: Language only.
//   Outside a report: the readers of a CaptionML in seven session languages.
// Facts: a field of the own data item writes the caption of the report language, any other Enum or Option source the name of the member, in every
//   language. Reading or setting Language or FormatRegion of a report variable that is new, also after a Run, runs OnInitReport.
//   Language of a report variable reads -1 where neither the variable nor OnInitReport set one; inside that report CurrReport.Language reads
//   the session language. A language of the variable wins over the one OnInitReport set.
//   After a quit in that OnInitReport the next SaveAs answers false and the next Run runs nothing.
//   A second SaveAs of one variable raises an error. FieldCaption, FieldRef.Caption, GetFilters, TableCaption, RecordRef.Caption and TestField
//   take the CaptionML entry of the language, else ENU; a field without an ENU entry gives its name.
// local object: the tests check the captions of the enums, tables and fields and the triggers of the reports.
// Probe: written against a local BC 28.5; every literal asserted below is what that tier produced.
// BC versions: 27, 28, 29

enum 60000 "LT RLF Kind"
{
    Extensible = false;

    value(0; " ") { Caption = ' ', Locked = true; }
    value(1; Invoice) { CaptionML = ENU = 'Invoice en', NLB = 'Invoice be', DEU = 'Invoice de'; }
}

enum 60001 "LT RLF Ext Kind"
{
    Extensible = true;

    value(0; " ") { Caption = ' ', Locked = true; }
    value(1; Base) { CaptionML = ENU = 'Base en', NLB = 'Base be', DEU = 'Base de'; }
}

enumextension 60000 "LT RLF Kind Ext" extends "LT RLF Ext Kind"
{
    value(60000; Added) { CaptionML = ENU = 'Added en', NLB = 'Added be', DEU = 'Added de'; }
}

table 60018 "LT RLF Row"
{
    CaptionML = ENU = 'Row en', NLB = 'Row be', DEU = 'Row de';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Enum "LT RLF Kind") { CaptionML = ENU = 'Kind en', NLB = 'Kind be', DEU = 'Kind de'; }
        field(3; Opt; Option)
        {
            OptionMembers = " ",Invoice,Plain,Bare;
            OptionCaptionML = ENU = ' ,O1 en,O2 en,O3 en', NLB = ' ,O1 be,O2 be,O3 be', DEU = ' ,O1 de,O2 de,O3 de';
        }
        field(4; ExtKind; Enum "LT RLF Ext Kind") { }
        field(5; Many; Integer) { CaptionML = ENU = 'Many en', DAN = 'Many da', DEU = 'Many de', FRA = 'Many fr', NLD = 'Many nl', NLB = 'Many be', ESP = 'Many es'; }
        field(6; NoEnu; Integer) { CaptionML = DEU = 'NoEnu de'; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 60019 "LT RLF Base Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Own; Integer) { CaptionML = ENU = 'Own en', NLB = 'Own be', DEU = 'Own de'; }
        field(3; Changed; Integer) { CaptionML = ENU = 'Changed en', NLB = 'Changed be', DEU = 'Changed de'; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 60001 "LT RLF Row Ext" extends "LT RLF Base Row"
{
    fields
    {
        field(60000; Extra; Integer) { CaptionML = ENU = 'Extra en', NLB = 'Extra be', DEU = 'Extra de'; }
        modify(Changed) { CaptionML = ENU = 'Modified en', NLB = 'Modified be', DEU = 'Modified de'; }
    }
}

// What the reports read when they start, and what they saw.
codeunit 60028 "LT RLF Mode"
{
    SingleInstance = true;

    var
        Place: Text;
        LanguageId: Integer;
        Seen: Text;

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

    procedure Note(Name: Text; Value: Integer)
    begin
        Seen += Name + '=' + Format(Value, 0, 9) + ';';
    end;

    procedure NoteText(Name: Text; Value: Text)
    begin
        Seen += Name + '=' + Value + ';';
    end;

    procedure TakeSeen() Result: Text
    begin
        Result := Seen;
        Seen := '';
    end;
}

report 60000 "LT RLF Rpt"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "LT RLF Row")
        {
            DataItemTableView = sorting("Entry No.");
            column(OwnEnum; Kind) { }
            column(OwnEnumQ; Row.Kind) { }
            column(OwnEnumP; (Kind)) { }
            column(OwnOptQ; Row.Opt) { }
            column(OwnOptP; (Opt)) { }
            column(ExtEnum; ExtKind) { }
            column(OptVarC; OptVar) { }
            column(EnumFn; GetKind()) { }
            column(EnumLit; Enum::"LT RLF Kind"::Invoice) { }
            column(GlobEnum; Other.Kind) { }
            column(GlobOpt; Other.Opt) { }
            column(TrigText; TriggerText) { }
            column(OptVarT; Format(OptVar)) { }
            column(EnumVarT; Format(KindVar)) { }
            column(GlobEnumT; Format(Other.Kind)) { }
            column(EnumFnT; Format(GetKind())) { }
            column(EnumLitT; Format(Enum::"LT RLF Kind"::Invoice)) { }
            column(Cap; FieldCaption(Kind)) { }
            column(CapQ; Row.FieldCaption(Kind)) { }
            column(CapGlob; Other.FieldCaption(Kind)) { }
            column(CapRef; FieldRefCaption) { }
            dataitem(Child; "LT RLF Row")
            {
                DataItemLink = "Entry No." = field("Entry No.");
                DataItemTableView = sorting("Entry No.");
                column(ParentOpt; Row.Opt) { }
                column(ParentEnumT; Format(Row.Kind)) { }
                dataitem(Grand; "LT RLF Row")
                {
                    DataItemLink = "Entry No." = field("Entry No.");
                    DataItemTableView = sorting("Entry No.");
                    column(GrandOwn; Kind) { }
                    column(GrandOwnOpt; Opt) { }
                    column(GrandParent; Child.Kind) { }
                    column(GrandTop; Row.Kind) { }
                    column(GrandTopOpt; Row.Opt) { }
                }
            }

            trigger OnAfterGetRecord()
            var
                RecRef: RecordRef;
            begin
                KindVar := Kind;
                OptVar := Opt;
                Other := Row;
                TriggerText := Format(Kind) + '/' + Format(Opt) + '/' + Format(KindVar);
                RecRef.GetTable(Row);
                FieldRefCaption := RecRef.Field(2).Caption();
            end;
        }
    }

    var
        Other: Record "LT RLF Row";
        Mode: Codeunit "LT RLF Mode";
        KindVar: Enum "LT RLF Kind";
        OptVar: Option " ",Invoice,Plain,Bare;
        FieldRefCaption: Text;
        TriggerText: Text;

    trigger OnPreReport()
    begin
        if Mode.GetLanguageId() <> 0 then
            CurrReport.Language := Mode.GetLanguageId();
        if Mode.Is('region') then
            CurrReport.FormatRegion := 'de-DE';
    end;

    local procedure GetKind(): Enum "LT RLF Kind"
    begin
        exit(KindVar);
    end;
}

reportextension 60000 "LT RLF Rpt Ext" extends "LT RLF Rpt"
{
    dataset
    {
        add(Row)
        {
            column(XOwnEnum; Kind) { }
            column(XOwnOpt; Opt) { }
            column(XVar; XKindVar) { }
        }
        modify(Row)
        {
            trigger OnAfterAfterGetRecord()
            begin
                XKindVar := Row.Kind;
            end;
        }
    }

    var
        XKindVar: Enum "LT RLF Kind";
}

// Sets the language in OnInitReport while the mode is 'init', and notes the languages every trigger reads.
report 60001 "LT RLF Init Rpt"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "LT RLF Row")
        {
            DataItemTableView = sorting("Entry No.");
            column(OwnEnum; Kind) { }

            trigger OnAfterGetRecord()
            begin
                Mode.Note('row', CurrReport.Language);
                Mode.NoteText('text', Format(Kind));
            end;
        }
    }

    var
        Mode: Codeunit "LT RLF Mode";

    trigger OnInitReport()
    begin
        Mode.Note('init', CurrReport.Language);
        if Mode.Is('init') then
            CurrReport.Language := Mode.GetLanguageId();
        if Mode.Is('init region') then
            CurrReport.FormatRegion := 'de-DE';
        if Mode.Is('quit') then
            CurrReport.Quit();
        if Mode.Is('error') then
            Error('init fails');
    end;

    trigger OnPreReport()
    begin
        Mode.Note('pre', CurrReport.Language);
        Mode.Note('session', GlobalLanguage());
    end;

    trigger OnPostReport()
    begin
        Mode.Note('post', CurrReport.Language);
    end;
}

report 60002 "LT RLF Proc Rpt"
{
    ProcessingOnly = true;
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "LT RLF Row")
        {
            DataItemTableView = sorting("Entry No.");

            trigger OnAfterGetRecord()
            begin
                Mode.Note('row', CurrReport.Language);
                Mode.NoteText('text', Format(Kind));
            end;
        }
    }

    var
        Mode: Codeunit "LT RLF Mode";

    trigger OnInitReport()
    begin
        Mode.Note('init', CurrReport.Language);
        if Mode.Is('init') then
            CurrReport.Language := Mode.GetLanguageId();
        if Mode.Is('init region') then
            CurrReport.FormatRegion := 'de-DE';
        if Mode.Is('quit') then
            CurrReport.Quit();
    end;

    trigger OnPreReport()
    begin
        Mode.Note('pre', CurrReport.Language);
        Mode.Note('session', GlobalLanguage());
    end;

    trigger OnPostReport()
    begin
        Mode.Note('post', CurrReport.Language);
    end;
}

// Runs "LT RLF Init Rpt" from its own trigger and notes its own language around that run.
report 60004 "LT RLF Outer Rpt"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "LT RLF Row")
        {
            DataItemTableView = sorting("Entry No.");
            column(OwnEnum; Kind) { }

            trigger OnAfterGetRecord()
            var
                TempBlob: Codeunit "Temp Blob";
                Inner: Report "LT RLF Init Rpt";
                OutS: OutStream;
            begin
                Mode.Note('outer before', CurrReport.Language);
                TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
                Inner.SaveAs('', ReportFormat::Xml, OutS);
                Mode.Note('outer after', CurrReport.Language);
                Mode.Note('session after', GlobalLanguage());
                Mode.NoteText('outer text', Format(Kind));
            end;
        }
    }

    var
        Mode: Codeunit "LT RLF Mode";

    trigger OnPreReport()
    begin
        if Mode.Is('outer 1031') then
            CurrReport.Language := 1031;
    end;
}

codeunit 60029 "LT RLF Tests"
{
    // The report language and the columns next to those of ReportLanguageEnumColumns.al: which sources write a caption, and where a
    // language set in OnInitReport is in force.

    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "LT RLF Mode";

    local procedure Initialize()
    var
        Row: Record "LT RLF Row";
    begin
        Row.DeleteAll(false);
        Mode.SetMode('', 0);
        Mode.TakeSeen();
    end;

    local procedure SeedRow(KindValue: Integer; ExtValue: Integer)
    var
        Row: Record "LT RLF Row";
    begin
        Row.Init();
        Row."Entry No." := 1;
        Row.Kind := Enum::"LT RLF Kind".FromInteger(KindValue);
        Row.Opt := KindValue;
        Row.ExtKind := Enum::"LT RLF Ext Kind".FromInteger(ExtValue);
        Row.Insert(false);
    end;

    local procedure Columns(var TempBlob: Codeunit "Temp Blob") Result: Text
    var
        InS: InStream;
        Line: Text;
    begin
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Line := Line.Trim();
            if Line.StartsWith('<Column name="') then
                Result += Line.Replace('<Column name="', '').Replace('</Column>', ';').Replace('">', '=').Replace('" />', '=;');
        end;
    end;

    local procedure RunColumns(var Observer: Codeunit "Probe Observer"; Place: Text; LanguageId: Integer; ExtValue: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Rpt";
        OutS: OutStream;
        All: Text;
        Column: Text;
    begin
        SeedRow(1, ExtValue);
        Mode.SetMode(Place, LanguageId);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
        Mode.SetMode('', 0);
        All := Columns(TempBlob);
        foreach Column in All.Split(';') do
            if Column.Contains('=') then
                Observer.Observe(CopyStr(Column, 1, StrPos(Column, '=') - 1), CopyStr(Column, StrPos(Column, '=') + 1));
    end;

    // One line per column, in the order of the XML: Verify() compares in order.
    local procedure ExpectColumns(var Observer: Codeunit "Probe Observer"; Suffix: Text; ExtMember: Text)
    begin
        Observer.Expect('OwnEnum', 'Invoice ' + Suffix);
        Observer.Expect('OwnEnumQ', 'Invoice ' + Suffix);
        Observer.Expect('OwnEnumP', 'Invoice');
        Observer.Expect('OwnOptQ', 'O1 ' + Suffix);
        Observer.Expect('OwnOptP', 'Invoice');
        Observer.Expect('ExtEnum', ExtMember + ' ' + Suffix);
        Observer.Expect('OptVarC', 'Invoice');
        Observer.Expect('EnumFn', 'Invoice');
        Observer.Expect('EnumLit', 'Invoice');
        Observer.Expect('GlobEnum', 'Invoice');
        Observer.Expect('GlobOpt', 'Invoice');
        Observer.Expect('TrigText', 'Invoice ' + Suffix + '/O1 ' + Suffix + '/Invoice ' + Suffix);
        Observer.Expect('OptVarT', 'Invoice');
        Observer.Expect('EnumVarT', 'Invoice ' + Suffix);
        Observer.Expect('GlobEnumT', 'Invoice ' + Suffix);
        Observer.Expect('EnumFnT', 'Invoice ' + Suffix);
        Observer.Expect('EnumLitT', 'Invoice ' + Suffix);
        Observer.Expect('Cap', 'Kind ' + Suffix);
        Observer.Expect('CapQ', 'Kind ' + Suffix);
        Observer.Expect('CapGlob', 'Kind ' + Suffix);
        Observer.Expect('CapRef', 'Kind ' + Suffix);
        Observer.Expect('XOwnEnum', 'Invoice ' + Suffix);
        Observer.Expect('XOwnOpt', 'O1 ' + Suffix);
        Observer.Expect('XVar', 'Invoice');
        Observer.Expect('ParentOpt', 'Invoice');
        Observer.Expect('ParentEnumT', 'Invoice ' + Suffix);
        Observer.Expect('GrandOwn', 'Invoice ' + Suffix);
        Observer.Expect('GrandOwnOpt', 'O1 ' + Suffix);
        Observer.Expect('GrandParent', 'Invoice');
        Observer.Expect('GrandTop', 'Invoice');
        Observer.Expect('GrandTopOpt', 'Invoice');
    end;

    [Test]
    procedure ColumnSources_SessionOnly_1033()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        RunColumns(Observer, '', 0, 1);
        ExpectColumns(Observer, 'en', 'Base');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSources_Language_2067()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        RunColumns(Observer, '', 2067, 60000);
        ExpectColumns(Observer, 'be', 'Added');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSources_Language_1031()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        RunColumns(Observer, '', 1031, 60000);
        ExpectColumns(Observer, 'de', 'Added');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSources_Language_1036()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        RunColumns(Observer, '', 1036, 60000);
        ExpectColumns(Observer, 'en', 'Added');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSources_Language_1031_Region_deDE()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        RunColumns(Observer, 'region', 1031, 1);
        ExpectColumns(Observer, 'de', 'Base');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSources_Region_deDE_Only()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        RunColumns(Observer, 'region', 0, 1);
        ExpectColumns(Observer, 'en', 'Base');
        Observer.Verify();
    end;

    [Test]
    procedure InitLanguage_SecondSaveAs_SameVariable()
    var
        Observer: Codeunit "Probe Observer";
        FirstBlob: Codeunit "Temp Blob";
        SecondBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Init Rpt";
        FirstOut: OutStream;
        SecondOut: OutStream;
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        FirstBlob.CreateOutStream(FirstOut, TextEncoding::UTF8);
        Rpt.SaveAs('', ReportFormat::Xml, FirstOut);
        Observer.Observe('seen 1', Mode.TakeSeen());
        SecondBlob.CreateOutStream(SecondOut, TextEncoding::UTF8);
        asserterror Rpt.SaveAs('', ReportFormat::Xml, SecondOut);
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('seen 2', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Observe('columns 1', Columns(FirstBlob));
        Observer.Expect('seen 1', 'init=1033;pre=2067;session=1033;row=2067;text=Invoice be;post=2067;');
        Observer.Expect('error', 'The object has been run. Use the function CLEAR(Report).');
        Observer.Expect('seen 2', '');
        Observer.Expect('columns 1', 'OwnEnum=Invoice be;');
        Observer.Verify();
    end;

    [Test]
    procedure InitLanguage_SecondSaveAs_InitSetsNoneThen()
    var
        Observer: Codeunit "Probe Observer";
        FirstBlob: Codeunit "Temp Blob";
        SecondBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Init Rpt";
        FirstOut: OutStream;
        SecondOut: OutStream;
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        FirstBlob.CreateOutStream(FirstOut, TextEncoding::UTF8);
        Rpt.SaveAs('', ReportFormat::Xml, FirstOut);
        Mode.SetMode('', 0);
        Mode.TakeSeen();
        SecondBlob.CreateOutStream(SecondOut, TextEncoding::UTF8);
        asserterror Rpt.SaveAs('', ReportFormat::Xml, SecondOut);
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('seen 2', Mode.TakeSeen());
        Observer.Expect('error', 'The object has been run. Use the function CLEAR(Report).');
        Observer.Expect('seen 2', '');
        Observer.Verify();
    end;

    [Test]
    procedure InitLanguage_ReportVariableLanguage()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Init Rpt";
        OutS: OutStream;
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Rpt.Language := 1031;
        Observer.Observe('seen set', Mode.TakeSeen());
        Observer.Observe('variable', Format(Rpt.Language, 0, 9));
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
        Observer.Observe('seen run', Mode.TakeSeen());
        Observer.Observe('variable after', Format(Rpt.Language, 0, 9));
        Mode.SetMode('', 0);
        Observer.Observe('columns', Columns(TempBlob));
        Observer.Expect('seen set', 'init=1033;');
        Observer.Expect('variable', '1031');
        Observer.Expect('seen run', 'pre=1031;session=1033;row=1031;text=Invoice de;post=1031;');
        Observer.Expect('variable after', '1031');
        Observer.Expect('columns', 'OwnEnum=Invoice de;');
        Observer.Verify();
    end;

    [Test]
    procedure InitLanguage_ReadThroughTheVariable()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Observer.Observe('variable', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('variable', '2067');
        Observer.Expect('seen', 'init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure InitLanguage_StaticRun()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Report.Run(Report::"LT RLF Proc Rpt", false);
        Observer.Observe('seen', Mode.TakeSeen());
        Observer.Observe('session', Format(GlobalLanguage(), 0, 9));
        Mode.SetMode('', 0);
        Observer.Expect('seen', 'init=1033;pre=2067;session=1033;row=2067;text=Invoice be;post=2067;');
        Observer.Expect('session', '1033');
        Observer.Verify();
    end;

    [Test]
    procedure InitLanguage_VariableRun()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Observer.Observe('seen', Mode.TakeSeen());
        Observer.Observe('session', Format(GlobalLanguage(), 0, 9));
        Mode.SetMode('', 0);
        Observer.Expect('seen', 'init=1033;pre=2067;session=1033;row=2067;text=Invoice be;post=2067;');
        Observer.Expect('session', '1033');
        Observer.Verify();
    end;

    [Test]
    procedure InitLanguage_VariableRunModal()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Rpt.UseRequestPage(false);
        Rpt.RunModal();
        Observer.Observe('seen', Mode.TakeSeen());
        Observer.Observe('session', Format(GlobalLanguage(), 0, 9));
        Mode.SetMode('', 0);
        Observer.Expect('seen', 'init=1033;pre=2067;session=1033;row=2067;text=Invoice be;post=2067;');
        Observer.Expect('session', '1033');
        Observer.Verify();
    end;

    [Test]
    procedure InitLanguage_ReportAround_NoLanguage()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Around(Observer, 'init', 2067);
        Observer.Expect('seen', 'outer before=1033;init=1033;pre=2067;session=1033;row=2067;text=Invoice be;post=2067;outer after=1033;session after=1033;outer text=Invoice en;');
        Observer.Expect('session', '1033');
        Observer.Expect('columns', 'OwnEnum=Invoice en;');
        Observer.Verify();
    end;

    [Test]
    procedure InnerReport_ReportAroundInAnotherLanguage()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Around(Observer, 'outer 1031', 0);
        Observer.Expect('seen', 'outer before=1031;init=1031;pre=1031;session=1033;row=1031;text=Invoice de;post=1031;outer after=1031;session after=1033;outer text=Invoice de;');
        Observer.Expect('session', '1033');
        Observer.Expect('columns', 'OwnEnum=Invoice de;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadTwice()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Observer.Observe('first', Format(Rpt.Language, 0, 9));
        Observer.Observe('second', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('first', '2067');
        Observer.Expect('second', '2067');
        Observer.Expect('seen', 'init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadAfterClear()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Observer.Observe('first', Format(Rpt.Language, 0, 9));
        Clear(Rpt);
        Observer.Observe('second', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('first', '2067');
        Observer.Expect('second', '2067');
        Observer.Expect('seen', 'init=1033;init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadAfterRun_InitSets()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen read', Mode.TakeSeen());
        Rpt.Run();
        Observer.Observe('seen run 2', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('seen run 1', 'init=1033;pre=2067;session=1033;row=2067;text=Invoice be;post=2067;');
        Observer.Expect('language', '2067');
        Observer.Expect('seen read', 'init=1033;');
        Observer.Expect('seen run 2', 'pre=2067;session=1033;row=2067;text=Invoice be;post=2067;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadAfterRun_NoneSet()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen read', Mode.TakeSeen());
        Rpt.Run();
        Observer.Observe('seen run 2', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('seen run 1', 'init=1033;pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Expect('language', '-1');
        Observer.Expect('seen read', 'init=1033;');
        Observer.Expect('seen run 2', 'pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadAfterRun_InitSetsNoneThen()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Rpt.Run();
        Observer.Observe('seen run 2', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('seen run 1', 'init=1033;pre=2067;session=1033;row=2067;text=Invoice be;post=2067;');
        Observer.Expect('language', '-1');
        Observer.Expect('seen run 2', 'init=1033;pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_SetThenRun()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Rpt.UseRequestPage(false);
        Rpt.Language := 1031;
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Rpt.Run();
        Observer.Observe('seen run 2', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('seen run 1', 'init=1033;pre=1031;session=1033;row=1031;text=Invoice de;post=1031;');
        Observer.Expect('language', '-1');
        Observer.Expect('seen run 2', 'init=1033;pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_SetAfterRun()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Rpt.Language := 1031;
        Observer.Observe('seen set', Mode.TakeSeen());
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Rpt.Run();
        Observer.Observe('seen run 2', Mode.TakeSeen());
        Observer.Observe('language after', Format(Rpt.Language, 0, 9));
        Mode.SetMode('', 0);
        Observer.Expect('seen run 1', 'init=1033;pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Expect('seen set', 'init=1033;');
        Observer.Expect('language', '1031');
        Observer.Expect('seen run 2', 'pre=1031;session=1033;row=1031;text=Invoice de;post=1031;');
        Observer.Expect('language after', '-1');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_Quit_ReadThenSaveAs()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Init Rpt";
        OutS: OutStream;
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('quit', 0);
        Observer.Observe('first', Format(Rpt.Language, 0, 9));
        Observer.Observe('second', Format(Rpt.Language, 0, 9));
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Observer.Observe('saved', Format(Rpt.SaveAs('', ReportFormat::Xml, OutS), 0, 9));
        Observer.Observe('written', Format(TempBlob.HasValue(), 0, 9));
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('first', '-1');
        Observer.Expect('second', '-1');
        Observer.Expect('saved', 'false');
        Observer.Expect('written', 'false');
        Observer.Expect('seen', 'init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_Quit_SetThenSaveAs()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Init Rpt";
        OutS: OutStream;
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('quit', 0);
        Rpt.Language := 1031;
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Observer.Observe('saved', Format(Rpt.SaveAs('', ReportFormat::Xml, OutS), 0, 9));
        Observer.Observe('written', Format(TempBlob.HasValue(), 0, 9));
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('language', '1031');
        Observer.Expect('saved', 'false');
        Observer.Expect('written', 'false');
        Observer.Expect('seen', 'init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_Quit_ReadThenRunTwice()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('quit', 0);
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Rpt.Run();
        Observer.Observe('seen run 2', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('language', '-1');
        Observer.Expect('seen run 1', 'init=1033;');
        Observer.Expect('seen run 2', 'init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_Quit_SetThenRun()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('quit', 0);
        Rpt.Language := 1031;
        Rpt.Run();
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('seen', 'init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_InitFails_RunsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('error', 0);
        asserterror Observer.Observe('first', Format(Rpt.Language, 0, 9));
        Observer.Observe('error 1', GetLastErrorText());
        asserterror Observer.Observe('second', Format(Rpt.Language, 0, 9));
        Observer.Observe('error 2', GetLastErrorText());
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('error 1', 'init fails');
        Observer.Expect('error 2', 'init fails');
        Observer.Expect('seen', 'init=1033;init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadAfterSaveAs_NoneSet()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Init Rpt";
        OutS: OutStream;
    begin
        Initialize();
        SeedRow(1, 1);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Observer.Observe('saved', Format(Rpt.SaveAs('', ReportFormat::Xml, OutS), 0, 9));
        Observer.Observe('written', Format(TempBlob.HasValue(), 0, 9));
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('saved', 'true');
        Observer.Expect('written', 'true');
        Observer.Expect('language', '-1');
        Observer.Expect('seen', 'init=1033;pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadAfterSaveAs_InitSets()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Init Rpt";
        OutS: OutStream;
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Observer.Observe('saved', Format(Rpt.SaveAs('', ReportFormat::Xml, OutS), 0, 9));
        Observer.Observe('written', Format(TempBlob.HasValue(), 0, 9));
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('saved', 'true');
        Observer.Expect('written', 'true');
        Observer.Expect('language', '2067');
        Observer.Expect('seen', 'init=1033;pre=2067;session=1033;row=2067;text=Invoice be;post=2067;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadAfterSaveAs_LanguageAndRegion()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RLF Init Rpt";
        OutS: OutStream;
    begin
        Initialize();
        SeedRow(1, 1);
        Rpt.Language := 1031;
        Rpt.FormatRegion := 'de-DE';
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Observer.Observe('saved', Format(Rpt.SaveAs('', ReportFormat::Xml, OutS), 0, 9));
        Observer.Observe('written', Format(TempBlob.HasValue(), 0, 9));
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Observer.Observe('region', Rpt.FormatRegion);
        Observer.Observe('seen', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('saved', 'true');
        Observer.Expect('written', 'true');
        Observer.Expect('language', '1031');
        Observer.Expect('region', 'de-DE');
        Observer.Expect('seen', 'init=1033;pre=1031;session=1033;row=1031;text=Invoice de;post=1031;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadRegion()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        Observer.Observe('region', Rpt.FormatRegion);
        Observer.Observe('seen read', Mode.TakeSeen());
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen after', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('region', '');
        Observer.Expect('seen read', 'init=1033;');
        Observer.Expect('language', '2067');
        Observer.Expect('seen after', '');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadRegion_InitSetsRegion()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init region', 0);
        Observer.Observe('region', Rpt.FormatRegion);
        Observer.Observe('seen read', Mode.TakeSeen());
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Mode.SetMode('', 0);
        Observer.Expect('region', 'de-DE');
        Observer.Expect('seen read', 'init=1033;');
        Observer.Expect('language', '-1');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_SetRegion()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Rpt.FormatRegion := 'de-DE';
        Observer.Observe('seen set', Mode.TakeSeen());
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Observer.Observe('region', Rpt.FormatRegion);
        Observer.Observe('seen after', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('seen set', 'init=1033;');
        Observer.Expect('language', '-1');
        Observer.Expect('region', 'de-DE');
        Observer.Expect('seen after', '');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_ReadRegionAfterRun_InitSets()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init region', 0);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Observer.Observe('region', Rpt.FormatRegion);
        Observer.Observe('seen read', Mode.TakeSeen());
        Rpt.Run();
        Observer.Observe('seen run 2', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('seen run 1', 'init=1033;pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Expect('region', 'de-DE');
        Observer.Expect('seen read', 'init=1033;');
        Observer.Expect('seen run 2', 'pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_SetRegionThenRun()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Rpt.UseRequestPage(false);
        Rpt.FormatRegion := 'de-DE';
        Observer.Observe('seen set 1', Mode.TakeSeen());
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Observer.Observe('region after', Rpt.FormatRegion);
        Observer.Observe('seen read', Mode.TakeSeen());
        Observer.Expect('seen set 1', 'init=1033;');
        Observer.Expect('seen run 1', 'pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Expect('region after', '');
        Observer.Expect('seen read', 'init=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_SetRegionAfterRun()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Proc Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Observer.Observe('seen run 1', Mode.TakeSeen());
        Rpt.FormatRegion := 'de-DE';
        Observer.Observe('seen set', Mode.TakeSeen());
        Observer.Observe('region', Rpt.FormatRegion);
        Rpt.Run();
        Observer.Observe('seen run 2', Mode.TakeSeen());
        Observer.Expect('seen run 1', 'init=1033;pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Expect('seen set', 'init=1033;');
        Observer.Expect('region', 'de-DE');
        Observer.Expect('seen run 2', 'pre=1033;session=1033;row=1033;text=Invoice en;post=1033;');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_NoInitReport()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Observer.Observe('first', Format(Rpt.Language, 0, 9));
        Rpt.Language := 1031;
        Observer.Observe('second', Format(Rpt.Language, 0, 9));
        Mode.SetMode('', 0);
        Observer.Expect('first', '-1');
        Observer.Expect('second', '1031');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_SessionLanguage1031()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
        Before: Integer;
    begin
        Initialize();
        SeedRow(1, 1);
        Before := GlobalLanguage();
        GlobalLanguage(1031);
        Observer.Observe('in 1031', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.TakeSeen());
        GlobalLanguage(Before);
        Observer.Observe('in 1033', Format(Rpt.Language, 0, 9));
        Mode.SetMode('', 0);
        Observer.Expect('in 1031', '-1');
        Observer.Expect('seen', 'init=1031;');
        Observer.Expect('in 1033', '-1');
        Observer.Verify();
    end;

    [Test]
    procedure FirstUse_SetZero()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RLF Init Rpt";
    begin
        Initialize();
        SeedRow(1, 1);
        Mode.SetMode('init', 2067);
        asserterror Rpt.Language := 0;
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('seen set', Mode.TakeSeen());
        Observer.Observe('language', Format(Rpt.Language, 0, 9));
        Observer.Observe('seen after', Mode.TakeSeen());
        Mode.SetMode('', 0);
        Observer.Expect('error', 'Invalid language ID supplied: 0.');
        Observer.Expect('seen set', 'init=1033;');
        Observer.Expect('language', '2067');
        Observer.Expect('seen after', '');
        Observer.Verify();
    end;

    local procedure Around(var Observer: Codeunit "Probe Observer"; Place: Text; LanguageId: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        Outer: Report "LT RLF Outer Rpt";
        OutS: OutStream;
    begin
        SeedRow(1, 1);
        Mode.SetMode(Place, LanguageId);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Outer.SaveAs('', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.TakeSeen());
        Observer.Observe('session', Format(GlobalLanguage(), 0, 9));
        Mode.SetMode('', 0);
        Observer.Observe('columns', Columns(TempBlob));
    end;
}

codeunit 60295 "LT RLF Caption Tests"
{
    // FieldCaption, FieldRef.Caption and the other readers of a CaptionML in the session language, outside a report.

    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        Row: Record "LT RLF Row";
        BaseRow: Record "LT RLF Base Row";
    begin
        Row.DeleteAll(false);
        BaseRow.DeleteAll(false);
    end;

    local procedure FieldCaptions(var Observer: Codeunit "Probe Observer"; LanguageId: Integer; Suffix: Text; ManySuffix: Text; NoEnu: Text)
    var
        Row: Record "LT RLF Row";
        BaseRow: Record "LT RLF Base Row";
        RecRef: RecordRef;
        SessionLanguage: Integer;
    begin
        SessionLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Observer.Observe('FieldCaption', Row.FieldCaption(Kind));
        Observer.Observe('FieldCaption many', Row.FieldCaption(Many));
        Observer.Observe('FieldCaption no ENU', Row.FieldCaption(NoEnu));
        RecRef.GetTable(Row);
        Observer.Observe('FieldRef.Caption', RecRef.Field(2).Caption());
        Observer.Observe('extended table', BaseRow.FieldCaption(Own));
        Observer.Observe('field of extension', BaseRow.FieldCaption(Extra));
        Observer.Observe('modified caption', BaseRow.FieldCaption(Changed));
        Row.SetRange(Many, 1);
        Observer.Observe('GetFilters many', Row.GetFilters());
        Row.Reset();
        Row.SetRange(Kind, Row.Kind::Invoice);
        Observer.Observe('GetFilters', Row.GetFilters());
        GlobalLanguage(SessionLanguage);
        Observer.Expect('FieldCaption', 'Kind ' + Suffix);
        Observer.Expect('FieldCaption many', 'Many ' + ManySuffix);
        Observer.Expect('FieldCaption no ENU', NoEnu);
        Observer.Expect('FieldRef.Caption', 'Kind ' + Suffix);
        Observer.Expect('extended table', 'Own ' + Suffix);
        Observer.Expect('field of extension', 'Extra ' + Suffix);
        Observer.Expect('modified caption', 'Modified ' + Suffix);
        Observer.Expect('GetFilters many', 'Many ' + ManySuffix + ': 1');
        Observer.Expect('GetFilters', 'Kind ' + Suffix + ': Invoice ' + Suffix);
    end;

    local procedure TableCaptions(var Observer: Codeunit "Probe Observer"; LanguageId: Integer; Suffix: Text)
    var
        Row: Record "LT RLF Row";
        RecRef: RecordRef;
        SessionLanguage: Integer;
    begin
        SessionLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        RecRef.GetTable(Row);
        Observer.Observe('TableCaption', Row.TableCaption());
        Observer.Observe('RecordRef.Caption', RecRef.Caption());
        GlobalLanguage(SessionLanguage);
        Observer.Expect('TableCaption', 'Row ' + Suffix);
        Observer.Expect('RecordRef.Caption', 'Row ' + Suffix);
    end;

    local procedure TestFieldError(LanguageId: Integer) ErrorText: Text
    var
        Row: Record "LT RLF Row";
        SessionLanguage: Integer;
    begin
        SessionLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        asserterror Row.TestField(Many);
        ErrorText := GetLastErrorText();
        GlobalLanguage(SessionLanguage);
    end;

    [Test]
    procedure CaptionML_Session_1033()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FieldCaptions(Observer, 1033, 'en', 'en', 'NoEnu');
        Observer.Verify();
    end;

    [Test]
    procedure CaptionML_Session_1031()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FieldCaptions(Observer, 1031, 'de', 'de', 'NoEnu de');
        Observer.Verify();
    end;

    [Test]
    procedure CaptionML_Session_2067()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FieldCaptions(Observer, 2067, 'be', 'be', 'NoEnu');
        Observer.Verify();
    end;

    [Test]
    procedure CaptionML_Session_1036()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FieldCaptions(Observer, 1036, 'en', 'fr', 'NoEnu');
        Observer.Verify();
    end;

    [Test]
    procedure CaptionML_Session_1043()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FieldCaptions(Observer, 1043, 'en', 'nl', 'NoEnu');
        Observer.Verify();
    end;

    [Test]
    procedure CaptionML_Session_1030()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FieldCaptions(Observer, 1030, 'en', 'da', 'NoEnu');
        Observer.Verify();
    end;

    [Test]
    procedure CaptionML_Session_1034()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        FieldCaptions(Observer, 1034, 'en', 'es', 'NoEnu');
        Observer.Verify();
    end;

    [Test]
    procedure TableCaptionML_Session_1033()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        TableCaptions(Observer, 1033, 'en');
        Observer.Verify();
    end;

    [Test]
    procedure TableCaptionML_Session_1031()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        TableCaptions(Observer, 1031, 'de');
        Observer.Verify();
    end;

    [Test]
    procedure TableCaptionML_Session_2067()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        TableCaptions(Observer, 2067, 'be');
        Observer.Verify();
    end;

    [Test]
    procedure TableCaptionML_Session_1036()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        TableCaptions(Observer, 1036, 'en');
        Observer.Verify();
    end;

    [Test]
    procedure TableCaptionML_Session_1043()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        TableCaptions(Observer, 1043, 'en');
        Observer.Verify();
    end;

    [Test]
    procedure TableCaptionML_Session_1030()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        TableCaptions(Observer, 1030, 'en');
        Observer.Verify();
    end;

    [Test]
    procedure TableCaptionML_Session_1034()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        TableCaptions(Observer, 1034, 'en');
        Observer.Verify();
    end;

    [Test]
    procedure TestFieldCaptionML_Session_1033()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Observer.Observe('TestField', TestFieldError(1033));
        Observer.Expect('TestField', 'Many en must have a value in Row en: Entry No.=0. It cannot be zero or empty.');
        Observer.Verify();
    end;

    [Test]
    procedure TestFieldCaptionML_Session_1031()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Observer.Observe('TestField', TestFieldError(1031));
        Observer.Expect('TestField', '''Many de'' muss in ''Row de'' einen Wert enthalten: ''Entry No.=0''. Der Wert darf nicht null oder leer sein.');
        Observer.Verify();
    end;

    [Test]
    procedure TestFieldCaptionML_Session_2067()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Observer.Observe('TestField', TestFieldError(2067));
        Observer.Expect('TestField', 'Many be moet een waarde hebben in Row be: Entry No.=0. Het veld kan niet nul of leeg zijn.');
        Observer.Verify();
    end;

    [Test]
    procedure TestFieldCaptionML_Session_1036()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Observer.Observe('TestField', TestFieldError(1036));
        Observer.Expect('TestField', 'Many fr doit avoir une valeur dans Row en: Entry No.=0. Il ne peut pas être vide ou nul.');
        Observer.Verify();
    end;

    [Test]
    procedure TestFieldCaptionML_Session_1043()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Observer.Observe('TestField', TestFieldError(1043));
        Observer.Expect('TestField', 'Many nl moet een waarde hebben in Row en: Entry No.=0. Het veld kan niet nul of leeg zijn.');
        Observer.Verify();
    end;

    [Test]
    procedure TestFieldCaptionML_Session_1030()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Observer.Observe('TestField', TestFieldError(1030));
        Observer.Expect('TestField', 'Many da skal have en værdi i Row en: Entry No.=0. Det kan ikke være  nul eller tomt.');
        Observer.Verify();
    end;

    [Test]
    procedure TestFieldCaptionML_Session_1034()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Observer.Observe('TestField', TestFieldError(1034));
        Observer.Expect('TestField', 'Many es debe tener un valor en Row en: Entry No.=0. No puede ser cero ni estar vacío.');
        Observer.Verify();
    end;
}
