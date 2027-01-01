// The .NET current culture around a report's format region: the cells of corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion
// with other .NET readers, and the triggers, regions, starts and nestings beside them.
dotnet
{
    assembly("mscorlib")
    {
        type("System.DateTime"; NbRcDt) { }
        type("System.Double"; NbRcDouble) { }
        type("System.String"; NbRcStr) { }
        type("System.Text.StringBuilder"; NbRcSb) { }
        type("System.Globalization.CultureInfo"; NbRcCi) { }
    }
}

codeunit 77320 "Nb Rc Facts"
{
    // The name of the current culture, a number and a date in it.
    procedure Here(): Text
    var
        Dn: DotNet NbRcDt;
        Ci: DotNet NbRcCi;
        D: DotNet NbRcDouble;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        D := D.Parse('1234.5', Ci.InvariantCulture);
        exit(Ci.CurrentCulture.Name + ' ' + D.ToString() + ' ' + Dn.ToString('d'));
    end;

    procedure Formatted(): Text
    var
        S: DotNet NbRcStr;
        Dn: DotNet NbRcDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        exit(S.Format('{0:D}', Dn));
    end;

    // A number written in one trigger and read in another.
    procedure Written(): Text
    var
        Ci: DotNet NbRcCi;
        D: DotNet NbRcDouble;
    begin
        D := D.Parse('1234.5', Ci.InvariantCulture);
        exit(D.ToString());
    end;

    procedure Read(S: Text): Text
    var
        Ci: DotNet NbRcCi;
        D: DotNet NbRcDouble;
    begin
        D := D.Parse(S);
        exit(D.ToString(Ci.InvariantCulture));
    end;

    procedure UiName(): Text
    var
        Ci: DotNet NbRcCi;
    begin
        exit(Ci.CurrentUICulture.Name);
    end;

    procedure Built(): Text
    var
        Sb: DotNet NbRcSb;
    begin
        Sb := Sb.StringBuilder();
        Sb.Append('plain');
        exit(Sb.ToString());
    end;

    procedure ChangeDatePattern()
    var
        Ci: DotNet NbRcCi;
    begin
        Ci := Ci.CurrentCulture;
        Ci.DateTimeFormat.ShortDatePattern := 'yyyy';
    end;

    procedure SetCulture(Name: Text)
    var
        Ci: DotNet NbRcCi;
        New: DotNet NbRcCi;
    begin
        New := Ci.GetCultureInfo(Name);
        Ci.CurrentCulture := New;
    end;

    procedure Want(Is: Text; Expected: Text)
    begin
        if Is <> Expected then
            Error('is [%1], expected [%2]', Is, Expected);
    end;
}

codeunit 77321 "Nb Rc Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Mode: Text;

    procedure Start(NewMode: Text)
    begin
        Lines := '';
        Mode := NewMode;
    end;

    procedure Is(What: Text): Boolean
    begin
        exit(Mode = What);
    end;

    procedure Add(S: Text)
    begin
        Lines += S + '|';
    end;

    procedure Take(): Text
    begin
        exit(Lines);
    end;
}

codeunit 77323 "Nb Rc Here"
{
    trigger OnRun()
    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
    begin
        L.Add(F.Here());
    end;
}

report 77320 "Nb Rc De"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    FormatRegion = 'de-DE';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            trigger OnPreDataItem()
            begin
                if L.Is('others') then
                    L.Add('preitem ' + F.Here());
            end;

            trigger OnAfterGetRecord()
            begin
                if L.Is('setrow') and (Number = 1) then
                    CurrReport.FormatRegion := 'en-GB';
                if L.Is('roundtrip') and (Number = 1) then
                    Written := F.Written();
                if not (L.Is('others') or L.Is('roundtrip')) then
                    L.Add(F.Here());
                if L.Is('quit') then
                    CurrReport.Quit();
            end;

            trigger OnPostDataItem()
            begin
                if L.Is('others') then
                    L.Add('postitem ' + F.Here());
            end;
        }
    }

    trigger OnInitReport()
    begin
        if L.Is('others') then
            L.Add('init ' + F.Here());
    end;

    trigger OnPreReport()
    begin
        case true of
            L.Is('formatted'):
                L.Add(F.Formatted());
            L.Is('ui'):
                L.Add(F.UiName());
            L.Is('built'):
                L.Add(F.Built());
            L.Is('en-GB'), L.Is('fr-FR'), L.Is('en-US'):
                begin
                    if L.Is('en-GB') then
                        CurrReport.FormatRegion := 'en-GB';
                    if L.Is('fr-FR') then
                        CurrReport.FormatRegion := 'fr-FR';
                    if L.Is('en-US') then begin
                        CurrReport.FormatRegion := 'de-DE';
                        L.Add(F.Here());
                        CurrReport.FormatRegion := 'en-US';
                    end;
                    L.Add(F.Here());
                end;
            L.Is('pl-PL'):
                begin
                    CurrReport.FormatRegion := 'pl-PL';
                    L.Add(F.Here());
                end;
            L.Is('mixed'):
                begin
                    WriteInAnotherRegion();
                    L.Add(F.Read(Written));
                end;
            L.Is('procedure'):
                begin
                    SetInProcedure();
                    L.Add(F.Here());
                end;
            L.Is('nested'), L.Is('nestedlog'):
                begin
                    Report.Run(Report::"Nb Rc Inner", false);
                    L.Add(F.Here());
                end;
            L.Is('codeunit'):
                Codeunit.Run(Codeunit::"Nb Rc Here");
            L.Is('alculture'):
                begin
                    F.SetCulture('ja-JP');
                    L.Add(F.Here());
                end;
            L.Is('error'):
                begin
                    L.Add(F.Here());
                    Error('stop');
                end;
        end;
    end;

    trigger OnPostReport()
    begin
        if L.Is('others') then
            L.Add('post ' + F.Here());
        if L.Is('roundtrip') then
            L.Add(F.Read(Written));
    end;

    local procedure SetInProcedure()
    begin
        CurrReport.FormatRegion := 'en-GB';
        L.Add(F.Here());
    end;

    local procedure WriteInAnotherRegion()
    begin
        CurrReport.FormatRegion := 'pl-PL';
        Written := F.Written();
    end;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
        Written: Text;
}

report 77321 "Nb Rc None"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            trigger OnPreDataItem()
            begin
                if L.Is('others') then
                    L.Add('preitem ' + F.Here());
            end;

            trigger OnAfterGetRecord()
            begin
                if L.Is('setrow') and (Number = 1) then
                    CurrReport.FormatRegion := 'en-GB';
                if L.Is('roundtrip') and (Number = 1) then
                    Written := F.Written();
                if not (L.Is('others') or L.Is('roundtrip')) then
                    L.Add(F.Here());
                if L.Is('quit') then
                    CurrReport.Quit();
            end;

            trigger OnPostDataItem()
            begin
                if L.Is('others') then
                    L.Add('postitem ' + F.Here());
            end;
        }
    }

    trigger OnInitReport()
    begin
        if L.Is('others') then
            L.Add('init ' + F.Here());
    end;

    trigger OnPreReport()
    begin
        case true of
            L.Is('formatted'):
                L.Add(F.Formatted());
            L.Is('ui'):
                L.Add(F.UiName());
            L.Is('built'):
                L.Add(F.Built());
            L.Is('en-GB'), L.Is('fr-FR'), L.Is('en-US'):
                begin
                    if L.Is('en-GB') then
                        CurrReport.FormatRegion := 'en-GB';
                    if L.Is('fr-FR') then
                        CurrReport.FormatRegion := 'fr-FR';
                    if L.Is('en-US') then begin
                        CurrReport.FormatRegion := 'de-DE';
                        L.Add(F.Here());
                        CurrReport.FormatRegion := 'en-US';
                    end;
                    L.Add(F.Here());
                end;
            L.Is('pl-PL'):
                begin
                    CurrReport.FormatRegion := 'pl-PL';
                    L.Add(F.Here());
                end;
            L.Is('procedure'):
                begin
                    SetInProcedure();
                    L.Add(F.Here());
                end;
            L.Is('nested'), L.Is('nestedlog'):
                begin
                    Report.Run(Report::"Nb Rc Inner", false);
                    L.Add(F.Here());
                end;
            L.Is('codeunit'):
                Codeunit.Run(Codeunit::"Nb Rc Here");
            L.Is('alculture'):
                begin
                    F.SetCulture('ja-JP');
                    L.Add(F.Here());
                end;
            L.Is('error'):
                begin
                    L.Add(F.Here());
                    Error('stop');
                end;
        end;
    end;

    trigger OnPostReport()
    begin
        if L.Is('others') then
            L.Add('post ' + F.Here());
        if L.Is('roundtrip') then
            L.Add(F.Read(Written));
    end;

    local procedure SetInProcedure()
    begin
        CurrReport.FormatRegion := 'en-GB';
        L.Add(F.Here());
    end;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
        Written: Text;
}

report 77322 "Nb Rc Inner"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        if L.Is('nestedlog') then
            L.Add('inner ' + F.Here());
    end;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
}

// The reports of corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion, with other .NET readers.
report 77327 "Nb Rc Pin De"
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
                if L.Is('roundtrip') then
                    L.Add(F.Read(Written))
                else
                    L.Add(F.Here());
            end;
        }
    }

    trigger OnPreReport()
    begin
        case true of
            L.Is('roundtrip'):
                Written := F.Written();
            L.Is('formatted'):
                L.Add(F.Formatted());
            L.Is('built'):
                L.Add(F.Built());
            L.Is('ui'):
                L.Add(F.UiName());
            L.Is('codeunit'):
                Codeunit.Run(Codeunit::"Nb Rc Here");
            L.Is('nested'):
                begin
                    Codeunit.Run(Codeunit::"Nb Rc Nested");
                    L.Add(F.Here());
                end;
            L.Is('change'):
                begin
                    F.ChangeDatePattern();
                    L.Add(F.Here());
                end;
            L.Is('alculture'):
                F.SetCulture('ja-JP');
            L.Is('error'):
                begin
                    L.Add(F.Here());
                    Error('stop');
                end;
            L.Is('en-GB'):
                begin
                    L.Add(F.Here());
                    CurrReport.FormatRegion := 'en-GB';
                    L.Add(F.Here());
                end;
        end;
    end;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
        Written: Text;
}

report 77328 "Nb Rc Pin None"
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
                L.Add(F.Here());
            end;
        }
    }

    trigger OnPreReport()
    begin
        L.Add(F.Here());
        CurrReport.FormatRegion := 'de-DE';
        L.Add(F.Here());
    end;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
}

codeunit 77329 "Nb Rc Nested"
{
    trigger OnRun()
    begin
        Report.Run(Report::"Nb Rc Inner", false);
    end;
}

codeunit 77330 "Nb Rc Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
        EnUsTok: Label 'en-US 1234.5 1/15/2023', Locked = true;
        DeTok: Label 'de-DE 1234,5 15.01.2023', Locked = true;
        GbTok: Label 'en-GB 1234.5 15/01/2023', Locked = true;

    local procedure Runs(ReportId: Integer; Mode: Text; Expected: Text)
    begin
        L.Start(Mode);
        Report.Run(ReportId, false);
        F.Want(L.Take(), Expected);
        F.Want(F.Here(), EnUsTok);
    end;

    [Test]
    procedure Property_Row()
    begin
        Runs(Report::"Nb Rc Pin De", 'row', DeTok + '|');
    end;

    [Test]
    procedure Property_SetterEnGb()
    begin
        Runs(Report::"Nb Rc Pin De", 'en-GB', DeTok + '|' + GbTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure NoProperty_SetterDeDe()
    begin
        Runs(Report::"Nb Rc Pin None", 'de-DE', EnUsTok + '|' + DeTok + '|' + EnUsTok + '|');
    end;

    [Test]
    procedure Property_StringFormat()
    begin
        Runs(Report::"Nb Rc Pin De", 'formatted', 'Sonntag, 15. Januar 2023|' + DeTok + '|');
    end;

    [Test]
    procedure Property_CodeunitRun()
    begin
        Runs(Report::"Nb Rc Pin De", 'codeunit', DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure Property_RoundTrip()
    begin
        Runs(Report::"Nb Rc Pin De", 'roundtrip', '1234.5|');
    end;

    [Test]
    procedure Property_NestedReport()
    begin
        Runs(Report::"Nb Rc Pin De", 'nested', DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure Property_ChangedDatePattern()
    begin
        L.Start('change');
        asserterror Report.Run(Report::"Nb Rc Pin De", false);
        F.Want(GetLastErrorText(), 'A call to System.Globalization.DateTimeFormatInfo.ShortDatePattern failed with this message: Instance is read-only.');
        F.Want(F.Here(), EnUsTok);
    end;

    [Test]
    procedure Property_Error()
    begin
        L.Start('error');
        asserterror Report.Run(Report::"Nb Rc Pin De", false);
        F.Want(L.Take(), DeTok + '|');
        F.Want(F.Here(), EnUsTok);
    end;
}

// The same report with another start, or with a culture that AL code set (there main's answer stays; the expected value is BC's).
codeunit 77331 "Nb Rc Other Starts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
        DeTok: Label 'de-DE 1234,5 15.01.2023', Locked = true;

    [Test]
    procedure RunModal()
    begin
        L.Start('row');
        Report.RunModal(Report::"Nb Rc Pin De", false);
        F.Want(L.Take(), DeTok + '|');
    end;

    [Test]
    procedure VariableRun()
    var
        R: Report "Nb Rc Pin De";
    begin
        L.Start('row');
        R.Run();
        F.Want(L.Take(), DeTok + '|');
    end;

    // On BC the culture ends with the procedure that set it.
    [Test]
    procedure AlCultureInTheReport()
    begin
        L.Start('alculture');
        Report.Run(Report::"Nb Rc Pin De", false);
        F.SetCulture('en-US');
        F.Want(L.Take(), DeTok + '|');
    end;
}

// Reports with code in other triggers, procedures and starts. The tests of the next three codeunits expect what a local BC 29.0 gave.
codeunit 77324 "Nb Rc Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
        EnUsTok: Label 'en-US 1234.5 1/15/2023', Locked = true;
        DeTok: Label 'de-DE 1234,5 15.01.2023', Locked = true;
        GbTok: Label 'en-GB 1234.5 15/01/2023', Locked = true;

    local procedure Runs(ReportId: Integer; Mode: Text; Expected: Text)
    begin
        L.Start(Mode);
        Report.Run(ReportId, false);
        F.Want(L.Take(), Expected);
        F.Want(F.Here(), EnUsTok);
    end;

    [Test]
    procedure Property_Rows()
    begin
        Runs(Report::"Nb Rc De", 'rows', DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure NoProperty_Rows()
    begin
        Runs(Report::"Nb Rc None", 'rows', EnUsTok + '|' + EnUsTok + '|');
    end;

    [Test]
    procedure Property_StringFormat()
    begin
        Runs(Report::"Nb Rc De", 'formatted', 'Sonntag, 15. Januar 2023|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure Property_CodeunitRun()
    begin
        Runs(Report::"Nb Rc De", 'codeunit', DeTok + '|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure Property_UiCulture()
    begin
        Runs(Report::"Nb Rc De", 'ui', 'en-US|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure Property_StringBuilder()
    begin
        Runs(Report::"Nb Rc De", 'built', 'plain|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure Property_SetterEnGb()
    begin
        Runs(Report::"Nb Rc De", 'en-GB', GbTok + '|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure NoProperty_SetterEnGb()
    begin
        Runs(Report::"Nb Rc None", 'en-GB', GbTok + '|' + EnUsTok + '|' + EnUsTok + '|');
    end;

    [Test]
    procedure NoProperty_SetterEnUsAfterDeDe()
    begin
        Runs(Report::"Nb Rc None", 'en-US', DeTok + '|' + EnUsTok + '|' + EnUsTok + '|' + EnUsTok + '|');
    end;

    [Test]
    procedure Property_Quit()
    begin
        Runs(Report::"Nb Rc De", 'quit', DeTok + '|');
    end;

    [Test]
    procedure Property_Nested()
    begin
        Runs(Report::"Nb Rc De", 'nested', DeTok + '|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure Property_Error()
    begin
        L.Start('error');
        asserterror Report.Run(Report::"Nb Rc De", false);
        F.Want(L.Take(), DeTok + '|');
        F.Want(F.Here(), EnUsTok);
    end;

    [Test]
    procedure Property_RunModal()
    begin
        L.Start('rows');
        Report.RunModal(Report::"Nb Rc De", false);
        F.Want(L.Take(), DeTok + '|' + DeTok + '|');
        F.Want(F.Here(), EnUsTok);
    end;

    [Test]
    procedure Property_VariableRun()
    var
        Rep: Report "Nb Rc De";
    begin
        L.Start('rows');
        Rep.UseRequestPage(false);
        Rep.Run();
        F.Want(L.Take(), DeTok + '|' + DeTok + '|');
        F.Want(F.Here(), EnUsTok);
    end;
}

// Measured on BC by the open probe of the assumption dotnet-report-region-culture.
codeunit 77325 "Nb Rc Other Places"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
        EnUsTok: Label 'en-US 1234.5 1/15/2023', Locked = true;
        DeTok: Label 'de-DE 1234,5 15.01.2023', Locked = true;
        GbTok: Label 'en-GB 1234.5 15/01/2023', Locked = true;
        FrTok: Label 'fr-FR 1234,5 15/01/2023', Locked = true;

    local procedure Runs(ReportId: Integer; Mode: Text; Expected: Text)
    begin
        L.Start(Mode);
        Report.Run(ReportId, false);
        F.Want(L.Take(), Expected);
        F.Want(F.Here(), EnUsTok);
    end;

    [Test]
    procedure Property_OtherTriggers()
    begin
        Runs(Report::"Nb Rc De", 'others', 'init ' + EnUsTok + '|preitem ' + DeTok + '|postitem ' + DeTok + '|post ' + DeTok + '|');
    end;

    [Test]
    procedure Property_RoundTrip()
    begin
        Runs(Report::"Nb Rc De", 'roundtrip', '1234.5|');
    end;

    [Test]
    procedure Property_SetterFrFr()
    begin
        Runs(Report::"Nb Rc De", 'fr-FR', FrTok + '|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure NoProperty_SetterFrFr()
    begin
        Runs(Report::"Nb Rc None", 'fr-FR', FrTok + '|' + EnUsTok + '|' + EnUsTok + '|');
    end;

    [Test]
    procedure Property_SetterInRow()
    begin
        Runs(Report::"Nb Rc De", 'setrow', GbTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure NoProperty_SetterInRow()
    begin
        Runs(Report::"Nb Rc None", 'setrow', GbTok + '|' + EnUsTok + '|');
    end;

    [Test]
    procedure Property_SetterInProcedure()
    begin
        Runs(Report::"Nb Rc De", 'procedure', GbTok + '|' + DeTok + '|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure NoProperty_SetterInProcedure()
    begin
        Runs(Report::"Nb Rc None", 'procedure', GbTok + '|' + EnUsTok + '|' + EnUsTok + '|' + EnUsTok + '|');
    end;

    [Test]
    procedure Property_NestedReport()
    begin
        Runs(Report::"Nb Rc De", 'nestedlog', 'inner ' + DeTok + '|' + DeTok + '|' + DeTok + '|' + DeTok + '|');
    end;

    [Test]
    procedure Execute()
    begin
        L.Start('rows');
        Report.Execute(Report::"Nb Rc De", '');
        F.Want(L.Take(), DeTok + '|' + DeTok + '|');
        F.Want(F.Here(), EnUsTok);
    end;

    // The culture is set in the test itself: on BC one that a called procedure sets ends with that procedure.
    [Test]
    procedure AlCultureBeforeTheReport_ComesBack()
    var
        Ci: DotNet NbRcCi;
        New: DotNet NbRcCi;
        Old: DotNet NbRcCi;
    begin
        Old := Ci.CurrentCulture;
        New := Ci.GetCultureInfo('en-GB');
        Ci.CurrentCulture := New;
        L.Start('rows');
        Report.Run(Report::"Nb Rc De", false);
        F.Want(L.Take(), DeTok + '|' + DeTok + '|');
        F.Want(F.Here(), GbTok);
        Ci.CurrentCulture := Old;
    end;
}

// Shapes that keep main's answer: another region than the measured ones, and a culture that AL code set. The expected values are BC's.
codeunit 77326 "Nb Rc Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb Rc Facts";
        L: Codeunit "Nb Rc Log";
        EnUsTok: Label 'en-US 1234.5 1/15/2023', Locked = true;
        DeTok: Label 'de-DE 1234,5 15.01.2023', Locked = true;

    [Test]
    procedure SetterToAnUnmeasuredRegion()
    begin
        L.Start('pl-PL');
        Report.Run(Report::"Nb Rc None", false);
        F.Want(L.Take(), 'pl-PL 1234,5 15.01.2023|' + EnUsTok + '|' + EnUsTok + '|');
    end;

    [Test]
    procedure AlCultureInTheReport_Stays()
    begin
        L.Start('alculture');
        Report.Run(Report::"Nb Rc De", false);
        F.SetCulture('en-US');
        F.Want(L.Take(), DeTok + '|' + DeTok + '|' + DeTok + '|');
    end;

    // Written and read in the same culture, on BC as in the runner.
    [Test]
    procedure UnmeasuredRegionInAMeasuredReport()
    begin
        L.Start('mixed');
        Report.Run(Report::"Nb Rc De", false);
        F.Want(CopyStr(L.Take(), 1, 7), '1234.5|');
    end;
}
