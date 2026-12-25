// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/reportinstance-formatregion-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/reportinstance-language-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// Area: what Format writes in a report whose trigger sets a language, a format region or both. The first-use and region tests of
//   ReportVariableFirstUse.al are the next cells.
//   FirstUse: OnInitReport sets them and the first use of the report variable (a read of Language) runs it. Run, SaveAs: OnPreReport sets them,
//   in a Report.Run and in a SaveAs to Xml. Words: Option, Enum, the long date and <Month Text> in one test. Names: OnInitReport sets a
//   language and formats every month and weekday name.
// Facts: words follow the language, patterns follow the region. A Boolean, a month name and a weekday name are in the language of the report; the
//   order and the separators of a Date, a DateTime, a Time and a Decimal are those of the region. The caption of an Option and an Enum value
//   without a translation is the same in all of them.
// local object: the tests check the triggers and the values of the reports.
// Probe: written against a local BC 28.5; every literal asserted below is what that tier produced.
// BC versions: 27, 28, 29

enum 67000 "LT RRW Kind"
{
    value(0; One) { Caption = 'One cap'; }
    value(1; Two) { Caption = 'Two cap'; }
}

codeunit 67052 "LT RRW Mode"
{
    SingleInstance = true;

    var
        Lang: Integer;
        Region: Text;
        Where: Text;
        What: Text;
        Seen: Text;

    procedure Start(NewWhere: Text; NewLang: Integer; NewRegion: Text; NewWhat: Text)
    begin
        Where := NewWhere;
        Lang := NewLang;
        Region := NewRegion;
        What := NewWhat;
        Seen := '';
    end;

    procedure IsAt(TriggerName: Text): Boolean
    begin
        exit(Where = TriggerName);
    end;

    procedure GetLang(): Integer
    begin
        exit(Lang);
    end;

    procedure GetRegion(): Text
    begin
        exit(Region);
    end;

    procedure GetWhat(): Text
    begin
        exit(What);
    end;

    procedure Note(Value: Text)
    begin
        Seen += Value + ';';
    end;

    procedure GetSeen(): Text
    begin
        exit(Seen);
    end;
}

report 67002 "LT RRW Rpt"
{
    ProcessingOnly = true;
    UsageCategory = None;
    UseRequestPage = false;

    trigger OnInitReport()
    begin
        if Mode.IsAt('init') then
            SetAndFormat();
    end;

    trigger OnPreReport()
    begin
        if Mode.IsAt('pre') then
            SetAndFormat();
    end;

    var
        Mode: Codeunit "LT RRW Mode";

    local procedure SetAndFormat()
    begin
        if Mode.GetLang() <> 0 then
            CurrReport.Language := Mode.GetLang();
        if Mode.GetRegion() <> '' then
            CurrReport.FormatRegion := Mode.GetRegion();
        WriteFormats();
    end;

    local procedure WriteFormats()
    var
        Kind: Option Alpha,Beta;
        i: Integer;
    begin
        Kind := Kind::Beta;
        case Mode.GetWhat() of
            'Boolean':
                Mode.Note(Format(true));
            'Integer':
                Mode.Note(Format(1234567));
            'Decimal':
                Mode.Note(Format(1234.5));
            'Date':
                Mode.Note(Format(20260315D));
            'LongDate':
                Mode.Note(Format(20260315D, 0, 4));
            'MonthText':
                Mode.Note(Format(20260315D, 0, '<Month Text>'));
            'Time':
                Mode.Note(Format(143005T));
            'DateTime':
                Mode.Note(Format(CreateDateTime(20260315D, 143005T)));
            'Option':
                Mode.Note(Format(Kind));
            'Enum':
                Mode.Note(Format(Enum::"LT RRW Kind"::Two));
            'Words':
                begin
                    Mode.Note(Format(Kind));
                    Mode.Note(Format(Enum::"LT RRW Kind"::Two));
                    Mode.Note(Format(20260315D, 0, 4));
                    Mode.Note(Format(20260315D, 0, '<Month Text>'));
                end;
            'Names':
                begin
                    for i := 1 to 12 do
                        Mode.Note(Format(DMY2Date(1, i, 2026), 0, '<Month Text>'));
                    for i := 1 to 7 do
                        Mode.Note(Format(DWY2Date(i, 10, 2026), 0, '<Weekday Text>'));
                    for i := 1 to 12 do
                        Mode.Note(Format(DMY2Date(1, i, 2026), 0, 4));
                end;
        end;
    end;
}

report 67003 "LT RRW Data Rpt"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    trigger OnPreReport()
    begin
        if Mode.GetLang() <> 0 then
            CurrReport.Language := Mode.GetLang();
        CurrReport.FormatRegion := Mode.GetRegion();
        WriteFormats();
    end;

    var
        Mode: Codeunit "LT RRW Mode";

    local procedure WriteFormats()
    var
        Kind: Option Alpha,Beta;
        i: Integer;
    begin
        Kind := Kind::Beta;
        case Mode.GetWhat() of
            'Boolean':
                Mode.Note(Format(true));
            'Integer':
                Mode.Note(Format(1234567));
            'Decimal':
                Mode.Note(Format(1234.5));
            'Date':
                Mode.Note(Format(20260315D));
            'LongDate':
                Mode.Note(Format(20260315D, 0, 4));
            'MonthText':
                Mode.Note(Format(20260315D, 0, '<Month Text>'));
            'Time':
                Mode.Note(Format(143005T));
            'DateTime':
                Mode.Note(Format(CreateDateTime(20260315D, 143005T)));
            'Option':
                Mode.Note(Format(Kind));
            'Enum':
                Mode.Note(Format(Enum::"LT RRW Kind"::Two));
            'Words':
                begin
                    Mode.Note(Format(Kind));
                    Mode.Note(Format(Enum::"LT RRW Kind"::Two));
                    Mode.Note(Format(20260315D, 0, 4));
                    Mode.Note(Format(20260315D, 0, '<Month Text>'));
                end;
            'Names':
                begin
                    for i := 1 to 12 do
                        Mode.Note(Format(DMY2Date(1, i, 2026), 0, '<Month Text>'));
                    for i := 1 to 7 do
                        Mode.Note(Format(DWY2Date(i, 10, 2026), 0, '<Weekday Text>'));
                    for i := 1 to 12 do
                        Mode.Note(Format(DMY2Date(1, i, 2026), 0, 4));
                end;
        end;
    end;
}

codeunit 67061 "LT RRW Tests"
{
    var
        Mode: Codeunit "LT RRW Mode";

    procedure FirstUse_L0_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 0, 'de-DE', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. March 2026;March;L=-1;');
        Observer.Verify();
    end;

    procedure FirstUse_L0_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 0, 'fr-FR', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 March 2026;March;L=-1;');
        Observer.Verify();
    end;

    procedure FirstUse_L0_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 0, 'en-GB', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 March 2026;March;L=-1;');
        Observer.Verify();
    end;

    procedure FirstUse_L0_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 0, 'en-US', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;March 15, 2026;March;L=-1;');
        Observer.Verify();
    end;

    procedure FirstUse_L1031_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1031, 'de-DE', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. März 2026;März;L=1031;');
        Observer.Verify();
    end;

    procedure FirstUse_L1031_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1031, 'fr-FR', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 März 2026;März;L=1031;');
        Observer.Verify();
    end;

    procedure FirstUse_L1031_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1031, 'en-GB', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 März 2026;März;L=1031;');
        Observer.Verify();
    end;

    procedure FirstUse_L1031_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1031, 'en-US', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;März 15, 2026;März;L=1031;');
        Observer.Verify();
    end;

    procedure FirstUse_L1036_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1036, 'de-DE', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. mars 2026;mars;L=1036;');
        Observer.Verify();
    end;

    procedure FirstUse_L1036_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1036, 'fr-FR', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 mars 2026;mars;L=1036;');
        Observer.Verify();
    end;

    procedure FirstUse_L1036_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1036, 'en-GB', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 mars 2026;mars;L=1036;');
        Observer.Verify();
    end;

    procedure FirstUse_L1036_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1036, 'en-US', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;mars 15, 2026;mars;L=1036;');
        Observer.Verify();
    end;

    procedure FirstUse_L2067_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 2067, 'de-DE', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. maart 2026;maart;L=2067;');
        Observer.Verify();
    end;

    procedure FirstUse_L2067_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 2067, 'fr-FR', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 maart 2026;maart;L=2067;');
        Observer.Verify();
    end;

    procedure FirstUse_L2067_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 2067, 'en-GB', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 maart 2026;maart;L=2067;');
        Observer.Verify();
    end;

    procedure FirstUse_L2067_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 2067, 'en-US', 'Words');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;maart 15, 2026;maart;L=2067;');
        Observer.Verify();
    end;

    procedure FirstUse_L1031_Names()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1031, '', 'Names');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Januar;Februar;März;April;Mai;Juni;Juli;August;September;Oktober;November;Dezember;Montag;Dienstag;Mittwoch;Donnerstag;Freitag;Samstag;Sonntag;Januar 1, 2026;Februar 1, 2026;März 1, 2026;April 1, 2026;Mai 1, 2026;Juni 1, 2026;Juli 1, 2026;August 1, 2026;September 1, 2026;Oktober 1, 2026;November 1, 2026;Dezember 1, 2026;L=1031;');
        Observer.Verify();
    end;

    procedure Run_L1031_Names()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('init', 1031, '', 'Names');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Januar;Februar;März;April;Mai;Juni;Juli;August;September;Oktober;November;Dezember;Montag;Dienstag;Mittwoch;Donnerstag;Freitag;Samstag;Sonntag;Januar 1, 2026;Februar 1, 2026;März 1, 2026;April 1, 2026;Mai 1, 2026;Juni 1, 2026;Juli 1, 2026;August 1, 2026;September 1, 2026;Oktober 1, 2026;November 1, 2026;Dezember 1, 2026;');
        Observer.Verify();
    end;

    procedure FirstUse_L1036_Names()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 1036, '', 'Names');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'janvier;février;mars;avril;mai;juin;juillet;août;septembre;octobre;novembre;décembre;lundi;mardi;mercredi;jeudi;vendredi;samedi;dimanche;janvier 1, 2026;février 1, 2026;mars 1, 2026;avril 1, 2026;mai 1, 2026;juin 1, 2026;juillet 1, 2026;août 1, 2026;septembre 1, 2026;octobre 1, 2026;novembre 1, 2026;décembre 1, 2026;L=1036;');
        Observer.Verify();
    end;

    procedure Run_L1036_Names()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('init', 1036, '', 'Names');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'janvier;février;mars;avril;mai;juin;juillet;août;septembre;octobre;novembre;décembre;lundi;mardi;mercredi;jeudi;vendredi;samedi;dimanche;janvier 1, 2026;février 1, 2026;mars 1, 2026;avril 1, 2026;mai 1, 2026;juin 1, 2026;juillet 1, 2026;août 1, 2026;septembre 1, 2026;octobre 1, 2026;novembre 1, 2026;décembre 1, 2026;');
        Observer.Verify();
    end;

    procedure FirstUse_L2067_Names()
    var
        Observer: Codeunit "Probe Observer";
        Rpt: Report "LT RRW Rpt";
    begin
        Mode.Start('init', 2067, '', 'Names');
        Mode.Note('L=' + Format(Rpt.Language, 0, 9));
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'januari;februari;maart;april;mei;juni;juli;augustus;september;oktober;november;december;maandag;dinsdag;woensdag;donderdag;vrijdag;zaterdag;zondag;januari 1, 2026;februari 1, 2026;maart 1, 2026;april 1, 2026;mei 1, 2026;juni 1, 2026;juli 1, 2026;augustus 1, 2026;september 1, 2026;oktober 1, 2026;november 1, 2026;december 1, 2026;L=2067;');
        Observer.Verify();
    end;

    procedure Run_L2067_Names()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('init', 2067, '', 'Names');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'januari;februari;maart;april;mei;juni;juli;augustus;september;oktober;november;december;maandag;dinsdag;woensdag;donderdag;vrijdag;zaterdag;zondag;januari 1, 2026;februari 1, 2026;maart 1, 2026;april 1, 2026;mei 1, 2026;juni 1, 2026;juli 1, 2026;augustus 1, 2026;september 1, 2026;oktober 1, 2026;november 1, 2026;december 1, 2026;');
        Observer.Verify();
    end;

    procedure Run_L0_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 0, 'de-DE', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. March 2026;March;');
        Observer.Verify();
    end;

    procedure Run_L0_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 0, 'fr-FR', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 March 2026;March;');
        Observer.Verify();
    end;

    procedure Run_L0_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 0, 'en-GB', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 March 2026;March;');
        Observer.Verify();
    end;

    procedure Run_L0_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 0, 'en-US', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;March 15, 2026;March;');
        Observer.Verify();
    end;

    procedure Run_L1031_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 1031, 'de-DE', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. März 2026;März;');
        Observer.Verify();
    end;

    procedure Run_L1031_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 1031, 'fr-FR', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 März 2026;März;');
        Observer.Verify();
    end;

    procedure Run_L1031_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 1031, 'en-GB', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 März 2026;März;');
        Observer.Verify();
    end;

    procedure Run_L1031_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 1031, 'en-US', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;März 15, 2026;März;');
        Observer.Verify();
    end;

    procedure Run_L1036_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 1036, 'de-DE', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. mars 2026;mars;');
        Observer.Verify();
    end;

    procedure Run_L1036_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 1036, 'fr-FR', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 mars 2026;mars;');
        Observer.Verify();
    end;

    procedure Run_L1036_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 1036, 'en-GB', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 mars 2026;mars;');
        Observer.Verify();
    end;

    procedure Run_L1036_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 1036, 'en-US', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;mars 15, 2026;mars;');
        Observer.Verify();
    end;

    procedure Run_L2067_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 2067, 'de-DE', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. maart 2026;maart;');
        Observer.Verify();
    end;

    procedure Run_L2067_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 2067, 'fr-FR', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 maart 2026;maart;');
        Observer.Verify();
    end;

    procedure Run_L2067_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 2067, 'en-GB', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 maart 2026;maart;');
        Observer.Verify();
    end;

    procedure Run_L2067_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Mode.Start('pre', 2067, 'en-US', 'Words');
        Report.Run(Report::"LT RRW Rpt", false);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;maart 15, 2026;maart;');
        Observer.Verify();
    end;

    procedure SaveAs_L0_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 0, 'de-DE', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. March 2026;March;');
        Observer.Verify();
    end;

    procedure SaveAs_L0_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 0, 'fr-FR', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 March 2026;March;');
        Observer.Verify();
    end;

    procedure SaveAs_L0_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 0, 'en-GB', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 March 2026;March;');
        Observer.Verify();
    end;

    procedure SaveAs_L0_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 0, 'en-US', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;March 15, 2026;March;');
        Observer.Verify();
    end;

    procedure SaveAs_L1031_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 1031, 'de-DE', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. März 2026;März;');
        Observer.Verify();
    end;

    procedure SaveAs_L1031_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 1031, 'fr-FR', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 März 2026;März;');
        Observer.Verify();
    end;

    procedure SaveAs_L1031_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 1031, 'en-GB', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 März 2026;März;');
        Observer.Verify();
    end;

    procedure SaveAs_L1031_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 1031, 'en-US', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;März 15, 2026;März;');
        Observer.Verify();
    end;

    procedure SaveAs_L1036_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 1036, 'de-DE', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. mars 2026;mars;');
        Observer.Verify();
    end;

    procedure SaveAs_L1036_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 1036, 'fr-FR', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 mars 2026;mars;');
        Observer.Verify();
    end;

    procedure SaveAs_L1036_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 1036, 'en-GB', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 mars 2026;mars;');
        Observer.Verify();
    end;

    procedure SaveAs_L1036_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 1036, 'en-US', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;mars 15, 2026;mars;');
        Observer.Verify();
    end;

    procedure SaveAs_L2067_deDE_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 2067, 'de-DE', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15. maart 2026;maart;');
        Observer.Verify();
    end;

    procedure SaveAs_L2067_frFR_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 2067, 'fr-FR', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 maart 2026;maart;');
        Observer.Verify();
    end;

    procedure SaveAs_L2067_enGB_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 2067, 'en-GB', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;15 maart 2026;maart;');
        Observer.Verify();
    end;

    procedure SaveAs_L2067_enUS_Words()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Mode.Start('pre', 2067, 'en-US', 'Words');
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT RRW Data Rpt", '', ReportFormat::Xml, OutS);
        Observer.Observe('seen', Mode.GetSeen());
        Observer.Expect('seen', 'Beta;Two cap;maart 15, 2026;maart;');
        Observer.Verify();
    end;

}
