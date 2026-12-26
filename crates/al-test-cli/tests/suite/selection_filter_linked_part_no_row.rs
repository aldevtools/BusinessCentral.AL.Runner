//! CurrPage.SetSelectionFilter in OnAfterGetCurrRecord of a ListPart whose SubPageLink selects no row (al-runner issue 6964; Base
//! Application's "Doc. Attachment List Factbox"): the part's Rec holds the linked fields and the selection is that record, a filter on
//! its key and a count of 0, whether the table has rows of other documents or none (corpus branch al-runtime-rs-staging-r6962,
//! corpus:"LT SFL Tests").

use super::field_extension_package_ids::run_alone;
use super::field_relation_field_no::{assert_assumed_by, assert_clean_pass};
use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppKind;
use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50120 "SP Head" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50121 "SP Line"
{
    fields { field(1; "Table ID"; Integer) { } field(2; "No."; Code[20]) { } field(3; "Line No."; Integer) { } }
    keys { key(PK; "Table ID", "No.", "Line No.") { Clustered = true; } }
}
codeunit 50124 "SP Log" { SingleInstance = true; var L: Text; procedure Add(E: Text) begin if L <> '' then L += ' | '; L += E; end;
    procedure Take(): Text var R: Text; begin R := L; L := ''; exit(R); end; }
page 50122 "SP Factbox"
{
    PageType = ListPart; SourceTable = "SP Line";
    layout { area(Content) { repeater(Lines) { field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnAfterGetCurrRecord()
    var Selected: Record "SP Line"; Log: Codeunit "SP Log";
    begin
        CurrPage.SetSelectionFilter(Selected);
        Log.Add('rec=' + Format(Rec."Table ID") + '/' + Rec."No." + '/' + Format(Rec."Line No.") + ' count=' + Format(Selected.Count()) + ' filters=' + Selected.GetFilters());
    end;
}
page 50123 "SP Card"
{
    PageType = Card; SourceTable = "SP Head";
    layout
    {
        area(Content) { field(NoCtl; Rec."No.") { } }
        area(FactBoxes) { part(Attachments; "SP Factbox") { SubPageLink = "Table ID" = const(50120), "No." = field("No."); } }
    }
}
codeunit 50125 T
{
    Subtype = Test;
    local procedure Start()
    var Head: Record "SP Head"; Line: Record "SP Line";
    begin
        Head.DeleteAll(); Line.DeleteAll(); Head."No." := 'A'; Head.Insert();
    end;
    local procedure AddLine(No: Code[20]; LineNo: Integer)
    var Line: Record "SP Line";
    begin
        Line."Table ID" := 50120; Line."No." := No; Line."Line No." := LineNo; Line.Insert();
    end;
    [Test] procedure OtherRows()
    var Card: TestPage "SP Card"; Log: Codeunit "SP Log";
    begin
        Start(); AddLine('B', 1); AddLine('B', 2);
        Card.OpenView();
        Error('%1', Log.Take());
    end;
    [Test] procedure Empty()
    var Card: TestPage "SP Card"; Log: Codeunit "SP Log";
    begin
        Start();
        Card.OpenView();
        Error('%1', Log.Take());
    end;
    [Test] procedure OwnRow()
    var Card: TestPage "SP Card"; Log: Codeunit "SP Log";
    begin
        Start(); AddLine('A', 7); AddLine('B', 1);
        Card.OpenView();
        Error('%1', Log.Take());
    end;
}
"#;

/// corpus:"LT SFL Tests": `rec=95656/A/0 count=0 filters=Table ID: 95656, No.: A, Line No.: 0` (_TableHasOtherRows,
/// _TableEmpty), `rec=95656/A/7 count=1 filters=... Line No.: 7` (_OnOwnRow), here with table 50120.
#[test]
fn selection_of_a_linked_part_on_no_row_is_its_linked_record() {
    let got: Vec<_> = outcomes_in(SRC, "T").into_iter().map(|(_, o)| o).collect();
    let fail = |s: &str| Outcome::Fail(s.into());
    assert_eq!(
        got,
        vec![
            fail("rec=50120/A/0 count=0 filters=Table ID: 50120, No.: A, Line No.: 0"),
            fail("rec=50120/A/0 count=0 filters=Table ID: 50120, No.: A, Line No.: 0"),
            fail("rec=50120/A/7 count=1 filters=Table ID: 50120, No.: A, Line No.: 7"),
        ]
    );
}

/// The triggers of Base Application page 5850 and its part 5852, as in the shape P5850 of SelectionFilterLookupTriggers.al: a ListPlus
/// that runs modal as a lookup, OnInit, OnOpenPage and OnAfterGetRecord on it, a linked part with OnOpenPage next to OnFindRecord,
/// OnNextRecord and OnAfterGetRecord.
const LOOKUP_SRC: &str = r#"
table 50120 "SP Head" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50121 "SP Line"
{
    fields { field(1; Doc; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Cust; Integer) { } }
    keys { key(PK; Doc, "Line No.") { Clustered = true; } key(Link; Cust) { } }
}
codeunit 50124 "SP Log" { SingleInstance = true; var L: Text; procedure Add(E: Text) begin if L <> '' then L += ' | '; L += E; end;
    procedure Take(): Text var R: Text; begin R := L; L := ''; exit(R); end; }
page 50122 "SP Lines"
{
    PageType = ListPart; SourceTable = "SP Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "SP Line"; Fresh: Record "SP Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "SP Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "SP Log";
}
page 50123 "SP Lookup"
{
    PageType = ListPlus; SourceTable = "SP Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "SP Lines") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    procedure Selected(): Text
    var Line: Record "SP Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "SP Log";
}
codeunit 50125 T
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Log: Codeunit "SP Log"; Steps: Text;
    [ModalPageHandler] procedure Handler(var Lookup: TestPage "SP Lookup")
    begin
        Log.Take();
        Lookup.Lines.Filter.SetFilter(Doc, DocFilter);
        Steps := 'filter [' + Log.Take() + ']';
        case CloseBy of
            'OK': Lookup.OK().Invoke();
            'Cancel': Lookup.Cancel().Invoke();
        end;
    end;
    local procedure Run(NewFilter: Text; NewClose: Text)
    var Head: Record "SP Head"; Lookup: Page "SP Lookup"; Result: Action;
    begin
        AddLine('S1', 1, 1); AddLine('S1', 2, 1); AddLine('S2', 1, 1); AddLine('S9', 1, 2);
        Head.Id := 1; Head.Insert();
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "SP Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [Test] [HandlerFunctions('Handler')] procedure NoRowOk() begin Run('S9', 'OK'); end;
    [Test] [HandlerFunctions('Handler')] procedure NoRowCancel() begin Run('S9', 'Cancel'); end;
    [Test] [HandlerFunctions('Handler')] procedure NoRowHandlerEnd() begin Run('S9', ''); end;
    [Test] [HandlerFunctions('Handler')] procedure OneRowOk() begin Run('S2', 'OK'); end;
}
"#;

/// corpus-pr2922:"LT SLT P5850 Tests" Page_SetSelectionFilter_Trg_P5850_NoRow_OK, _NoRow_Cancel, _NoRow_End, _OneRow_OK.
#[test]
fn selection_of_a_filtered_part_of_a_closed_lookup_with_the_triggers_of_page_5850() {
    let mut got: Vec<_> = outcomes_in(LOOKUP_SRC, "T").into_iter().map(|(_, o)| o).collect();
    let on_row = got.split_off(3);
    let fail = |s: &str| Outcome::Fail(s.into());
    let no_row = "copy 0/S9/0 0 Doc: S9, Line No.: 0 fresh 0//0 0 Doc: S9, Line No.: 0 got 0/S9/0";
    assert_eq!(
        got,
        vec![
            fail(&format!("filter [PF-] close [] LookupOK {no_row}")),
            fail(&format!("filter [PF-] close [HR] LookupCancel {no_row}")),
            fail(&format!("filter [PF-] close [] LookupCancel {no_row}")),
        ]
    );
    // On a row BC leaves the fields of the record without filters blank as well; every page writes the row's fields there, so the
    // text up to that record is compared.
    let Outcome::Fail(on_row) = &on_row[0] else {
        panic!("{on_row:?}")
    };
    let expected = "filter [PF- | PR S2/1 | PN1=0] close [] LookupOK copy 1/S2/1 1 Doc: S2, Line No.: 1 fresh ";
    assert!(on_row.starts_with(expected), "{on_row}");
}

/// Runs `LOOKUP_SRC` with the triggers `find`, `next` and `after_get` in the linked part, and tests that pass on whichever landing.
fn landing_with(find: &str, next: &str, after_get: &str) -> Vec<(String, Outcome, Vec<Assumption>)> {
    let swapped = |line: &str| {
        let own = line.trim_start();
        let new = match own {
            _ if own.starts_with("trigger OnFindRecord(") => find,
            _ if own.starts_with("trigger OnNextRecord(") => next,
            _ if own.starts_with("trigger OnAfterGetRecord() begin Log.Add('PR ") => after_get,
            _ if own.starts_with("Error('%1 close") => "Result := Result;",
            _ if own.starts_with("[Test] [HandlerFunctions('Handler')] procedure OneRowOk") => {
                "[Test] [HandlerFunctions('Handler')] procedure OneRow() begin Run('S2', 'OK'); end;
                [Test] [HandlerFunctions('Handler')] procedure TwoRows() begin Run('S1', 'OK'); end;
                [Test] [HandlerFunctions('Widened')] procedure LaterRow() begin Run('S2', 'OK'); end;
                [ModalPageHandler] procedure Widened(var Lookup: TestPage \"SP Lookup\")
                begin
                    Lookup.Lines.Filter.SetFilter(Doc, 'S2');
                    Lookup.Lines.Filter.SetFilter(Doc, 'S1|S2');
                    Lookup.OK().Invoke();
                end;"
            }
            _ => line,
        };
        format!("{new}\n")
    };
    let src: String = LOOKUP_SRC.lines().map(swapped).collect();
    run_alone(&[("c1f1a2b4-0000-4000-8000-000000050120", AppKind::Workspace, &src)])
}

/// The triggers of the part of Base Application page 5850 in short: OnFindRecord hands its Which to `Rec.Find` and to a
/// publisher, and the three write only variables of the page, a temporary record among them.
const FIND_5850: &str = r#"
    trigger OnFindRecord(Which: Text): Boolean
    begin
        OnBeforeFind(Rec, Which);
        if Rec.IsEmpty() then;
        if Rec.Find(Which) then begin
            Kept := Rec;
            while true do begin
                Shown := IsShown(Rec);
                if Shown then exit(true);
                if Rec.Next(1) = 0 then begin
                    Rec := Kept;
                    exit(Rec.Find(Which));
                end;
            end;
        end;
        exit(false);
    end;
    local procedure IsShown(Line: Record "SP Line"): Boolean begin Qty := Line."Line No."; exit(Qty > 0); end;
    [IntegrationEvent(false, false)] local procedure OnBeforeFind(var Line: Record "SP Line"; var Which: Text) begin end;
    var Kept: Record "SP Line"; First: Record "SP Line" temporary; Shown: Boolean; Qty: Integer;"#;
const NEXT_5850: &str = r#"
    trigger OnNextRecord(Steps: Integer): Integer
    var Moved: Integer;
    begin
        Kept := Rec;
        Moved := Rec.Next(Steps);
        Shown := IsShown(Rec);
        if Moved <> 0 then Kept := Rec;
        Rec := Kept;
        exit(Moved);
    end;"#;
const AFTER_GET_5850: &str = r#"
    trigger OnAfterGetRecord()
    begin
        First.SetRange(Doc, Rec.Doc);
        if not First.FindFirst() then begin First := Rec; First.Insert(); end;
    end;"#;

/// The part's triggers cannot tell `-` from the runner's `=><`, nor see its extra OnNextRecord(-1): the landing is the one
/// that needs no assumption, but for a filter that leaves the part on a row that is not the first. A write to a variable of the
/// page, a restored copy of Rec and a method that only reads Rec do not show it.
#[test]
fn a_filtered_part_whose_triggers_cannot_see_the_landing_carries_no_assumption() {
    let o = landing_with(FIND_5850, NEXT_5850, AFTER_GET_5850);
    assert_clean_pass(&o, &["NoRowOk", "NoRowCancel", "NoRowHandlerEnd", "OneRow", "TwoRows"]);
    assert_assumed_by(&o, &["LaterRow"], Assumption::LinkedPartFilterLanding);
}

/// A trigger that shows the landing outside the page keeps the measured one (corpus-pr2922:"LT SLT P5850 Tests"): OnFindRecord
/// uses its Which for more than its find, changes the view of Rec or assigns it another record, or OnNextRecord or OnAfterGetRecord writes a table or shows a message.
#[test]
fn a_filtered_part_whose_triggers_show_the_landing_carries_the_assumption() {
    let log_which = "trigger OnFindRecord(Which: Text): Boolean begin Log.Add(Which); exit(Rec.Find(Which)); end;";
    let plain_find = "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;";
    let plain_next = "trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;";
    let head = "var Head: Record \"SP Head\"; begin Head.Id := 5; if not Head.Insert() then Head.Delete();";
    let write_next = format!("trigger OnNextRecord(Steps: Integer): Integer {head} exit(Rec.Next(Steps)); end;");
    let write_get = format!("trigger OnAfterGetRecord() {head} end;");
    let log_next = "trigger OnNextRecord(Steps: Integer): Integer begin Log.Add('N'); exit(Rec.Next(Steps)); end;";
    let two_finds =
        "trigger OnFindRecord(Which: Text): Boolean begin Rec.SetRange(\"Line No.\", 1); exit(Rec.Find(Which)); end;";
    let proc_view = "trigger OnFindRecord(Which: Text): Boolean begin Narrow(); exit(Rec.Find(Which)); end;
        local procedure Narrow() begin Rec.SetRange(\"Line No.\", 1); end;";
    let other_rec = "trigger OnFindRecord(Which: Text): Boolean var Other: Record \"SP Line\"; begin
        if Rec.Find(Which) then Rec := Other; exit(Rec.Find(Which)); end;";
    let tests = [
        "NoRowOk",
        "NoRowCancel",
        "NoRowHandlerEnd",
        "OneRow",
        "TwoRows",
        "LaterRow",
    ];
    // The find itself shows these, so a view with no row shows them too.
    for find in [log_which, two_finds, proc_view, other_rec] {
        let o = landing_with(find, plain_next, "");
        assert_assumed_by(&o, &tests, Assumption::LinkedPartFilterLanding);
    }
    // These need a row: with none OnNextRecord and OnAfterGetRecord do not run.
    for (next, after_get) in [
        (write_next.as_str(), ""),
        (plain_next, write_get.as_str()),
        (log_next, ""),
    ] {
        let o = landing_with(plain_find, next, after_get);
        assert_assumed_by(&o, &tests[3..], Assumption::LinkedPartFilterLanding);
        assert_clean_pass(&o, &tests[..3]);
    }
    let o = landing_with(plain_find, plain_next, "");
    assert_clean_pass(&o, &tests[..5]);
}

/// `LOOKUP_SRC` with an action on the part and one on the lookup, two rows in the filtered view, and `step` between the filter
/// and `close`. Answers what the triggers logged at the filter, at the step and at the close. The part shows its rows in the
/// primary key, as in the matrix of runner PR 12109; `call_on_part_sorted_by_link` keeps the other key.
fn call_after_filter(step: &str, close: &str) -> String {
    calls_on_lookup(step, close, &[LINES_IN_PRIMARY_KEY])
}

/// The part of `LOOKUP_SRC` without its sorting by the link field.
const LINES_IN_PRIMARY_KEY: (&str, &str) = (" SubPageView = sorting(Cust);", "");

/// `call_after_filter` on a part that can be edited.
fn call_on_editable_part(step: &str, close: &str) -> String {
    calls_on_lookup(
        step,
        close,
        &[LINES_IN_PRIMARY_KEY, ("\"SP Line\"; Editable = false;", "\"SP Line\";")],
    )
}

/// `call_after_filter` on the part as `LOOKUP_SRC` has it, sorted by the link field.
fn call_on_part_sorted_by_link(step: &str, close: &str) -> String {
    calls_on_lookup(step, close, &[])
}

fn calls_on_lookup(step: &str, close: &str, changes: &[(&str, &str)]) -> String {
    let part_action =
        "actions { area(Processing) { action(PartAct) { trigger OnAction() begin Log.Add('pAct'); end; } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;";
    let host_action =
        "actions { area(Processing) { action(HostAct) { trigger OnAction() begin Log.Add('hAct'); end; } } }
    trigger OnInit() begin Log.Add('HInit'); end;";
    let handler = format!(
        "Lookup.Lines.Filter.SetFilter(Doc, DocFilter); Steps := 'filter [' + Log.Take() + ']';
        {step}; Steps += ' step [' + Log.Take() + ']';
        Lookup.{close}().Invoke();"
    );
    let swapped = |line: &str| {
        let new = match line.trim_start() {
            "trigger OnOpenPage() begin Log.Add('POpen'); end;" => part_action,
            "trigger OnInit() begin Log.Add('HInit'); end;" => host_action,
            "Lookup.Lines.Filter.SetFilter(Doc, DocFilter);" => &handler,
            "Steps := 'filter [' + Log.Take() + ']';" => "",
            "case CloseBy of" | "'OK': Lookup.OK().Invoke();" | "'Cancel': Lookup.Cancel().Invoke();" | "end;" => {
                if line.starts_with("        ") {
                    ""
                } else {
                    line
                }
            }
            _ => line,
        };
        format!("{new}\n")
    };
    let src: String = LOOKUP_SRC
        .lines()
        .map(swapped)
        .collect::<String>()
        .replace(
            "procedure NoRowOk() begin Run('S9', 'OK'); end;",
            "procedure TwoRows() begin Run('S1', ''); end;",
        )
        .replace(
            "[Test] [HandlerFunctions('Handler')] procedure NoRowCancel() begin Run('S9', 'Cancel'); end;",
            "",
        )
        // What the steps write: a field of the line, a field of the host and a page variable whose OnValidate asks for an Update.
        .replace(
            "field(3; Cust; Integer) { }",
            "field(3; Cust; Integer) { } field(4; Qty; Integer) { }",
        )
        .replace(
            "field(DocCtl; Rec.Doc) { }",
            "field(DocCtl; Rec.Doc) { } field(QtyCtl; Rec.Qty) { }",
        )
        .replace(
            "fields { field(1; Id; Integer) { } }",
            "fields { field(1; Id; Integer) { } field(2; Name; Text[20]) { } }",
        )
        .replace("ModifyAllowed = false; ", "")
        .replace(
            "field(IdCtl; Rec.Id) { }",
            "field(IdCtl; Rec.Id) { } field(NameCtl; Rec.Name) { }
            field(HostCtl; HostVar) { trigger OnValidate() begin Log.Add('hVal'); CurrPage.Update(false); end; }",
        )
        .replace(
            "procedure Selected(): Text\n    var Line:",
            "var HostVar: Integer;\n    procedure Selected(): Text\n    var Line:",
        )
        .replace(
            "[Test] [HandlerFunctions('Handler')] procedure NoRowHandlerEnd() begin Run('S9', ''); end;",
            "",
        )
        .replace(
            "[Test] [HandlerFunctions('Handler')] procedure OneRowOk() begin Run('S2', 'OK'); end;",
            "",
        )
        .replace(
            "Error('%1 close [%2] %3 %4', Steps, Log.Take(), Result, Lookup.Selected());",
            "Error('%1 close [%2]', Steps, Log.Take());",
        );
    let src = changes.iter().fold(src, |src, (old, new)| {
        assert!(src.contains(old), "{old}");
        src.replace(old, new)
    });
    let got = outcomes_in(&src, "T");
    let [(_, Outcome::Fail(text))] = got.as_slice() else {
        panic!("{got:?}")
    };
    // The lookup's own reads are left out: the cells behind these tests did not log them.
    text.replace("HR | ", "").replace(" | HR", "")
}

/// The filter's own reads of two rows: from the first one, with no step back.
const TWO_ROWS: &str = "filter [PF- | PR S1/1 | PN1=1 | PR S1/2 | PN1=0]";

/// corpus-pr2922:"LT R1B Call Tests" Call_Ok: the read of the current row is left pending, and the OK runs it.
#[test]
fn the_ok_of_a_lookup_reads_the_row_the_filter_left_pending() {
    for call in [call_after_filter, call_on_part_sorted_by_link] {
        assert_eq!(call("", "OK"), format!("{TWO_ROWS} step [] close [PR S1/1]"));
    }
}

/// corpus-pr2922:"LT R1B Call Tests" Call_Cancel `CA[R1 F=:11 R1]`: the pending read, then the row once more. A part in another key
/// than the primary key reads its row once more before it asks: corpus-pr2922:"SFR4 Sorted Asc Part Tests", the cell SAP3R/F_Z_CA_2
/// `CA[R2 R2 F=:12 R2]` of runner PR 12109.
#[test]
fn the_cancel_of_a_lookup_reads_the_pending_row_and_asks_for_it_again() {
    assert_eq!(
        call_after_filter("", "Cancel"),
        format!("{TWO_ROWS} step [] close [PR S1/1 | PF= | PR S1/1]")
    );
    assert_eq!(
        call_on_part_sorted_by_link("", "Cancel"),
        format!("{TWO_ROWS} step [] close [PR S1/1 | PR S1/1 | PF= | PR S1/1]")
    );
}

/// An action runs the pending read first and then reads the part again, asked for with `=>`; an action of the part also reads
/// the current row once before and once after itself. BC 28.5, a standalone app (al-runner issue 6964): HACTok_2 and PACTok_2.
#[test]
fn an_action_after_a_filter_reads_the_pending_row_first() {
    let again = "PF=> | PR S1/1 | PN1=1 | PR S1/2 | PN1=0 | PR S1/1 | PN-1=0";
    assert_eq!(
        call_after_filter("Lookup.HostAct.Invoke()", "OK"),
        format!("{TWO_ROWS} step [PR S1/1 | hAct | {again}] close []")
    );
    assert_eq!(
        call_after_filter("Lookup.Lines.PartAct.Invoke()", "OK"),
        format!("{TWO_ROWS} step [PR S1/1 | PR S1/1 | pAct | PR S1/1 | {again}] close []")
    );
}

/// `First()` and a value read leave the read pending for the OK. BC 28.5, a standalone app (al-runner issue 6964): FIRSTok_2.
#[test]
fn first_and_a_value_read_leave_the_row_pending() {
    for step in ["Lookup.Lines.First()", "Lookup.Lines.LineNoCtl.Value()"] {
        assert_eq!(
            call_after_filter(step, "OK"),
            format!("{TWO_ROWS} step [] close [PR S1/1]"),
            "{step}"
        );
    }
}

/// On the last row, the one the triggers read last, nothing is pending. BC 28.5, a standalone app (al-runner issue 6964):
/// NEXTok_2.
#[test]
fn a_move_onto_the_last_row_leaves_nothing_pending() {
    assert_eq!(
        call_after_filter("Lookup.Lines.Next()", "OK"),
        format!("{TWO_ROWS} step [] close []")
    );
}

/// A Cancel asks for the row the part stands on with `=` and reads it, wherever the part was moved to. BC 28.5, the matrix of
/// runner PR 12109: P3R/F_NEXT_CA_2, P3R/F_LAST_CA_2.
#[test]
fn the_cancel_after_a_move_asks_for_the_row_the_part_stands_on() {
    for step in ["Lookup.Lines.Next()", "Lookup.Lines.Last()"] {
        assert_eq!(
            call_after_filter(step, "Cancel"),
            format!("{TWO_ROWS} step [] close [PF= | PR S1/2]"),
            "{step}"
        );
    }
}

/// An action after a move reads the part again from the row it stands on: the rows after it, then those before it, which leaves the
/// read of its row pending once more. BC 28.5, the matrix of runner PR 12109: QP3R/F_LAST_PACT_OK_3, QP3R/F_LAST_HACT_OK_3.
#[test]
fn an_action_after_a_move_reads_the_part_from_the_row_it_stands_on() {
    let again = "PF=> | PR S1/2 | PN1=0 | PN-1=-1 | PR S1/1 | PN-1=0";
    assert_eq!(
        call_after_filter("Lookup.Lines.Last(); Lookup.HostAct.Invoke()", "OK"),
        format!("{TWO_ROWS} step [hAct | {again}] close [PR S1/2]")
    );
    assert_eq!(
        call_after_filter("Lookup.Lines.Last(); Lookup.Lines.PartAct.Invoke()", "OK"),
        format!("{TWO_ROWS} step [PR S1/2 | pAct | PR S1/2 | {again}] close [PR S1/2]")
    );
}

/// A second filter after a move lands from the view's start as the first one does. BC 28.5, the matrix of runner PR 12109:
/// QP3R/F_NEXT_F2_OK_3.
#[test]
fn a_filter_after_a_move_lands_from_the_start_of_the_view() {
    let step = "Lookup.Lines.Next(); Log.Take(); Lookup.Lines.Filter.SetFilter(Doc, DocFilter)";
    assert_eq!(
        call_after_filter(step, "OK"),
        format!(
            "{TWO_ROWS} step [{}] close [PR S1/1]",
            &TWO_ROWS["filter [".len()..TWO_ROWS.len() - 1]
        )
    );
}

/// An action on a part in another key than the primary key: the reading of the primary key, with one more read of the row before
/// `=>`. BC 28.5, round 4 of the matrix of runner PR 12109: SAP3R/F_HACT_OK_3, SAP3R/F_PACT_OK_3.
#[test]
fn an_action_on_a_part_in_another_key_reads_its_row_once_more_before_it_asks() {
    let call = call_on_part_sorted_by_link;
    assert_eq!(
        call("Lookup.HostAct.Invoke()", "OK"),
        format!("{TWO_ROWS} step [PR S1/1 | hAct | PR S1/1 | {AGAIN}] close []")
    );
    assert_eq!(
        call("Lookup.Lines.PartAct.Invoke()", "OK"),
        format!("{TWO_ROWS} step [PR S1/1 | PR S1/1 | pAct | PR S1/1 | PR S1/1 | {AGAIN}] close []")
    );
}

/// What a part reads at a call right after the open, with no filter before: a Cancel asks for its row, an action of the host reads
/// the rows again. A descending part has the read of its row pending from the open on. BC 28.5, round 4 of the matrix of
/// runner PR 12109: NAP3R/CA_3, NAP3R/HACT_OK_3, NDP3R/OK_3.
#[test]
fn the_rule_holds_from_the_open_on() {
    let unfiltered = |step: &str, close: &str, view: &str| {
        let changes = &[
            (" SubPageView = sorting(Cust);", view),
            ("Lookup.Lines.Filter.SetFilter(Doc, DocFilter);", ""),
        ];
        calls_on_lookup(step, close, changes)
    };
    assert_eq!(unfiltered("", "Cancel", ""), "filter [] step [] close [PF= | PR S1/1]");
    let again = "PF=> | PR S1/1 | PN1=1 | PR S1/2 | PN1=1 | PR S2/1 | PN1=0 | PR S1/1 | PN-1=0";
    assert_eq!(
        unfiltered("Lookup.HostAct.Invoke()", "OK", ""),
        format!("filter [] step [hAct | {again}] close []")
    );
    let descending = " SubPageView = sorting(Doc, \"Line No.\") order(descending);";
    assert_eq!(unfiltered("", "OK", descending), "filter [] step [] close [PR S1/1]");
}

/// `Last()` on a load of 20 rows reads the first row, the last row and the end, and goes to its last row without another
/// OnFindRecord. BC 28.5, the matrix of runner PR 12109: P3R/F_LAST_OK_20 `LAST=1[R1 R20 N1=0:20]`.
#[test]
fn last_on_a_full_load_asks_for_the_end_once() {
    let rows = &[
        LINES_IN_PRIMARY_KEY,
        (
            "AddLine('S1', 2, 1);",
            "for LineNo := 2 to 20 do AddLine('S1', LineNo, 1);",
        ),
        (
            "var Head: Record \"SP Head\"; Lookup:",
            "var LineNo: Integer; Head: Record \"SP Head\"; Lookup:",
        ),
    ];
    let got = calls_on_lookup("Lookup.Lines.Last()", "OK", rows);
    let (_, last) = got.split_once(" step ").expect(&got);
    assert_eq!(last, "[PR S1/1 | PR S1/20 | PN1=0] close [PR S1/20]");
}

/// `GoToKey` off a row the test typed in adds its row to the selected one, which `Next()` and `Last()` leave where the filter or
/// the last `GoToKey` put it. BC 28.5, round 4 of the matrix of runner PR 12109: BP3E/F_NEXT_PSET_GTK_OK_2, F_LAST_PSET_GTK_OK_2,
/// F_GTK_PSET_GTK1_OK_2, F_NEXT_PSET_GTK1_OK_2, F_GTK_PSET_GTK_OK_2, F_GTK_PSET_FIRST_OK_2.
#[test]
fn a_go_to_key_off_a_typed_row_selects_two_rows() {
    let selection = |before: &str, after: &str| {
        let step = format!("Lookup.Lines.{before}; Lookup.Lines.QtyCtl.SetValue(5); Lookup.Lines.{after}");
        let changes = &[
            LINES_IN_PRIMARY_KEY,
            ("\"SP Line\"; Editable = false;", "\"SP Line\";"),
            (
                "Error('%1 close [%2]', Steps, Log.Take());",
                "Error(Lookup.Selected());",
            ),
            (
                "exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));",
                "exit(Format(Fresh.Count()) + '~' + Fresh.GetFilters());",
            ),
        ];
        calls_on_lookup(&step, "OK", changes)
    };
    let (first, last) = ("GoToKey('S1', 1)", "GoToKey('S1', 2)");
    let both = "2~Marked: Yes, Doc: S1 got 1/S1/";
    assert_eq!(selection("Next()", last), format!("{both}2"));
    assert_eq!(selection("Last()", last), format!("{both}2"));
    assert_eq!(selection(last, first), format!("{both}1"));
    let one = |line: i32| format!("1~Doc: S1, Line No.: {line} got 1/S1/{line}");
    assert_eq!(selection("Next()", first), one(1));
    assert_eq!(selection(last, last), one(2));
    assert_eq!(selection(last, "First()"), one(1));
}

/// `Last()` onto the row the triggers read last leaves a read pending on an editable part, and none on a read-only one. BC 28.5, the
/// matrix of runner PR 12109: P3E/F_LAST_OK_2, P3E/F_LAST_CA_2, P3R/F_LAST_OK_2.
#[test]
fn last_leaves_a_read_pending_on_an_editable_part() {
    let step = "Lookup.Lines.Last()";
    assert_eq!(call_after_filter(step, "OK"), format!("{TWO_ROWS} step [] close []"));
    assert_eq!(
        call_on_editable_part(step, "OK"),
        format!("{TWO_ROWS} step [] close [PR S1/2]")
    );
    assert_eq!(
        call_on_editable_part(step, "Cancel"),
        format!("{TWO_ROWS} step [] close [PR S1/2 | PF= | PR S1/2]")
    );
}

/// A SetValue on an editable part reads nothing; the call that leaves the typed row runs the pending read. `First()` and
/// `Previous()` on the first row leave it for the close. BC 28.5, the matrix of runner PR 12109: P3E/F_PSET_OK_2,
/// QP3E/F_PSET_NEXT_OK_3, F_PSET_LAST_OK_3, F_PSET_F2_OK_3, F_PSET_SFLD_OK_3, F_PSET_FIRST_OK_3, F_PSET_PREV_OK_3.
#[test]
fn the_call_that_leaves_a_typed_row_runs_the_pending_read() {
    let after_typing = |call: &str, step: &str, close: &str| {
        assert_eq!(
            call_on_editable_part(&format!("Lookup.Lines.QtyCtl.SetValue(5); {call}"), "OK"),
            format!("{TWO_ROWS} step [{step}] close [{close}]"),
            "{call}"
        );
    };
    let lands = &TWO_ROWS["filter [".len()..TWO_ROWS.len() - 1];
    after_typing("", "", "PR S1/1");
    after_typing("Lookup.Lines.First()", "", "PR S1/1");
    after_typing("Lookup.Lines.Previous()", "", "PR S1/1");
    after_typing("Lookup.Lines.Next()", "PR S1/1", "PR S1/2");
    after_typing("Lookup.Lines.Last()", "PR S1/1", "PR S1/2");
    after_typing("Lookup.NameCtl.SetValue('x')", "PR S1/1", "");
    after_typing(
        "Lookup.Lines.Filter.SetFilter(Doc, DocFilter)",
        &format!("PR S1/1 | {lands}"),
        "PR S1/1",
    );
}

/// The rows a part reads again from the first of two.
const AGAIN: &str = "PF=> | PR S1/1 | PN1=1 | PR S1/2 | PN1=0 | PR S1/1 | PN-1=0";

/// The save of the host's typed row before the body of a host action reads no part, on a host without OnAfterGetRecord as in
/// the matrix of runner PR 12109. BC 28.5: QP3R/F_SFLD_HACT_OK_3.
#[test]
fn the_save_before_a_host_action_reads_no_part() {
    let host = ("    trigger OnAfterGetRecord() begin Log.Add('HR'); end;\n", "");
    assert_eq!(
        calls_on_lookup(
            "Lookup.NameCtl.SetValue('x'); Lookup.HostAct.Invoke()",
            "OK",
            &[LINES_IN_PRIMARY_KEY, host]
        ),
        format!("{TWO_ROWS} step [PR S1/1 | hAct | {AGAIN}] close []")
    );
}

/// A CurrPage.Update in the OnValidate of a host control reads the part from its row, asked for with `=>`: after the filter with the
/// pending read in front, before any filter without. BC 28.5, the matrix of runner PR 12109: UHP3R/F_M2_OK_3, UHP3R/M2_F_OK_3.
#[test]
fn an_update_in_a_host_validate_reads_the_part_from_its_row() {
    assert_eq!(
        call_after_filter("Lookup.HostCtl.SetValue(1)", "OK"),
        format!("{TWO_ROWS} step [hVal | PR S1/1 | {AGAIN}] close []")
    );
    let (filter, update) = (
        "Lookup.Lines.Filter.SetFilter(Doc, DocFilter);",
        "Lookup.HostCtl.SetValue(1);",
    );
    let lines = &[LINES_IN_PRIMARY_KEY, (filter, &format!("{update} {filter}"))];
    let got = calls_on_lookup("", "OK", lines);
    let all_lines = "PF=> | PR S1/1 | PN1=1 | PR S1/2 | PN1=1 | PR S2/1 | PN1=0 | PR S1/1 | PN-1=0";
    let filter = &TWO_ROWS["filter [".len()..];
    assert_eq!(
        got,
        format!("filter [hVal | {all_lines} | {filter} step [] close [PR S1/1]")
    );
}
