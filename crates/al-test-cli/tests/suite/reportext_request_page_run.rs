//! A reportextension that changes the run (a modified data item trigger) and adds a field to the request page (al-runner issue
//! 6302): the value a request page handler sets reaches the extension's trigger. Mirrors corpus reports/
//! corpus:"LT WD Report Ext Request Page". A trigger on the extension's request page that writes a variable is not pinned with
//! such an extension and stays refused. With SaveValues the OK close is served (al-runner issue 8815).

use al_builtins::assumptions::Assumption;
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

fn outcome(save_values: bool, ext_trigger: bool) -> (Outcome, Vec<Assumption>) {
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
    begin P.NoteText.SetValue('hello'); P.OK().Invoke(); end;
}}"#,
        objects(save_values, ext_trigger)
    );
    let o = al_testkit::outcomes_and_marks_in(&src, "T");
    (o[0].1.clone(), o[0].2.clone())
}

#[test]
fn a_request_page_field_of_an_extension_that_changes_the_run_reaches_its_trigger() {
    assert_eq!(outcome(false, false), (Outcome::Pass, Vec::new()));
}

#[test]
fn a_trigger_on_the_extension_request_page_stays_refused_and_save_values_is_served() {
    let (o, _) = outcome(false, true);
    assert!(
        matches!(&o, Outcome::NotRun(why) if why.contains("changes the run and extends the request page")),
        "{o:?}"
    );
    // With SaveValues the close by OK of a run awaits corpus-pr2464:"SRR Saved Row Tests"/SRR_ExtensionThatChangesTheRun_OkWritesRow.
    assert_eq!(
        outcome(true, false),
        (Outcome::Pass, vec![Assumption::SavedRequestValuesRow])
    );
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
