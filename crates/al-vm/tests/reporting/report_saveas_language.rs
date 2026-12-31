//! `CurrReport.Language` and `CurrReport.FormatRegion` in a report run by `SaveAs` (corpus:"W3 ObjId Probe":
//! 513-583): each run starts with no language set; the formats of another language or region are not built there and refused.

use al_builtins::native::Signal;
use al_testkit::text;

const FIXTURE: &str = r#"
table 50990 "SL Row"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}

codeunit 50991 "SL Log"
{
    SingleInstance = true;
    var Entries: Text; Mode: Text; Lang: Integer;
    procedure Add(E: Text) begin Entries += E + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
    procedure SetMode(M: Text; L: Integer) begin Mode := M; Lang := L; end;
    procedure GetMode(): Text begin exit(Mode); end;
    procedure GetLang(): Integer begin exit(Lang); end;
    var Stored: Report "SL Fmt";
    procedure StoreGerman() begin Stored.Language := 1031; end;
    procedure RunStored() begin Stored.UseRequestPage(false); Stored.Run(); end;
}

report 50992 "SL Report"
{
    dataset { dataitem(T; "SL Row") { column(TId; Id) { } } }
    var L: Codeunit "SL Log";
    trigger OnPreReport()
    begin
        L.Add('before=' + Format(CurrReport.Language));
        case L.GetMode() of
            'lang': CurrReport.Language := L.GetLang();
            'lang format':
                begin
                    CurrReport.Language := L.GetLang();
                    L.Add(Format(1234.5));
                end;
            'region': CurrReport.FormatRegion := 'de-DE';
            'session region': CurrReport.FormatRegion := 'en-US';
        end;
    end;
}

report 50994 "SL Fmt"
{
    DefaultLayout = RDLC;
    RDLCLayout = './sl.rdl';
    dataset
    {
        dataitem(T; "SL Row")
        {
            column(DecC; DecVar) { }
            column(DateC; DateVar) { }
            column(NegC; NegVar) { }
            column(TimeC; TimeVar) { }
            column(BoolC; BoolVar) { }
            column(FmtC; FmtVar) { }
            trigger OnAfterGetRecord()
            begin
                DecVar := 1234.5;
                DateVar := DMY2Date(5, 3, 2024);
                NegVar := -1234567.891;
                TimeVar := 093005T;
                BoolVar := true;
                FmtVar := Format(DecVar) + '|' + Format(DateVar) + '|' + Format(NegVar) + '|' + Format(TimeVar) + '|' + Format(BoolVar);
            end;
        }
    }
    var
        L: Codeunit "SL Log";
        DecVar: Decimal;
        DateVar: Date;
        NegVar: Decimal;
        TimeVar: Time;
        BoolVar: Boolean;
        FmtVar: Text;
    trigger OnPreReport()
    begin
        L.Add('pre language=' + Format(CurrReport.Language) + ' region=[' + CurrReport.FormatRegion + '] global=' + Format(GlobalLanguage()));
    end;
}

report 50996 "SL Rows"
{
    dataset
    {
        dataitem(N; "SL Row")
        {
            column(Num; Id) { }
            trigger OnAfterGetRecord()
            var
                L: Codeunit "SL Log";
            begin
                if Id = 1 then
                    CurrReport.Language := 1031
                else
                    CurrReport.Language := L.GetLang();
            end;
        }
    }
}

report 50995 "SL Fmt Labels"
{
    dataset { dataitem(T; "SL Row") { column(TId; Id) { } } }
    labels { Lbl = 'Label'; }
}

codeunit 50993 "SL Tests"
{
    local procedure Lines(var B: Record "SL Row"): Text
    var
        InS: InStream;
        Line: Text;
        R: Text;
    begin
        B.CalcFields(Data);
        B.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Line := Line.Trim();
            if Line.Contains(' tableId=') then
                Line := Line.Substring(1, Line.IndexOf(' tableId=') - 1) + '>';
            if Line.StartsWith('<ReportDataSet') or Line.StartsWith('<DataItem ') or Line.StartsWith('<Column ') or Line.StartsWith('<Language>') or Line.StartsWith('<FormatRegion>') then
                R += Line + '|';
        end;
        exit(R);
    end;

    local procedure SaveFmt(var Rpt: Report "SL Fmt"): Text
    var
        B: Record "SL Row";
        L: Codeunit "SL Log";
        OutS: OutStream;
    begin
        if not B.Get(1) then begin
            B.Id := 1;
            B.Insert();
        end;
        B.Data.CreateOutStream(OutS);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
        B.Modify();
        exit(L.Take() + Lines(B));
    end;

    procedure VariableLanguage(): Text
    var
        Rpt: Report "SL Fmt";
        Read: Text;
    begin
        Rpt.Language := 1031;
        Read := 'read=' + Format(Rpt.Language) + ';';
        exit(Read + SaveFmt(Rpt));
    end;

    procedure VariableRegion(): Text
    var
        Rpt: Report "SL Fmt";
        Read: Text;
    begin
        Rpt.FormatRegion := 'de-DE';
        Read := 'read=' + Rpt.FormatRegion + ';';
        exit(Read + SaveFmt(Rpt));
    end;

    procedure AfterGlobalLanguage(): Text
    var
        Rpt: Report "SL Fmt";
        R: Text;
    begin
        GlobalLanguage(1031);
        R := SaveFmt(Rpt);
        GlobalLanguage(1033);
        exit(R);
    end;

    procedure VariableLanguageOther(): Text
    var
        Rpt: Report "SL Fmt";
    begin
        Rpt.Language := 1036;
        exit(SaveFmt(Rpt));
    end;

    procedure VariableRegionOther(): Text
    var
        Rpt: Report "SL Fmt";
    begin
        Rpt.FormatRegion := 'fr-FR';
        exit(Rpt.FormatRegion);
    end;

    procedure VariableLanguageAndRegion(): Text
    var
        Rpt: Report "SL Fmt";
    begin
        Rpt.Language := 1031;
        Rpt.FormatRegion := 'de-DE';
        exit(SaveFmt(Rpt));
    end;

    procedure GlobalLanguageLabels(): Text
    var
        B: Record "SL Row";
        Rpt: Report "SL Fmt Labels";
        OutS: OutStream;
    begin
        if not B.Get(1) then begin
            B.Id := 1;
            B.Insert();
        end;
        B.Data.CreateOutStream(OutS);
        GlobalLanguage(1031);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
        exit('saved');
    end;

    local procedure Save()
    var
        B: Record "SL Row";
        Rpt: Report "SL Report";
        OutS: OutStream;
    begin
        if not B.Get(1) then begin
            B.Id := 1;
            B.Insert();
        end;
        B.Data.CreateOutStream(OutS);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
        B.Modify();
    end;

    procedure OtherLanguage(): Text
    var
        L: Codeunit "SL Log";
    begin
        L.SetMode('lang', 1031);
        Save();
        exit(L.Take());
    end;

    procedure OtherLanguageFormat(): Text
    var
        L: Codeunit "SL Log";
    begin
        L.SetMode('lang format', 1031);
        Save();
        exit(L.Take());
    end;

    // A language one run sets is not what the next run starts with.
    procedure NextRunStartsUnset(): Text
    var
        L: Codeunit "SL Log";
    begin
        L.SetMode('lang', 1031);
        Save();
        L.SetMode('', 0);
        Save();
        exit(L.Take());
    end;

    // CurrReport.Language := n in OnPreReport: the dataset's language.
    procedure TriggerLanguageXml(Lang: Integer): Text
    var
        B: Record "SL Row";
        L: Codeunit "SL Log";
    begin
        L.SetMode('lang', Lang);
        Save();
        L.Take();
        B.Get(1);
        exit(Lines(B));
    end;

    // CurrReport.Language := 1031 in the first row, then 1031 or another language in the second.
    procedure RowsLanguage(Lang: Integer): Text
    var
        B: Record "SL Row";
        L: Codeunit "SL Log";
        Rpt: Report "SL Rows";
        OutS: OutStream;
    begin
        L.SetMode('', Lang);
        if not B.Get(2) then begin
            B.Id := 2;
            B.Insert();
        end;
        if not B.Get(1) then begin
            B.Id := 1;
            B.Insert();
        end;
        B.Data.CreateOutStream(OutS);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
        B.Modify();
        exit(Lines(B));
    end;

    procedure OtherRegion(): Text
    var
        L: Codeunit "SL Log";
    begin
        L.SetMode('region', 0);
        Save();
        exit(L.Take());
    end;

    procedure SessionRegion(): Text
    var
        L: Codeunit "SL Log";
    begin
        L.SetMode('session region', 0);
        Save();
        exit(L.Take());
    end;

    local procedure RunGerman(var Rpt: Report "SL Fmt")
    begin
        Rpt.Language := 1031;
        Rpt.UseRequestPage(false);
        Rpt.Run();
    end;

    procedure FirstRun(): Text
    var
        Rpt: Report "SL Fmt";
    begin
        RunGerman(Rpt);
        exit('ran');
    end;

    procedure SecondRun(): Text
    var
        Rpt: Report "SL Fmt";
    begin
        RunGerman(Rpt);
        Rpt.Run();
    end;

    procedure ExecuteAfterRun(): Text
    var
        Rpt: Report "SL Fmt";
    begin
        RunGerman(Rpt);
        Rpt.Execute('');
        exit(Format(Rpt.Language));
    end;

    procedure SaveAfterRun(): Text
    var
        Rpt: Report "SL Fmt";
    begin
        RunGerman(Rpt);
        exit(SaveFmt(Rpt));
    end;

    procedure PrintGerman(): Text
    var
        Rpt: Report "SL Fmt";
    begin
        Rpt.Language := 1031;
        Rpt.Print('');
    end;

    procedure RunInsideReport(): Text
    var
        Outer: Report "SL Outer";
        L: Codeunit "SL Log";
    begin
        L.StoreGerman();
        Outer.UseRequestPage(false);
        Outer.Run();
    end;

    procedure CallerAfterInitLanguage(): Text
    var
        Rpt: Report "SL Init";
    begin
        Rpt.UseRequestPage(false);
        Rpt.Run();
        exit(Format(true));
    end;

    procedure PdfInit1031()
    var
        B: Record "SL Row";
        O: OutStream;
    begin
        B.Data.CreateOutStream(O);
        GlobalLanguage(1031);
        Report.SaveAs(Report::"SL Init Pdf", '', ReportFormat::Pdf, O);
    end;
}

report 50997 "SL Outer"
{
    ProcessingOnly = true;
    trigger OnPreReport()
    var
        L: Codeunit "SL Log";
    begin
        L.RunStored();
    end;
}

report 50998 "SL Init"
{
    ProcessingOnly = true;
    trigger OnInitReport()
    begin
        CurrReport.Language := 1031;
    end;
}

report 50999 "SL Init Pdf"
{
    DefaultLayout = RDLC;
    RDLCLayout = './sl.rdl';
    dataset { dataitem(T; "SL Row") { column(TId; Id) { } } }
    trigger OnInitReport()
    begin
        CurrReport.Language := 1033;
    end;
}

report 51000 "SL Trigger Pdf"
{
    DefaultLayout = RDLC;
    RDLCLayout = './sl.rdl';
    dataset { dataitem(T; "SL Row") { column(TId; Id) { } } }
    var L: Codeunit "SL Log";
    trigger OnPreReport()
    begin
        case L.GetMode() of
            'global': GlobalLanguage(L.GetLang());
            'lang': CurrReport.Language := L.GetLang();
            'region': CurrReport.FormatRegion := 'de-DE';
            'session region': CurrReport.FormatRegion := 'en-US';
        end;
    end;
}

codeunit 51001 "SL Trigger Save"
{
    procedure Save(Id: Integer; Session: Integer; Mode: Text; Lang: Integer)
    var
        B: Record "SL Row";
        L: Codeunit "SL Log";
        O: OutStream;
    begin
        B.Data.CreateOutStream(O);
        GlobalLanguage(Session);
        L.SetMode(Mode, Lang);
        if Id = 51000 then
            Report.SaveAs(Id, '', ReportFormat::Pdf, O)
        else
            Report.SaveAs(Id, '', ReportFormat::Xml, O);
    end;
}
"#;

/// A start served over a refusal (Pdf in session 1031, Xml in session 3079) keeps that refusal when a trigger changes a
/// language or the region: its measured cells change neither (assumption `report-language-every-start`; corpus PR 3091
/// "Test Report Language Scope").
#[test]
fn a_trigger_that_changes_the_language_or_region_keeps_the_refusal_of_a_served_start() {
    use al_builtins::value::Value;
    let save = |id: i32, session: i32, mode: &str, lang: i32| {
        al_testkit::run_with(
            FIXTURE,
            "SL Trigger Save",
            "Save",
            vec![
                Value::Integer(id),
                Value::Integer(session),
                Value::Text(mode.into()),
                Value::Integer(lang),
            ],
        )
        .map(|_| ())
    };
    let mut wrong = Vec::new();
    // "SL Report" (50992) has no `global` mode.
    for (id, session) in [(51000, 1031), (50992, 3079)] {
        for mode in ["", "session region"] {
            if let Err(e) = save(id, session, mode, 0) {
                wrong.push(format!("{id} in {session}, mode {mode:?}: {e:?}"));
            }
        }
    }
    for (id, session, mode, lang) in [
        (51000, 1031, "region", 0),
        (51000, 1031, "lang", 1033),
        (51000, 1031, "global", 1033),
        (50992, 3079, "region", 0),
        (50992, 3079, "lang", 1033),
    ] {
        match save(id, session, mode, lang) {
            Err(Signal::Unsupported(m)) if m.contains("SaveAs that started in language") => {}
            other => wrong.push(format!(
                "{id} in {session}, {mode} {lang}: expected the refusal, got {other:?}"
            )),
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

fn assert_refused(routine: &str, needle: &str) {
    match al_testkit::run_in(FIXTURE, "SL Tests", routine) {
        Err(Signal::Unsupported(m)) if m.contains(needle) => {}
        other => panic!("{routine}: expected a refusal containing {needle:?}, got {other:?}"),
    }
}

/// W3ReportObjectIdPreviewLanguage.al:546-570: a SaveAs in another language changes the words of its formats and its dataset.
/// The region setter in a SaveAs is built (corpus:"BD Region Tests"/BdSetter_EnGB, corpus:"BD Region Tests"/BdSetter_JaJP, corpus:"BD Region Tests"/BdSetter_NlNL, corpus:"BD Region Tests"/BdSetter_DeCH, corpus:"BD Region Tests"/BdSetter_ItIT, corpus:"BD Region Tests"/BdSetter_SvSE, corpus:"BD Region Tests"/BdSetter_EnUS, corpus:"BD Region Tests"/BdSetter_EnUS_Run, corpus:"BD Region Tests"/BdSetter_ZzZZ, corpus:"BD Region Tests"/BdSetter_Blank, corpus:"BD Region Tests"/BdSetter_DeDE, corpus:"BD Region Tests"/BdSetter_FrFR, corpus:"BD Region Tests"/BdSetter_DaDK, corpus:"BD Region Tests"/BdSetter_Lower, corpus:"BD Region Tests"/BdSetter_Neutral, corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS BdSetter_*): the
/// run goes on and the log reads `before=1033`. The language itself is kept (corpus:"Test Report CurrReport Lang"/TestReport_SettingCurrReportLanguage_RunsAndIsReadableBack reads
/// 1031 back).
#[test]
fn another_language_in_a_saveas_and_a_region_are_accepted() {
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "OtherLanguage")),
        "before=1033;"
    );
    // The language changes the words, not the decimal format (corpus PR 3091 "Test Report Language Scope",
    // SaveAsXml_1033To1031_SetInOnAfterGetRecord `n=1,234,567.89`).
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "OtherLanguageFormat")),
        "before=1033;1,234.5;"
    );
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "OtherRegion")),
        "before=1033;"
    );
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "SessionRegion")),
        "before=1033;"
    );
}

/// W3ReportObjectIdPreviewLanguage.al:572-583: each SaveAs starts with no language set.
#[test]
fn each_saveas_starts_with_no_language_set() {
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "NextRunStartsUnset")),
        "before=1033;before=1033;"
    );
}

/// corpus:"W3 ObjId Probe"/RB_SaveAs_ReportVariableLanguage1031 RB_SaveAs_ReportVariableLanguage1031: `Language := 1031` on the variable reads back,
/// the run reads it as CurrReport.Language while GlobalLanguage stays 1033, Format writes German (`Ja`), the column values stay
/// en-US, and the dataset says `language="de-DE" formatRegion="en-US"` (corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS for the header).
#[test]
fn a_language_set_on_the_variable_carries_into_the_saveas() {
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "VariableLanguage")),
        "read=1031;pre language=1031 region=[] global=1033;\
<ReportDataSet name=\"SL Fmt\" id=\"50994\" language=\"de-DE\" formatRegion=\"en-US\">|<Language>de-DE</Language>|<FormatRegion>en-US</FormatRegion>|\
<DataItem language=\"de-DE\" formatRegion=\"en-US\" name=\"T\">|<Column name=\"DecC\" decimalformatter=\"#,##0.00\">1234.5</Column>|\
<Column name=\"DateC\">3/5/2024</Column>|<Column name=\"NegC\" decimalformatter=\"#,##0.00\">-1234567.891</Column>|<Column name=\"TimeC\">9:30:05 AM</Column>|<Column name=\"BoolC\">True</Column>|<Column name=\"FmtC\">1,234.5|03/05/24|-1,234,567.891| 9:30:05 AM|Ja</Column>|"
    );
}

/// corpus:"W3 ObjId Probe"/RB_SaveAs_AfterGlobalLanguage1031 RB_SaveAs_AfterGlobalLanguage1031: the same after GlobalLanguage(1031), which the run
/// reads as its language too.
#[test]
fn a_saveas_after_global_language_1031() {
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "AfterGlobalLanguage")),
        "pre language=1031 region=[] global=1031;\
<ReportDataSet name=\"SL Fmt\" id=\"50994\" language=\"de-DE\" formatRegion=\"en-US\">|<Language>de-DE</Language>|<FormatRegion>en-US</FormatRegion>|\
<DataItem language=\"de-DE\" formatRegion=\"en-US\" name=\"T\">|<Column name=\"DecC\" decimalformatter=\"#,##0.00\">1234.5</Column>|\
<Column name=\"DateC\">3/5/2024</Column>|<Column name=\"NegC\" decimalformatter=\"#,##0.00\">-1234567.891</Column>|<Column name=\"TimeC\">9:30:05 AM</Column>|<Column name=\"BoolC\">True</Column>|<Column name=\"FmtC\">1,234.5|03/05/24|-1,234,567.891| 9:30:05 AM|Ja</Column>|"
    );
}

/// corpus:"W3 ObjId Probe"/RB_SaveAs_ReportVariableFormatRegionDeDE RB_SaveAs_ReportVariableFormatRegionDeDE: `FormatRegion := 'de-DE'` on the variable
/// reads back and is the region of the run: German columns and Format (a negative decimal, a Time and a one-digit day and hour as
/// corpus:"W3 ObjId Probe"/RB_SaveAs_ReportVariableFormatRegionDeDE pins them), `formatRegion="de-DE"` (corpus:"BD Region Tests"/BdSetter_DeDE for the header).
#[test]
fn a_region_set_on_the_variable_carries_into_the_saveas() {
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "VariableRegion")),
        "read=de-DE;pre language=1033 region=[de-DE] global=1033;\
<ReportDataSet name=\"SL Fmt\" id=\"50994\" language=\"en-US\" formatRegion=\"de-DE\">|<Language>en-US</Language>|<FormatRegion>de-DE</FormatRegion>|\
<DataItem language=\"en-US\" formatRegion=\"de-DE\" name=\"T\">|<Column name=\"DecC\" decimalformatter=\"#,##0.00\">1234,5</Column>|\
<Column name=\"DateC\">05.03.2024</Column>|<Column name=\"NegC\" decimalformatter=\"#,##0.00\">-1234567,891</Column>|<Column name=\"TimeC\">09:30:05</Column>|<Column name=\"BoolC\">True</Column>|<Column name=\"FmtC\">1.234,5|05.03.24|-1.234.567,891|09:30:05|Yes</Column>|"
    );
}

/// Not pinned, refused: another language or region on the variable, both together, and a Run of a variable with a language.
#[test]
fn unpinned_variable_cultures_are_refused() {
    assert_refused("VariableLanguageOther", "1036");
    assert_refused("VariableRegionOther", "fr-FR");
    assert_refused("VariableLanguageAndRegion", "de-DE");
}

/// A SaveAs Xml of a report variable in session 1031 writes a Labels block too (local BC 28 cell M_0_0_0_1, assumption
/// `report-language-every-start`; corpus PR 3103 "Test Report Language Texts").
#[test]
fn a_saveas_in_session_1031_with_a_labels_block_is_served() {
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "GlobalLanguageLabels")),
        "saved"
    );
}

/// The variable's own Language is served in its first Run (corpus PR 3103 "Test Report Language Start"
/// RunVariable1031_InitNone_NoRegion), also inside another report (corpus PR 3103 "Test Report Language Shapes"). A Run
/// leaves a new instance, so a second Run shows the request page again (local BC 28 cell R0s; corpus PR 3103 "Test Report
/// RunModal Raised" Run_ErrorInPreReport_NewInstance measures the same after a Run that raised).
#[test]
fn a_run_of_a_variable_with_a_language_leaves_a_new_instance() {
    assert_eq!(text(al_testkit::run_in(FIXTURE, "SL Tests", "FirstRun")), "ran");
    match al_testkit::run_in(FIXTURE, "SL Tests", "SecondRun") {
        Err(Signal::Error(e)) if e.message == "Unhandled UI: RequestPage 50994" => {}
        other => panic!("SecondRun: {other:?}"),
    }
    // The new instance has no language: Execute opens no page and reads -1 (local BC 28 cells A_SR0n, then A_NE0n), and a
    // SaveAs runs in the caller's language (A_SR0n, then B_SXSXn).
    assert_eq!(text(al_testkit::run_in(FIXTURE, "SL Tests", "ExecuteAfterRun")), "-1");
    let saved = text(al_testkit::run_in(FIXTURE, "SL Tests", "SaveAfterRun"));
    assert!(
        saved.contains("<ReportDataSet name=\"SL Fmt\" id=\"50994\" language=\"en-US\""),
        "{saved}"
    );
    // A Print of this report is refused before its language is looked at.
    assert_refused("PrintGerman", "Report.Print");
    assert_eq!(text(al_testkit::run_in(FIXTURE, "SL Tests", "RunInsideReport")), "");
}

/// A language OnInitReport set in a Run leaves with the run: the caller's Format is in its own language (local BC 28 cell
/// A_NR0i; corpus PR 2444 "LT RLN Tests" RLN_AloneRun_OnInitReport_*).
#[test]
fn a_language_set_in_oninitreport_leaves_with_the_run() {
    assert_eq!(
        text(al_testkit::run_in(FIXTURE, "SL Tests", "CallerAfterInitLanguage")),
        "Yes"
    );
}

/// A Pdf in session 1031 is served only for a run in the session language throughout. OnInitReport can set another one, which
/// is not measured there.
#[test]
fn a_session_1031_pdf_of_a_report_with_oninitreport_is_refused() {
    assert_refused("PdfInit1031", "Report.SaveAs as Pdf in language 1031");
}

/// corpus:"W3 ObjId Probe"/Language_Set1031_FormatAndColumns Language_Set1031_FormatAndColumns and corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS: `CurrReport.Language := 1031`
/// in a trigger of a SaveAs makes the dataset's language de-DE, on the data items and in the header. Another language there is
/// refused when the dataset is written.
#[test]
fn a_language_a_trigger_sets_is_the_language_of_the_dataset() {
    let r = al_testkit::run_with(
        FIXTURE,
        "SL Tests",
        "TriggerLanguageXml",
        vec![al_builtins::value::Value::Integer(1031)],
    )
    .map(|(v, _)| v);
    let lines = text(r);
    assert!(
        lines.starts_with("<ReportDataSet name=\"SL Report\" id=\"50992\" language=\"de-DE\" formatRegion=\"en-US\">|<Language>de-DE</Language>|<FormatRegion>en-US</FormatRegion>|<DataItem language=\"de-DE\" formatRegion=\"en-US\" name=\"T\">|"),
        "{lines}"
    );
    match al_testkit::run_with(
        FIXTURE,
        "SL Tests",
        "TriggerLanguageXml",
        vec![al_builtins::value::Value::Integer(1036)],
    ) {
        Err(Signal::Unsupported(m)) if m.contains("1036") => {}
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// corpus:"Test Report CurrReport Lang"/TestReport_SettingCurrReportLanguage_RunsAndIsReadableBack: the same language set again in every row changes nothing; another language after
/// the first data item was written is refused when the dataset is written.
#[test]
fn the_same_language_set_in_every_row_keeps_the_dataset() {
    use al_builtins::value::Value;
    let rows =
        |l: i32| al_testkit::run_with(FIXTURE, "SL Tests", "RowsLanguage", vec![Value::Integer(l)]).map(|(v, _)| v);
    let lines = text(rows(1031));
    assert!(
        lines.contains("<DataItem language=\"de-DE\" formatRegion=\"en-US\" name=\"N\">"),
        "{lines}"
    );
    match rows(1033) {
        Err(Signal::Unsupported(m)) if m.contains("after the dataset's first data item") => {}
        other => panic!("expected a refusal, got {other:?}"),
    }
}
