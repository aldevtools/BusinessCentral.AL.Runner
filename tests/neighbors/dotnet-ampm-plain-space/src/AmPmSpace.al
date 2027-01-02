// The space before AM and PM in .NET texts: every reader of the session's .NET culture beside the forms of
// corpus:"LT DotNet DtAmPmSpace", and the culture objects that must keep .NET's own U+202F.
dotnet
{
    assembly("mscorlib")
    {
        type("System.DateTime"; NbDt) { }
        type("System.DateTimeOffset"; NbOff) { }
        type("System.String"; NbStr) { }
        type("System.Threading.Thread"; NbThread) { }
        type("System.Globalization.CultureInfo"; NbCi) { }
        type("System.Globalization.DateTimeFormatInfo"; NbDfi) { }
    }
}

codeunit 77300 "Nb AmPm Facts"
{
    // The text with U+202F written as #.
    procedure Languages() L: List of [Integer]
    begin
        L.AddRange(1031, 1036, 2057, 1041, 1025);
    end;

    procedure Spell(S: Text) R: Text
    var
        i: Integer;
        C: Integer;
    begin
        for i := 1 to StrLen(S) do begin
            C := S[i];
            if C = 8239 then
                R += '#'
            else
                R += CopyStr(S, i, 1);
        end;
    end;

    procedure Narrow(S: Text) R: Text
    var
        N: Text[1];
    begin
        N[1] := 8239;
        exit(ConvertStr(S, '#', N));
    end;

    procedure ThreePm(): Text
    var
        Dn: DotNet NbDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        exit(Spell(Dn.ToString() + '|' + Dn.ToString('t')));
    end;

    procedure Want(Is: Text; Expected: Text)
    begin
        if Is <> Expected then
            Error('is [%1], expected [%2]', Is, Expected);
    end;
}

codeunit 77301 "Nb AmPm Log"
{
    SingleInstance = true;

    var
        Line: Text;
        Mode: Text;

    procedure Start(NewMode: Text)
    begin
        Line := '';
        Mode := NewMode;
    end;

    procedure Is(What: Text): Boolean
    begin
        exit(Mode = What);
    end;

    procedure Add(S: Text)
    begin
        Line += S + ';';
    end;

    procedure Take() R: Text
    begin
        R := Line;
        Line := '';
    end;
}

table 77313 "Nb AmPm Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Content; Blob) { }
    }
}

codeunit 77302 "Nb AmPm Run"
{
    trigger OnRun()
    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
    begin
        Log.Add(F.ThreePm());
    end;
}

report 77303 "Nb AmPm No Region"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        Log.Add(F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

report 77304 "Nb AmPm Request"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
        }
    }

    requestpage
    {
        trigger OnOpenPage()
        begin
            Log.Add(F.ThreePm());
        end;
    }

    procedure Show(): Text
    begin
        exit(F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

report 77305 "Nb AmPm Us"
{
    UseRequestPage = false;
    FormatRegion = 'en-US';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(No; Number) { }

            trigger OnAfterGetRecord()
            begin
                Log.Add(F.ThreePm());
            end;
        }
    }

    trigger OnPreReport()
    begin
        Log.Add(F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

report 77307 "Nb AmPm Us Set"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                Log.Add(F.ThreePm());
            end;
        }
    }

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := 'en-US';
        Log.Add(F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

report 77308 "Nb AmPm De Us Set"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    FormatRegion = 'de-DE';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                Log.Add(F.ThreePm());
            end;
        }
    }

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := 'en-US';
        Log.Add(F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

report 77309 "Nb AmPm Lang Set"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                Log.Add(F.ThreePm());
            end;
        }
    }

    trigger OnPreReport()
    begin
        CurrReport.Language := 1031;
        Log.Add(F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

// One report for the places before and around the triggers of a run; the log's mode says what it does.
report 77314 "Nb AmPm Places"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnPreDataItem()
            begin
                if Log.Is('places') then
                    Log.Add('preitem ' + F.ThreePm());
            end;

            trigger OnPostDataItem()
            begin
                if Log.Is('places') then
                    Log.Add('postitem ' + F.ThreePm());
            end;
        }
    }

    requestpage
    {
        trigger OnOpenPage()
        begin
            if Log.Is('page region') then
                CurrReport.FormatRegion := 'en-US';
        end;
    }

    trigger OnInitReport()
    begin
        if Log.Is('places') then
            Log.Add('init ' + F.ThreePm());
        if Log.Is('init region') then begin
            CurrReport.FormatRegion := 'en-US';
            Log.Add(F.ThreePm());
        end;
        if Log.Is('init language') then
            CurrReport.Language := 1031;
    end;

    trigger OnPreReport()
    begin
        if Log.Is('nested') then begin
            CurrReport.Language := 1031;
            Report.Run(Report::"Nb AmPm No Region", false);
        end else
            if not Log.Is('places') then
                Log.Add(F.ThreePm());
    end;

    trigger OnPostReport()
    begin
        if Log.Is('places') then
            Log.Add('post ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

// Code of a report beside its triggers: a request page that is not shown, and a [ReportHandler].
report 77315 "Nb AmPm Unshown"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rpinit ' + F.ThreePm());
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rpopen ' + F.ThreePm());
        end;

        trigger OnClosePage()
        begin
            Log.Add('rpclose ' + F.ThreePm());
        end;
    }

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

report 77316 "Nb AmPm De Init"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    FormatRegion = 'de-DE';

    trigger OnInitReport()
    begin
        Log.Add('init ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

report 77317 "Nb AmPm Unshown Data"
{
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(No; Number) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rpinit ' + F.ThreePm());
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rpopen ' + F.ThreePm());
        end;
    }

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

// The same outside a started run, with a region.
report 77318 "Nb AmPm De Page"
{
    ProcessingOnly = true;
    FormatRegion = 'de-DE';

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rpinit ' + F.ThreePm());
        end;
    }

    procedure Show()
    begin
        Log.Add('show ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

page 77306 "Nb AmPm Page"
{
    trigger OnOpenPage()
    begin
        Log.Add(F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

codeunit 77310 "Nb AmPm Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";

    [Test]
    procedure Session_ToString()
    begin
        F.Want(F.ThreePm(), '1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure CodeunitRun_ToString()
    begin
        Codeunit.Run(Codeunit::"Nb AmPm Run");
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Page_ToString()
    var
        P: TestPage "Nb AmPm Page";
    begin
        P.OpenView();
        P.Close();
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Report_NoRegion_ToString()
    begin
        Report.Run(Report::"Nb AmPm No Region", false);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Language1031_ToString()
    var
        Saved: Integer;
        R: Text;
    begin
        Saved := GlobalLanguage();
        GlobalLanguage(1031);
        R := F.ThreePm();
        GlobalLanguage(Saved);
        F.Want(R, '1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure Report_NoRegion_OtherTriggers()
    begin
        Log.Start('places');
        Report.Run(Report::"Nb AmPm Places", false);
        F.Want(Log.Take(), 'init 1/15/2023 3:04:05 PM|3:04 PM;preitem 1/15/2023 3:04:05 PM|3:04 PM;postitem 1/15/2023 3:04:05 PM|3:04 PM;post 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    // The session has its plain space again after a report whose own .NET texts are not measured.
    [Test]
    procedure AfterReportWithRegion_ToString()
    begin
        Report.Run(Report::"Nb AmPm Us Set", false);
        Log.Take();
        F.Want(F.ThreePm(), '1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure CurrentCulture_Patterns()
    var
        C: DotNet NbCi;
        D: DotNet NbDfi;
    begin
        C := C.CurrentCulture;
        D := C.DateTimeFormat;
        F.Want(F.Spell(D.LongTimePattern + '|' + D.ShortTimePattern + '|' + D.FullDateTimePattern), 'h:mm:ss tt|h:mm tt|dddd, MMMM d, yyyy h:mm:ss tt');
    end;

    [Test]
    procedure CurrentCulture_DateAndNumberFormats()
    var
        C: DotNet NbCi;
    begin
        C := C.CurrentCulture;
        F.Want(F.Spell(C.Name + '|' + C.DateTimeFormat.LongDatePattern + '|' + C.DateTimeFormat.ShortDatePattern + '|' + C.NumberFormat.NumberGroupSeparator + C.NumberFormat.NumberDecimalSeparator), 'en-US|dddd, MMMM d, yyyy|M/d/yyyy|,.');
    end;

    [Test]
    procedure CurrentInfo_Pattern()
    var
        D: DotNet NbDfi;
    begin
        F.Want(F.Spell(D.CurrentInfo.LongTimePattern), 'h:mm:ss tt');
    end;

    [Test]
    procedure CurrentCultureClone_ToString()
    var
        C: DotNet NbCi;
        Dn: DotNet NbDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        C := C.CurrentCulture.Clone();
        F.Want(F.Spell(Dn.ToString(C)), '1/15/2023 3:04:05 PM');
    end;

    [Test]
    procedure DefaultThreadCurrentCulture_ToString()
    var
        C: DotNet NbCi;
        Dn: DotNet NbDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        C := C.DefaultThreadCurrentCulture;
        F.Want(F.Spell(Dn.ToString(C)), '1/15/2023 3:04:05 PM');
    end;

    [Test]
    procedure ThreadCurrentCulture_ToString()
    var
        T: DotNet NbThread;
        C: DotNet NbCi;
        Dn: DotNet NbDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        C := T.CurrentThread.CurrentCulture;
        F.Want(F.Spell(Dn.ToString(C)), '1/15/2023 3:04:05 PM');
    end;

    [Test]
    procedure Offset_ToString()
    var
        Dn: DotNet NbDt;
        O: DotNet NbOff;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        O := O.DateTimeOffset(Dn);
        F.Want(CopyStr(F.Spell(O.ToString()), 1, 20), '1/15/2023 3:04:05 PM');
    end;

    [Test]
    procedure Parse_PlainAndNarrow()
    var
        Dn: DotNet NbDt;
        R: Text;
    begin
        Dn := Dn.Parse('1/15/2023 3:04:05 PM');
        R := Dn.ToString('HH:mm:ss');
        Dn := Dn.Parse(F.Narrow('1/15/2023 3:04:05#PM'));
        F.Want(R + '|' + Dn.ToString('HH:mm:ss'), '15:04:05|15:04:05');
    end;

    [Test]
    procedure ParseExact_CurrentCulture_Narrow()
    var
        C: DotNet NbCi;
        Dn: DotNet NbDt;
    begin
        Dn := Dn.ParseExact(F.Narrow('1/15/2023 3:04#PM'), 'g', C.CurrentCulture);
        F.Want(Dn.ToString('HH:mm:ss'), '15:04:00');
    end;

    [Test]
    procedure CultureObject_KeepsNarrow()
    var
        C: DotNet NbCi;
        Dn: DotNet NbDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        C := C.CultureInfo('en-US');
        F.Want(F.Spell(Dn.ToString(C)), '1/15/2023 3:04:05#PM');
    end;

    [Test]
    procedure GetCultureInfo_KeepsNarrow()
    var
        C: DotNet NbCi;
        Dn: DotNet NbDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        C := C.GetCultureInfo('en-US');
        F.Want(F.Spell(Dn.ToString(C)), '1/15/2023 3:04:05#PM');
    end;

    // The UI culture is not pinned: only its name is asserted, its time text is main's.
    [Test]
    procedure CurrentUICulture_Name()
    var
        C: DotNet NbCi;
    begin
        F.Want(C.CurrentUICulture.Name, 'en-US');
    end;

    // A culture object AL code makes has U+202F, also as the current culture.
    [Test]
    procedure SetNewUsCulture_KeepsNarrow()
    var
        C: DotNet NbCi;
        Start: DotNet NbCi;
        R: Text;
    begin
        Start := C.CurrentCulture;
        C := C.CultureInfo('en-US');
        C.CurrentCulture := C;
        R := F.ThreePm();
        C.CurrentCulture := Start;
        F.Want(R, '1/15/2023 3:04:05#PM|3:04#PM');
    end;

    // The set culture counts, and setting the start object back brings the plain space back.
    [Test]
    procedure SetCulture_AndBack()
    var
        C: DotNet NbCi;
        Start: DotNet NbCi;
        R: Text;
    begin
        Start := C.CurrentCulture;
        C := C.CultureInfo('de-DE');
        C.CurrentCulture := C;
        R := F.ThreePm();
        C.CurrentCulture := Start;
        F.Want(R + ';' + F.ThreePm(), '15.01.2023 15:04:05|15:04;1/15/2023 3:04:05 PM|3:04 PM');
    end;
}

// The one test main does not run, in a codeunit of its own: main marks the tests after it as run after a refusal.
codeunit 77311 "Nb AmPm Tests Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb AmPm Facts";

    [Test]
    procedure ParseExact_CurrentCulture_Plain()
    var
        C: DotNet NbCi;
        Dn: DotNet NbDt;
    begin
        Dn := Dn.ParseExact('1/15/2023 3:04 PM', 'g', C.CurrentCulture);
        F.Want(Dn.ToString('HH:mm:ss'), '15:04:00');
    end;
}

// The tests expect what a local BC 29.0 gave. With a region or a language no merged corpus test measures these places, so main's
// text with U+202F stays and they fail on main and here alike. Those without one (RequestPage_, Unshown_, ReportHandler_) and an
// OnInitReport (RegionDe_OnInitReport) pass on the assumption `dotnet-time-text-in-report-run`.
codeunit 77312 "Nb AmPm Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";

    local procedure Runs(ReportId: Integer)
    begin
        Log.Take();
        Report.Run(ReportId, false);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure RegionUs_Property_SaveAsXml()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        Log.Take();
        Tmp.Content.CreateOutStream(Os);
        Report.SaveAs(Report::"Nb AmPm Us", '', ReportFormat::Xml, Os);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure RegionUs_Setter()
    begin
        Runs(Report::"Nb AmPm Us Set");
    end;

    [Test]
    procedure RegionDe_SetterUs()
    begin
        Log.Take();
        Report.Run(Report::"Nb AmPm De Us Set", false);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;15.01.2023 15:04:05|15:04;');
    end;

    [Test]
    procedure Language1031_InReport()
    begin
        Runs(Report::"Nb AmPm Lang Set");
    end;

    [Test]
    procedure RegionUs_InOnInitReport()
    begin
        Log.Start('init region');
        Report.Run(Report::"Nb AmPm Places", false);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Language1031_NestedReport()
    begin
        Log.Start('nested');
        Report.Run(Report::"Nb AmPm Places", false);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    [HandlerFunctions('PlacesOk')]
    procedure RegionUs_OnRequestPage()
    begin
        Log.Start('page region');
        Report.Run(Report::"Nb AmPm Places", true);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [RequestPageHandler]
    procedure PlacesOk(var P: TestRequestPage "Nb AmPm Places")
    begin
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPage_ReportRun_ToString()
    begin
        Report.Run(Report::"Nb AmPm Request", true);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPage_RunRequestPage_ToString()
    begin
        if Report.RunRequestPage(Report::"Nb AmPm Request") = '' then
            Error('no parameters');
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [RequestPageHandler]
    procedure RequestOk(var P: TestRequestPage "Nb AmPm Request")
    begin
        P.OK().Invoke();
    end;

    [Test]
    procedure RegionDe_OnInitReport()
    begin
        Log.Take();
        Report.Run(Report::"Nb AmPm De Init", false);
        F.Want(Log.Take(), 'init 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Unshown_Run()
    begin
        Log.Take();
        Report.Run(Report::"Nb AmPm Unshown", false);
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Unshown_Execute()
    begin
        Log.Take();
        Report.Execute(Report::"Nb AmPm Unshown", '');
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Unshown_ExecuteParameters()
    begin
        Log.Take();
        Report.Execute(Report::"Nb AmPm Unshown", '<?xml version="1.0" standalone="yes"?><ReportParameters name="Nb AmPm Unshown" id="77315"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;rpopen 1/15/2023 3:04:05 PM|3:04 PM;rpclose 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Unshown_SaveAsXml()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        Log.Take();
        Tmp.Content.CreateOutStream(Os);
        Report.SaveAs(Report::"Nb AmPm Unshown Data", '', ReportFormat::Xml, Os);
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure Unshown_SaveAsXmlParameters()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
        Number: Record Integer;
        Ref: RecordRef;
    begin
        Log.Take();
        Tmp.Content.CreateOutStream(Os);
        Number.SetRange(Number, 1);
        Ref.GetTable(Number);
        Report.SaveAs(Report::"Nb AmPm Unshown Data", '<?xml version="1.0" standalone="yes"?><ReportParameters name="Nb AmPm Unshown Data" id="77317"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>', ReportFormat::Xml, Os, Ref);
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;rpopen 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    [HandlerFunctions('Handled')]
    procedure ReportHandler_Run()
    begin
        Log.Take();
        Report.Run(Report::"Nb AmPm Unshown", true);
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;handler 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [ReportHandler]
    procedure Handled(var R: Report "Nb AmPm Unshown")
    begin
        Log.Add('handler ' + F.ThreePm());
    end;

    // The region that the handler sets ends with it: plain code after the run has the session's culture, in the next test too.
    [Test]
    [HandlerFunctions('HandledSetsDe')]
    procedure ReportHandler_SetsRegion_CodeAfterTheRun()
    begin
        Report.Run(Report::"Nb AmPm Unshown", true);
        F.Want(F.ThreePm(), '1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure ReportHandler_SetsRegion_NextTest()
    begin
        F.Want(F.ThreePm(), '1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [ReportHandler]
    procedure HandledSetsDe(var R: Report "Nb AmPm Unshown")
    begin
        R.FormatRegion := 'de-DE';
    end;

    // Last: on main and here the language stays set after the run, and the tests after it are refused.
    [Test]
    procedure Language1031_InOnInitReport()
    begin
        Log.Start('init language');
        Report.Run(Report::"Nb AmPm Places", false);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM|3:04 PM;');
    end;
}

// Report code outside a started run, on the assumption `dotnet-time-text-outside-report-run` (corpus pull request 3143).
codeunit 77319 "Nb AmPm Places Outside"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";

    [Test]
    procedure Unshown_SaveAsXmlProcessingOnly()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        Log.Take();
        Tmp.Content.CreateOutStream(Os);
        if Report.SaveAs(Report::"Nb AmPm Unshown", '', ReportFormat::Xml, Os) then;
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure RegionDe_SaveAsXmlProcessingOnly()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        Log.Take();
        Tmp.Content.CreateOutStream(Os);
        if Report.SaveAs(Report::"Nb AmPm De Page", '', ReportFormat::Xml, Os) then;
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    [HandlerFunctions('Handled')]
    procedure ReportHandler_RunRequestPage()
    begin
        Log.Take();
        if Report.RunRequestPage(Report::"Nb AmPm Unshown") = '' then;
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;handler 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    [HandlerFunctions('HandledDe')]
    procedure RegionDe_ReportHandler_RunRequestPage()
    begin
        Log.Take();
        if Report.RunRequestPage(Report::"Nb AmPm De Page") = '' then;
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;handler 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure ReportVariable_Procedure_ToString()
    var
        R: Report "Nb AmPm Request";
    begin
        F.Want(R.Show(), '1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure RegionDe_ReportVariable_Procedure()
    var
        R: Report "Nb AmPm De Page";
    begin
        Log.Take();
        R.Show();
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM;show 1/15/2023 3:04:05 PM|3:04 PM;');
    end;

    [Test]
    procedure ReportVariable_FormatOfOffset()
    var
        R: Report "Nb AmPm Own Format";
    begin
        F.Want(R.Show(), '1/15/2023 3:04:05 PM +00:00');
    end;

    [Test]
    procedure PostReport_FormatOfOffset()
    begin
        Log.Start('');
        Report.Run(Report::"Nb AmPm Own Format", false);
        F.Want(Log.Take(), '1/15/2023 3:04:05 PM +00:00;');
    end;

    [Test]
    procedure PostReport_OwnPattern()
    begin
        Log.Start('own');
        Report.Run(Report::"Nb AmPm Own Format", false);
        F.Want(Log.Take(), '3:04 PM;');
    end;

    [ReportHandler]
    procedure Handled(var R: Report "Nb AmPm Unshown")
    begin
        Log.Add('handler ' + F.ThreePm());
    end;

    [ReportHandler]
    procedure HandledDe(var R: Report "Nb AmPm De Page")
    begin
        Log.Add('handler ' + F.ThreePm());
    end;
}
