// The rules beside the cells of CultureRegion.al: which operation puts a region back, which formats follow the region, what a write to
// the formats does, and the places that keep main's answer. Each test reads one text in the places it names.
dotnet
{
    assembly("mscorlib")
    {
        type("System.DateTime"; NbRrDt) { }
        type("System.Double"; NbRrDouble) { }
        type("System.Globalization.CultureInfo"; NbRrCi) { }
        type("System.Globalization.NumberFormatInfo"; NbRrNumbers) { }
    }
}

codeunit 77332 "Nb Rc Case"
{
    SingleInstance = true;

    var
        Places: Text;
        Kind: Text;
        At: Text;
        Act: Text;
        Regions: array[2] of Text;
        LaterAt: Text;
        LaterRegion: Text;
        Kept: DotNet NbRrCi;
        Log: Text;

    // Reads `NewKind` in the places `NewPlaces`.
    procedure Start(NewKind: Text; NewPlaces: Text)
    begin
        Kind := NewKind;
        Places := NewPlaces;
        At := '';
        Act := '';
        Clear(Regions);
        LaterAt := '';
        Log := '';
    end;

    procedure Does(NewAct: Text; Place: Text)
    begin
        Act := NewAct;
        At := Place;
    end;

    procedure Sets(First: Text; Second: Text)
    begin
        Regions[1] := First;
        Regions[2] := Second;
    end;

    procedure Region(I: Integer): Text
    begin
        exit(Regions[I]);
    end;

    procedure SetsIn(Place: Text; NewRegion: Text)
    begin
        LaterAt := Place;
        LaterRegion := NewRegion;
    end;

    procedure RegionAt(Place: Text): Text
    begin
        if Place = LaterAt then
            exit(LaterRegion);
    end;

    procedure ActsAt(Place: Text): Boolean
    begin
        exit((At <> '') and (Place = At));
    end;

    procedure Action(): Text
    begin
        exit(Act);
    end;

    procedure Visit(Place: Text)
    begin
        if (',' + Places + ',').Contains(',' + Place + ',') then
            Log += Reads() + ';';
    end;

    procedure Take(): Text
    begin
        exit(Log);
    end;

    procedure Reads(): Text
    var
        Ci: DotNet NbRrCi;
        Dn: DotNet NbRrDt;
        Number: DotNet NbRrDouble;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        Number := Number.Parse('1234.5', Ci.InvariantCulture);
        case Kind of
            'name':
                exit(Ci.CurrentCulture.Name);
            'number':
                exit(Number.ToString());
            'grouped':
                exit(Number.ToString('N2'));
            'percent':
                exit(Number.ToString('P0'));
            'whole':
                exit(Number.ToString('0000'));
            'short':
                exit(Dn.ToString('d'));
            'day':
                exit(Dn.ToString('ddd'));
            'copy':
                exit(Copied());
            'kept':
                begin
                    Kept := Ci.CurrentCulture;
                    exit(Dn.ToString('d', Kept));
                end;
            'negative':
                begin
                    Number := Number.Parse('-7', Ci.InvariantCulture);
                    exit(Number.ToString());
                end;
            'long':
                exit(Dn.ToString('D'));
            'month':
                exit(Dn.ToString('MMMM'));
            'iso':
                exit(Dn.ToString('yyyy-MM-dd'));
            'slash':
                exit(Dn.ToString('dd/MM/yyyy'));
            'time':
                exit(Spelled(Dn.ToString('t')));
            'parse':
                begin
                    Dn := Dn.Parse('03/04/2023');
                    exit(Dn.ToString('%M'));
                end;
            'parse iso':
                begin
                    Dn := Dn.Parse('2023-04-03');
                    exit(Dn.ToString('%M'));
                end;
        end;
    end;

    // A changed copy of the current culture.
    local procedure Copied(): Text
    var
        Ci: DotNet NbRrCi;
        Copy: DotNet NbRrCi;
        Numbers: DotNet NbRrNumbers;
        Number: DotNet NbRrDouble;
    begin
        Number := Number.Parse('1234.5', Ci.InvariantCulture);
        Copy := Ci.CurrentCulture.Clone();
        Numbers := Copy.NumberFormat;
        Numbers.NumberDecimalSeparator := '#';
        exit(Copy.Name + ' ' + Number.ToString('N1', Copy) + ' ' + Number.ToString());
    end;

    // The short date in the culture object that the last read kept.
    procedure InKept(): Text
    var
        Dn: DotNet NbRrDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        exit(Dn.ToString('d', Kept));
    end;

    procedure WriteNumber(Separator: Text)
    var
        Ci: DotNet NbRrCi;
        Numbers: DotNet NbRrNumbers;
    begin
        Numbers := Ci.CurrentCulture.NumberFormat;
        Numbers.NumberDecimalSeparator := Separator;
    end;

    local procedure Spelled(S: Text): Text
    var
        Narrow: Text[1];
    begin
        Narrow[1] := 8239;
        exit(S.Replace(Narrow, '#'));
    end;

    procedure Want(Is: Text; Expected: Text)
    begin
        if Is <> Expected then
            Error('is [%1], expected [%2]', Is, Expected);
    end;
}

report 77333 "Nb Rc Rule De"
{
    ProcessingOnly = true;
    FormatRegion = 'de-DE';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            trigger OnPreDataItem()
            begin
                if C.RegionAt('preitem') <> '' then
                    CurrReport.FormatRegion := C.RegionAt('preitem');
            end;

            trigger OnAfterGetRecord()
            begin
                if (Number = 1) and (C.RegionAt('row') <> '') then
                    CurrReport.FormatRegion := C.RegionAt('row');
                Visit('row');
                Visit('row again');
            end;

            trigger OnPostDataItem()
            begin
                Visit('postitem');
            end;
        }
    }

    requestpage
    {
        trigger OnOpenPage()
        begin
            Visit('page');
        end;
    }

    trigger OnInitReport()
    begin
        Visit('init');
    end;

    trigger OnPreReport()
    begin
        if C.Region(1) <> '' then
            CurrReport.FormatRegion := C.Region(1);
        if C.Region(2) <> '' then
            CurrReport.FormatRegion := C.Region(2);
        Visit('pre');
    end;

    trigger OnPostReport()
    begin
        Visit('post');
    end;

    // The operations run in the procedure that reads the culture after them.
    local procedure Visit(Place: Text)
    var
        S: Text;
        Rec: Record Integer;
    begin
        if C.ActsAt(Place) then
            case C.Action() of
                'Format':
                    S := Format(1);
                'StrLen':
                    if StrLen('a') = 1 then;
                'GetView':
                    S := Rec.GetView();
                'Evaluate':
                    if Evaluate(Rec.Number, '5', 9) then;
                'callee':
                    FormatInProcedure();
                'write':
                    C.WriteNumber('#');
            end;
        C.Visit(Place);
    end;

    local procedure FormatInProcedure()
    begin
        if Format(1) = '' then;
    end;

    var
        C: Codeunit "Nb Rc Case";
}

report 77334 "Nb Rc Rule None"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            trigger OnPreDataItem()
            begin
                if C.RegionAt('preitem') <> '' then
                    CurrReport.FormatRegion := C.RegionAt('preitem');
            end;

            trigger OnAfterGetRecord()
            begin
                if (Number = 1) and (C.RegionAt('row') <> '') then
                    CurrReport.FormatRegion := C.RegionAt('row');
                Visit('row');
                Visit('row again');
            end;

            trigger OnPostDataItem()
            begin
                Visit('postitem');
            end;
        }
    }

    requestpage
    {
        trigger OnOpenPage()
        begin
            Visit('page');
        end;
    }

    trigger OnInitReport()
    begin
        Visit('init');
    end;

    trigger OnPreReport()
    begin
        if C.Region(1) <> '' then
            CurrReport.FormatRegion := C.Region(1);
        if C.Region(2) <> '' then
            CurrReport.FormatRegion := C.Region(2);
        Visit('pre');
    end;

    trigger OnPostReport()
    begin
        Visit('post');
    end;

    // The operations run in the procedure that reads the culture after them.
    local procedure Visit(Place: Text)
    var
        S: Text;
        Rec: Record Integer;
    begin
        if C.ActsAt(Place) then
            case C.Action() of
                'Format':
                    S := Format(1);
                'StrLen':
                    if StrLen('a') = 1 then;
                'GetView':
                    S := Rec.GetView();
                'Evaluate':
                    if Evaluate(Rec.Number, '5', 9) then;
                'callee':
                    FormatInProcedure();
                'write':
                    C.WriteNumber('#');
            end;
        C.Visit(Place);
    end;

    local procedure FormatInProcedure()
    begin
        if Format(1) = '' then;
    end;

    var
        C: Codeunit "Nb Rc Case";
}

codeunit 77335 "Nb Rc Rules"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        C: Codeunit "Nb Rc Case";

    // The region is back after Format, until the procedure ends.
    [Test]
    procedure SetterDe_Row_Format()
    begin
        C.Start('name', 'row,row again');
        C.Sets('de-DE', '');
        C.Does('Format', 'row');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), 'de-DE;en-US;de-DE;en-US;');
    end;

    [Test]
    procedure SetterDe_Row_FormatInCalledProcedure()
    begin
        C.Start('name', 'row,row again');
        C.Sets('de-DE', '');
        C.Does('callee', 'row');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), 'en-US;en-US;en-US;en-US;');
    end;

    [Test]
    procedure SetterDe_Row_StrLen()
    begin
        C.Start('name', 'row');
        C.Sets('de-DE', '');
        C.Does('StrLen', 'row');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), 'en-US;en-US;');
    end;

    [Test]
    procedure SetterDe_Row_EvaluateFormat9()
    begin
        C.Start('name', 'row');
        C.Sets('de-DE', '');
        C.Does('Evaluate', 'row');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), 'en-US;en-US;');
    end;

    // An operation the runtime does not know to keep the culture: main's text with U+202F stays.
    [Test]
    procedure SetterDe_Row_GetView()
    begin
        C.Start('time', 'row');
        C.Sets('de-DE', '');
        C.Does('GetView', 'row');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '3:04 PM;3:04 PM;');
    end;

    [Test]
    procedure SetterEnGb_Property_Row_Format()
    begin
        C.Start('name', 'row,row again');
        C.Sets('en-GB', '');
        C.Does('Format', 'row');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), 'en-GB;de-DE;en-GB;de-DE;');
    end;

    [Test]
    procedure Property_Row_Format()
    begin
        C.Start('name', 'row,row again');
        C.Does('Format', 'row');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), 'de-DE;de-DE;de-DE;de-DE;');
    end;

    [Test]
    procedure SetterEnGb_ThenDe()
    begin
        C.Start('name', 'pre,row');
        C.Sets('en-GB', 'de-DE');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), 'de-DE;en-US;en-US;');
    end;

    [Test]
    procedure SetterDe_Row_Time()
    begin
        C.Start('time', 'row');
        C.Sets('de-DE', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '3:04 PM;3:04 PM;');
    end;

    [Test]
    procedure SetterDe_PostItem_Time()
    begin
        C.Start('time', 'postitem,post');
        C.Sets('de-DE', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '3:04 PM;3:04 PM;');
    end;

    // OnInitReport has the session's culture on BC; main's U+202F stays.
    [Test]
    procedure Property_Init_Time()
    begin
        C.Start('time', 'init');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '3:04 PM;');
    end;

    [Test]
    procedure Property_Pre_Number()
    begin
        C.Start('number', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '1234,5;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Number()
    begin
        C.Start('number', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '1234.5;');
    end;

    [Test]
    procedure Property_Pre_Grouped()
    begin
        C.Start('grouped', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '1.234,50;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Grouped()
    begin
        C.Start('grouped', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '1,234.50;');
    end;

    [Test]
    procedure Property_Pre_Percent()
    begin
        C.Start('percent', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '123.450 %;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Percent()
    begin
        C.Start('percent', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '123,450%;');
    end;

    [Test]
    procedure Property_Pre_Whole()
    begin
        C.Start('whole', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '1235;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Whole()
    begin
        C.Start('whole', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '1235;');
    end;

    [Test]
    procedure Property_Pre_Negative()
    begin
        C.Start('negative', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '-7;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Negative()
    begin
        C.Start('negative', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '-7;');
    end;

    [Test]
    procedure Property_Pre_Long()
    begin
        C.Start('long', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), 'Sonntag, 15. Januar 2023;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Long()
    begin
        C.Start('long', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '15 January 2023;');
    end;

    [Test]
    procedure Property_Pre_Month()
    begin
        C.Start('month', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), 'Januar;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Month()
    begin
        C.Start('month', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), 'January;');
    end;

    [Test]
    procedure Property_Pre_Iso()
    begin
        C.Start('iso', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '2023-01-15;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Iso()
    begin
        C.Start('iso', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '2023-01-15;');
    end;

    [Test]
    procedure Property_Pre_Slash()
    begin
        C.Start('slash', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '15.01.2023;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Slash()
    begin
        C.Start('slash', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '15/01/2023;');
    end;

    [Test]
    procedure Property_Pre_Parse()
    begin
        C.Start('parse', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '4;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Parse()
    begin
        C.Start('parse', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '4;');
    end;

    [Test]
    procedure Property_Pre_ParseIso()
    begin
        C.Start('parse iso', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '4;');
    end;

    [Test]
    procedure SetterEnGb_Pre_ParseIso()
    begin
        C.Start('parse iso', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '4;');
    end;

    // A write to the formats on a request page stays for the run and after it: a report without a region has the session's object.
    [Test]
    [HandlerFunctions('OkNone')]
    procedure NoProperty_PageNumber_Kept()
    begin
        C.Start('number', 'row');
        C.Does('write', 'page');
        Report.Run(Report::"Nb Rc Rule None", true);
        C.Want(C.Take(), '1234#5;1234#5;');
        C.Want(C.Reads(), '1234#5');
        C.WriteNumber('.');
    end;

    [Test]
    procedure SessionNumber_RegionRun()
    begin
        C.Start('number', 'pre');
        C.WriteNumber('#');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '1234,5;');
        C.Want(C.Reads(), '1234#5');
        C.WriteNumber('.');
    end;

    [Test]
    procedure NoProperty_RowNumber_Kept()
    begin
        C.Start('number', 'row,post');
        C.Does('write', 'row');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), '1234#5;1234#5;1234#5;');
        C.WriteNumber('.');
    end;

    [Test]
    procedure Property_WriteNumber()
    begin
        C.Start('number', 'pre');
        C.Does('write', 'pre');
        asserterror Report.Run(Report::"Nb Rc Rule De", false);
        C.WriteNumber('.');
        C.Want(GetLastErrorText(), 'A call to System.Globalization.NumberFormatInfo.NumberDecimalSeparator failed with this message: Instance is read-only.');
        C.Want(GetLastErrorCode(), 'DotNetInvoke:InvalidOperation');
    end;

    // Another session language: main's answer stays.
    [Test]
    procedure Property_GlobalLanguage1031()
    var
        Before: Integer;
    begin
        Before := GlobalLanguage();
        C.Start('name', 'pre');
        GlobalLanguage(1031);
        Report.Run(Report::"Nb Rc Rule De", false);
        GlobalLanguage(Before);
        C.Want(C.Take(), 'de-DE;');
    end;

    // Only the short date: pinned with no setter or one in OnPreReport.
    [Test]
    procedure Property_Row_Short()
    begin
        C.Start('short', 'pre,row');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '15.01.2023;15.01.2023;15.01.2023;');
    end;

    [Test]
    procedure SetterEnGb_Property_Row_Short()
    begin
        C.Start('short', 'pre,row');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '15/01/2023;15.01.2023;15.01.2023;');
    end;

    [Test]
    procedure SetterInPreItem_Property_Row_Short()
    begin
        C.Start('short', 'row');
        C.SetsIn('preitem', 'en-GB');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '15.01.2023;15.01.2023;');
    end;

    [Test]
    procedure SetterInRow_Property_Row_Short()
    begin
        C.Start('short', 'row');
        C.SetsIn('row', 'en-GB');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '15/01/2023;15.01.2023;');
    end;

    [Test]
    procedure Property_Pre_Day()
    begin
        C.Start('day', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), 'So;');
    end;

    [Test]
    procedure Property_Pre_Copy()
    begin
        C.Start('copy', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), 'de-DE 1.234#5 1234,5;');
    end;

    [Test]
    procedure SetterEnGb_Pre_Copy()
    begin
        C.Start('copy', 'pre');
        C.Sets('en-GB', '');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), 'en-GB 1,234#5 1234.5;');
    end;

    [Test]
    procedure NoProperty_Pre_Copy()
    begin
        C.Start('copy', 'pre');
        C.WriteNumber('.');
        Report.Run(Report::"Nb Rc Rule None", false);
        C.Want(C.Take(), 'en-US 1,234#5 1234.5;');
    end;

    [Test]
    procedure Property_Kept()
    begin
        C.Start('kept', 'pre');
        Report.Run(Report::"Nb Rc Rule De", false);
        C.Want(C.Take(), '15.01.2023;');
        C.Want(C.InKept(), '15.01.2023');
    end;

    [RequestPageHandler]
    procedure OkNone(var ReqPage: TestRequestPage "Nb Rc Rule None")
    begin
        ReqPage.OK().Invoke();
    end;
}
