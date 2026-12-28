//! A reportextension that changes the run (a modified data item trigger) and adds a field to the request page (al-runner issue
//! 6302): the value a request page handler sets reaches the extension's trigger. Mirrors corpus reports/
//! corpus:"LT WD Report Ext Request Page". A trigger on the extension's request page runs as ordinary code (al-runner issue 10580). SaveValues: what each close stores.

use al_test_cli::report::Outcome;

fn objects(save_values: bool, ext_trigger: bool) -> String {
    let save = if save_values { "SaveValues = true;" } else { "" };
    let trigger = if ext_trigger {
        "trigger OnOpenPage() begin NoteText := 'x'; end;"
    } else {
        ""
    };
    format!(
        r#"
table 62700 "RX Account"
{{
    fields {{ field(1; "No."; Code[20]) {{ }} field(2; Note; Text[50]) {{ }} field(3; Seen; Integer) {{ }} }}
    keys {{ key(PK; "No.") {{ Clustered = true; }} }}
}}
report 62701 "RX Statement"
{{
    ProcessingOnly = true; UseRequestPage = true;
    dataset
    {{
        dataitem(Account; "RX Account")
        {{
            trigger OnAfterGetRecord() begin Account.Seen += 1; Account.Modify(); end;
        }}
    }}
    requestpage {{ {save} layout {{ area(Content) {{ group(Options) {{ field(ShowAll; ShowAll) {{ }} }} }} }} }}
    var ShowAll: Boolean;
}}
reportextension 62702 "RX Statement Ext" extends "RX Statement"
{{
    dataset
    {{
        modify(Account)
        {{
            trigger OnAfterAfterGetRecord() begin Account.Note := NoteText; Account.Modify(); end;
        }}
    }}
    requestpage {{ layout {{ addlast(Options) {{ field(NoteText; NoteText) {{ }} }} }} {trigger} }}
    var NoteText: Text[50];
}}
"#
    )
}

fn outcome(save_values: bool, ext_trigger: bool) -> Outcome {
    let src = format!(
        r#"{}
codeunit 62790 T
{{
    Subtype = Test;
    [Test] [HandlerFunctions('H')] procedure Run()
    var A: Record "RX Account"; R: Report "RX Statement";
    begin
        A.DeleteAll(); A."No." := 'A'; A.Insert(); A."No." := 'B'; A.Insert(); Commit();
        R.UseRequestPage(true); R.Run();
        A.Get('A'); if (A.Note <> 'hello') or (A.Seen <> 1) then Error('A: %1 %2', A.Note, A.Seen);
        A.Get('B'); if (A.Note <> 'hello') or (A.Seen <> 1) then Error('B: %1 %2', A.Note, A.Seen);
    end;
    [RequestPageHandler] procedure H(var P: TestRequestPage "RX Statement")
    begin
        if P.NoteText.Value <> '{}' then Error('after open: %1', P.NoteText.Value);
        P.NoteText.SetValue('hello'); P.OK().Invoke();
    end;
}}"#,
        objects(save_values, ext_trigger),
        if ext_trigger { "x" } else { "" }
    );
    let o = al_testkit::outcomes_in(&src, "T");
    o[0].1.clone()
}

#[test]
fn a_request_page_field_of_an_extension_that_changes_the_run_reaches_its_trigger() {
    assert_eq!(outcome(false, false), Outcome::Pass);
}

/// The extension's OnOpenPage writes the variable before the handler reads it (BC 28.5 cell 46).
#[test]
fn a_trigger_on_the_extension_request_page_runs_next_to_the_changed_run() {
    assert_eq!(outcome(false, true), Outcome::Pass);
}

// corpus:"LT CH Report Leads"/SaveValues_ExtensionFields_SecondRun and corpus-pr2736:"RPT SVX Close Tests"/Caller_RunModal_AfterOk:
// an extension's Text field is stored by OK.
#[test]
fn with_save_values_an_ok_close_serves_an_extension_text_field() {
    assert_eq!(outcome(true, false), Outcome::Pass);
}

/// A SaveValues report whose extension changes the run and has one request page field of type `ty`, run twice: the first run
/// sets `value` and closes by `close`, the second must show `shown`.
fn stored_by(ty: &str, value: &str, shown: &str, close: &str) -> Outcome {
    let src = format!(
        r#"
table 62730 "RT Row" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
enum 62735 "RT Color" {{ value(0; Red) {{ }} value(1; Blue) {{ }} }}
report 62731 "RT Saved"
{{
    ProcessingOnly = true;
    dataset {{ dataitem(Header; "RT Row") {{ }} }}
    requestpage {{ SaveValues = true; layout {{ area(Content) {{ group(Options) {{ }} }} }} }}
}}
reportextension 62732 "RT Saved X" extends "RT Saved"
{{
    requestpage {{ layout {{ addlast(Options) {{ field(V; V) {{ }} }} }} }}
    trigger OnPreReport() begin end;
    var V: {ty};
}}
codeunit 62790 T
{{
    Subtype = Test;
    var Step: Integer; Seen: Text;
    [Test] [HandlerFunctions('H')] procedure Run()
    begin
        Step := 1; Report.RunModal(Report::"RT Saved");
        Step := 2; Report.RunModal(Report::"RT Saved");
        if Seen <> '{shown}' then Error('seen %1', Seen);
    end;
    [RequestPageHandler] procedure H(var P: TestRequestPage "RT Saved")
    begin
        if Step = 1 then begin P.V.SetValue({value}); P.{close}().Invoke(); exit; end;
        Seen := P.V.Value();
        P.Cancel().Invoke();
    end;
}}"#
    );
    al_testkit::outcomes_in(&src, "T")[0].1.clone()
}

// corpus-pr2736:"RPT SVX Types Tests"/SaveValues_ExtensionTypes_SecondRun: OK stores an extension's field of each measured type.
#[test]
fn with_save_values_an_ok_close_stores_the_measured_extension_types() {
    for (ty, value, shown) in [
        ("Integer", "7", "7"),
        ("Decimal", "12.5", "12.50"),
        ("Date", "DMY2Date(17, 3, 2031)", "3/17/2031"),
        ("Option First,Second,Third", "'Third'", "Third"),
        ("Enum \"RT Color\"", "'Blue'", "Blue"),
        ("Code[10]", "'abc'", "ABC"),
        (
            "Guid",
            "'{11223344-5566-7788-99AA-BBCCDDEEFF00}'",
            "{11223344-5566-7788-99aa-bbccddeeff00}",
        ),
        (
            "DateTime",
            "CreateDateTime(DMY2Date(17, 3, 2031), 134500T)",
            "3/17/2031 1:45 PM",
        ),
    ] {
        assert_eq!(stored_by(ty, value, shown, "OK"), Outcome::Pass, "{ty}");
    }
}

// Not measured (corpus pull request 2736 lists no such type): the close by OK stays refused.
#[test]
fn with_save_values_an_ok_close_of_an_unmeasured_extension_type_stays_refused() {
    let o = stored_by("Time", "120000T", "", "OK");
    assert!(
        matches!(&o, Outcome::NotRun(why) if why.contains("SaveValues") && why.contains("OK")),
        "{o:?}"
    );
}

// corpus-pr2736:"RPT SVX Close Tests"/Close_Cancel: Cancel stores nothing.
#[test]
fn with_save_values_a_cancel_close_keeps_the_extension_default() {
    assert_eq!(stored_by("Integer", "7", "0", "Cancel"), Outcome::Pass);
}

// corpus-pr2736:"RPT SVX Close Tests"/Close_SaveAsXml, /Caller_RunModal_AfterSaveAsXml and its _FlagTrueOverFalse cell: SaveAsXml
// stores base and extension fields; a value a procedure sets on the report variable before the run wins over the stored one, also
// an empty one, and the SaveAsXml close of that run stores it.
#[test]
fn with_save_values_the_callers_value_wins_over_the_stored_one() {
    let src = r#"
table 62740 "RC Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
report 62741 "RC Saved"
{
    dataset { dataitem(Row; "RC Row") { column(B; BaseText) { } } }
    requestpage { SaveValues = true; layout { area(Content) { group(Options) { field(BaseText; BaseText) { } } } } }
    procedure SetBase(V: Text[30]) begin BaseText := V; end;
    var BaseText: Text[30];
}
reportextension 62742 "RC Saved X" extends "RC Saved"
{
    dataset { add(Row) { column(E; ExtText) { } } }
    requestpage { layout { addlast(Options) { field(ExtText; ExtText) { } } } }
    procedure SetExt(V: Text[30]) begin ExtText := V; end;
    var ExtText: Text[30];
}
codeunit 62790 T
{
    Subtype = Test;
    var Step: Integer; Seen: Text;
    [Test] [HandlerFunctions('H')] procedure Run()
    var R: Report "RC Saved"; Rec: Record "RC Row";
    begin
        Rec.Id := 1; Rec.Insert(); Commit();
        Step := 1; Report.RunModal(Report::"RC Saved");
        if Seen <> 'stored/ext' then Error('stored %1', Seen);
        R.SetBase(''); R.SetExt('caller');
        Step := 2; R.RunModal();
        if Seen <> '/caller' then Error('caller %1', Seen);
        Step := 3; Report.RunModal(Report::"RC Saved");
        if Seen <> '/caller' then Error('next %1', Seen);
    end;
    [RequestPageHandler] procedure H(var P: TestRequestPage "RC Saved")
    begin
        if Step = 1 then begin P.BaseText.SetValue('stored'); P.ExtText.SetValue('ext'); end;
        Seen := P.BaseText.Value() + '/' + P.ExtText.Value();
        if Step = 3 then P.Cancel().Invoke()
        else P.SaveAsXml(TemporaryPath() + 'p.xml', TemporaryPath() + 'd.xml');
    end;
}"#;
    let o = al_testkit::outcomes_in(src, "T");
    assert_eq!(o[0].1, Outcome::Pass);
}

// corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun ('second'): a Cancel close of such a page stores nothing, the
// report does not run, and the next run opens with the defaults.
#[test]
fn with_save_values_a_cancel_close_stores_nothing() {
    let src = format!(
        r#"{}
codeunit 62790 T
{{
    Subtype = Test;
    var Step: Integer; Seen: Text;
    [Test] [HandlerFunctions('H')] procedure Run()
    var A: Record "RX Account";
    begin
        A.DeleteAll(); A."No." := 'A'; A.Insert(); Commit();
        Step := 1; Report.Run(Report::"RX Statement");
        Step := 2; Report.Run(Report::"RX Statement");
        A.Get('A');
        if (Seen <> 'note= showall=No') or (A.Seen <> 0) then Error('%1 %2', Seen, A.Seen);
    end;
    [RequestPageHandler] procedure H(var P: TestRequestPage "RX Statement")
    begin
        if Step = 1 then begin P.NoteText.SetValue('hello'); P.ShowAll.SetValue(true); P.Cancel().Invoke(); exit; end;
        Seen := 'note=' + P.NoteText.Value() + ' showall=' + P.ShowAll.Value();
        P.Cancel().Invoke();
    end;
}}"#,
        objects(true, false)
    );
    let o = al_testkit::outcomes_in(&src, "T");
    assert_eq!(o[0].1, Outcome::Pass);
}

// corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun ('second'): the close by SaveAsXml stores the values of the
// base and of the extension; the next run opens with them.
#[test]
fn with_save_values_a_save_as_xml_close_stores_the_base_and_extension_values() {
    let src = r#"
table 62710 "RY Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[20]) { } } keys { key(PK; Id) { } } }
report 62711 "RY Saved"
{
    ProcessingOnly = false;
    dataset { dataitem(Header; "RY Row") { column(HName; Name) { } } }
    requestpage { SaveValues = true; layout { area(Content) { group(Options) { field(ShowAll; ShowAll) { } } } } }
    var ShowAll: Boolean;
}
reportextension 62712 "RY Saved X" extends "RY Saved"
{
    dataset { modify(Header) { trigger OnAfterAfterGetRecord() begin end; } }
    requestpage { layout { addlast(Options) { field(NoteText; NoteText) { } } } }
    var NoteText: Text[50];
}
codeunit 62790 T
{
    Subtype = Test;
    var Step: Integer; Seen: Text;
    [Test] [HandlerFunctions('H')] procedure Run()
    var R: Record "RY Row";
    begin
        R.DeleteAll(); R.Id := 1; R.Name := 'one'; R.Insert(); Commit();
        Step := 1; Report.Run(Report::"RY Saved");
        Step := 2; Report.Run(Report::"RY Saved");
        if Seen <> 'note=hello showall=Yes' then Error(Seen);
    end;
    [RequestPageHandler] procedure H(var P: TestRequestPage "RY Saved")
    begin
        if Step = 1 then begin
            P.NoteText.SetValue('hello'); P.ShowAll.SetValue(true);
            P.SaveAsXml(TemporaryPath() + 'p.xml', TemporaryPath() + 'd.xml');
            exit;
        end;
        Seen := 'note=' + P.NoteText.Value() + ' showall=' + P.ShowAll.Value();
        P.Cancel().Invoke();
    end;
}"#;
    let o = al_testkit::outcomes_in(src, "T");
    assert_eq!(o[0].1, Outcome::Pass);
}

// corpus:"LT Y60 OP Ext SaveAsXml" ReportExt_SaveValues_SaveAsXml_NextRun ('first log' after an earlier saved run): the values a SaveAsXml
// close stored reach the next run without changing what the extension's data item triggers read.
#[test]
fn a_run_after_a_saved_run_reads_its_data_items() {
    let src = r#"
table 62720 "RZ Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[20]) { } } keys { key(PK; Id) { } } }
codeunit 62723 "RZ Log" { SingleInstance = true; var L: Text; procedure Add(E: Text) begin L += E + ';'; end; procedure Take(): Text var R: Text; begin R := L; L := ''; exit(R); end; }
report 62721 "RZ Saved"
{
    ProcessingOnly = false;
    dataset { dataitem(Header; "RZ Row") { column(HName; Name) { } dataitem(Line; "RZ Row") { DataItemLink = Id = field(Id); column(LName; Name) { } } } }
    requestpage { SaveValues = true; layout { area(Content) { group(Options) { field(ShowAll; ShowAll) { } } } } }
    var ShowAll: Boolean;
}
reportextension 62722 "RZ Saved X" extends "RZ Saved"
{
    dataset { modify(Line) { trigger OnAfterAfterGetRecord() begin Log.Add('line ' + Format(Line.Id)); end; } }
    requestpage { layout { addlast(Options) { field(NoteText; NoteText) { } } } }
    var NoteText: Text[50]; Log: Codeunit "RZ Log";
}
codeunit 62790 T
{
    Subtype = Test;
    [Test] [HandlerFunctions('H')] procedure Run()
    var R: Record "RZ Row"; L: Codeunit "RZ Log"; First: Text; Second: Text;
    begin
        R.DeleteAll(); R.Id := 1; R.Name := 'one'; R.Insert(); R.Id := 2; R.Name := 'two'; R.Insert(); Commit();
        Report.Run(Report::"RZ Saved"); First := L.Take();
        Report.Run(Report::"RZ Saved"); Second := L.Take();
        if First + '#' + Second <> 'line 1;line 2;#line 1;line 2;' then Error(First + '#' + Second);
    end;
    [RequestPageHandler] procedure H(var P: TestRequestPage "RZ Saved")
    begin
        P.NoteText.SetValue('hello'); P.ShowAll.SetValue(true);
        P.SaveAsXml(TemporaryPath() + 'p.xml', TemporaryPath() + 'd.xml');
    end;
}"#;
    let o = al_testkit::outcomes_in(src, "T");
    assert_eq!(o[0].1, Outcome::Pass);
}

// corpus:"W3 RpExt Probe"/BindSeed, corpus:"W3 RpExt Probe"/BindControls, corpus:"W3 RpExt Probe"/Bind_ExtControlOnBaseVariable_SetAlone_ReachesTheRun, corpus:"W3 RpExt Probe"/BindExtOnlyHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlThenBaseControl_SameVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindExtThenBaseHandler, corpus:"W3 RpExt Probe"/Bind_BaseControlThenExtControl_SameVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindBaseThenExtHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlOnDataItemField_ReachesTheRun, corpus:"W3 RpExt Probe"/BindRowFieldHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlOnOwnVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindOwnHandler, corpus:"W3 RpExt Probe"/Bind_RunRequestPage_ParametersText_AllBindings, corpus:"W3 RpExt Probe"/BindAllHandler (Bind_*, al-runner issue 6924 item 2.15): a control of an extension that changes
// the run, bound to a protected variable of the base, shows the variable but drops a value set through it; bound to a field of the
// base's data item or to the extension's own variable, it sets the place the run reads; RunRequestPage lists the controls.
const BIND_OBJECTS: &str = r#"
table 62710 "RB Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[20]) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 62711 "RB Log"
{
    SingleInstance = true;
    var Text: Text;
    procedure Add(T: Text) begin Text += T + ';'; end;
    procedure Take(): Text var R: Text; begin R := Text; Text := ''; exit(R); end;
}
report 62712 "RB Base"
{
    ProcessingOnly = true;
    dataset { dataitem(BindRow; "RB Row") { } }
    requestpage { layout { area(Content) { group(Opts) { field(BaseCtl; BaseVal) { } } } } }
    protected var BaseVal: Integer;
    trigger OnPreReport() var L: Codeunit "RB Log"; begin L.Add('base ' + Format(BaseVal) + ' ' + BindRow.Name); end;
}
reportextension 62713 "RB Ext" extends "RB Base"
{
    requestpage { layout { addlast(Opts) { field(ExtBaseCtl; BaseVal) { } field(ExtRowCtl; BindRow.Name) { } field(ExtOwnCtl; OwnVal) { } } } }
    var OwnVal: Integer;
    trigger OnPreReport() var L: Codeunit "RB Log"; begin L.Add('ext ' + Format(OwnVal)); end;
}
"#;

fn bind_run(handler: &str, body: &str) -> (Outcome, String) {
    let src = format!(
        r#"{BIND_OBJECTS}
codeunit 62790 T
{{
    Subtype = Test;
    var Log: Codeunit "RB Log";
    [Test] [HandlerFunctions('H')] procedure Run()
    var P: Text;
    begin
        Log.Take();
        Report.Run(Report::"RB Base");
        P := Log.Take();
        if P <> '{handler}' then Error('%1', P);
    end;
    [RequestPageHandler] procedure H(var RP: TestRequestPage "RB Base")
    begin
        {body}
        RP.OK().Invoke();
    end;
}}"#
    );
    let o = al_testkit::outcomes_in(&src, "T");
    (o[0].1.clone(), String::new())
}

#[test]
fn an_extension_control_on_a_base_variable_drops_a_value_set_through_it() {
    let (o, _) = bind_run("base 0 ;ext 0;", "RP.ExtBaseCtl.SetValue(4);");
    assert_eq!(o, Outcome::Pass, "{o:?}");
    let (o, _) = bind_run("base 8 ;ext 0;", "RP.ExtBaseCtl.SetValue(4); RP.BaseCtl.SetValue(8);");
    assert_eq!(o, Outcome::Pass, "{o:?}");
}

#[test]
fn an_extension_control_on_a_data_item_field_or_its_own_variable_reaches_the_run() {
    let (o, _) = bind_run("base 0 typed;ext 0;", "RP.ExtRowCtl.SetValue('typed');");
    assert_eq!(o, Outcome::Pass, "{o:?}");
    let (o, _) = bind_run("base 0 ;ext 7;", "RP.ExtOwnCtl.SetValue(7);");
    assert_eq!(o, Outcome::Pass, "{o:?}");
}
