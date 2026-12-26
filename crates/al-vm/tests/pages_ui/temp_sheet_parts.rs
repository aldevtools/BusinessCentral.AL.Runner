//! A Worksheet with InsertAllowed = false over a temporary table runs its FactBox each time the row it shows changes (corpus PR
//! 2870 "XA HXG Tests" `TestFilter_SetFilter_PartOpen*`, corpus PR 2669 "WGP Tests" `Cc_*`; assumption `filter-stay-parts`).

use al_builtins::assumptions::{Assumption, take_hits};

const SRC: &str = r#"
table 51520 "TS Line" { fields { field(1; Id; Integer) { } field(2; "Kind Filter"; Integer) { FieldClass = FlowFilter; } } keys { key(PK; Id) { } } }
codeunit 51521 "TS Log"
{
    SingleInstance = true;
    var Buf: Text;
    procedure Add(T: Text) begin Buf += T; end;
    procedure Take(): Text var R: Text; begin R := Buf; Buf := ''; exit(R); end;
}
page 51522 "TS Info"
{
    PageType = CardPart;
    SourceTable = "TS Line";
    layout { area(Content) { field(IdF; Rec.Id) { } } }
    var L: Codeunit "TS Log";
    trigger OnAfterGetCurrRecord() begin L.Add('P:' + Format(Rec.Id) + ';'); end;
}
page 51523 "TS Host"
{
    PageType = Worksheet;
    SourceTable = "TS Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "TS Info") { SubPageLink = Id = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var Stored: Record "TS Line"; I: Integer;
                begin
                    for I := 1 to 4 do begin
                        Rec.Id := I; Rec.Insert(); Stored := Rec; Stored.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
    var L: Codeunit "TS Log";
    // ROW TRIGGERS
}
page 51524 "TS No Source"
{
    PageType = Worksheet;
    InsertAllowed = false;
    layout { area(FactBoxes) { part(Info; "TS Info") { } } }
}
codeunit 51525 "TS Test"
{
    var L: Codeunit "TS Log";
    procedure Open(): Text
    var P: TestPage "TS Host";
    begin P.OpenEdit(); exit(L.Take()); end;
    procedure Fill(): Text
    var P: TestPage "TS Host";
    begin P.OpenEdit(); L.Take(); P.Fill.Invoke(); exit(L.Take()); end;
    procedure Walk(): Text
    var P: TestPage "TS Host";
    begin P.OpenEdit(); P.Fill.Invoke(); L.Take(); P.GoToKey(3); exit(L.Take()); end;
    procedure WalkMiss(): Text
    var P: TestPage "TS Host"; Found: Boolean;
    begin P.OpenEdit(); P.Fill.Invoke(); L.Take(); Found := P.GoToKey(9); exit(Format(Found, 0, 9) + ':' + L.Take()); end;
    procedure WalkFrom3(Target: Integer): Text
    var P: TestPage "TS Host";
    begin P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3); L.Take(); P.GoToKey(Target); exit(L.Take()); end;
    procedure WalkBack(): Text begin exit(WalkFrom3(2)); end;
    procedure WalkOn(): Text begin exit(WalkFrom3(4)); end;
    procedure WalkToTheSameRow(): Text begin exit(WalkFrom3(3)); end;
    procedure WalkFirstOnFirst(): Text
    var P: TestPage "TS Host";
    begin P.OpenEdit(); P.Fill.Invoke(); L.Take(); P.GoToKey(1); exit(L.Take()); end;
    procedure FirstAfterDelete(): Text
    var P: TestPage "TS Host"; Stored: Record "TS Line"; T: Text;
    begin
        P.OpenEdit(); P.Fill.Invoke(); T := P.Info.IdF.Value(); Stored.Get(1); Stored.Delete(); L.Take();
        P.First(); T += '/' + L.Take();
        exit(T + '/' + P.Info.IdF.Value());
    end;
    procedure FirstAfterFill(): Text
    var P: TestPage "TS Host";
    begin P.OpenEdit(); P.Fill.Invoke(); L.Take(); P.First(); exit(L.Take()); end;
    procedure FirstAfterFilterAndReads(): Text
    var P: TestPage "TS Host"; T: Text;
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Id, '1..3'); L.Take();
        T := P.Filter.GetFilter(Id) + P.IdF.Value();
        P.First();
        exit(T + ':' + L.Take());
    end;
    procedure SecondFilter(): Text
    var P: TestPage "TS Host"; T: Text;
    begin
        P.OpenEdit(); T := L.Take(); P.Fill.Invoke(); T += '/' + L.Take();
        P.GoToKey(3); T += '/' + L.Take();
        P.Filter.SetFilter(Id, '1..3'); T += '/' + L.Take();
        P.Filter.SetFilter(Id, '1..3');
        exit(T + '/' + L.Take());
    end;
    procedure NoSource(): Text
    var P: TestPage "TS No Source";
    begin P.OpenView(); P.Close(); exit('open'); end;
}
"#;

fn run(name: &str) -> String {
    al_testkit::text(al_testkit::run_in(SRC, "TS Test", name))
}

/// `SecondFilter` with the row trigger `trigger` on the host: what ran at the open, the fill, the GoToKey and each filter.
fn second_filter(trigger: &str) -> String {
    let source = SRC.replace("// ROW TRIGGERS", trigger);
    al_testkit::text(al_testkit::run_in(&source, "TS Test", "SecondFilter"))
}

#[test]
fn a_worksheet_that_opens_without_a_row_runs_its_factbox_once_on_the_blank_record() {
    assert_eq!(run("Open"), "P:0;");
}

#[test]
fn an_action_that_fills_the_empty_worksheet_runs_its_factbox_twice_on_the_first_row() {
    assert_eq!(run("Fill"), "P:1;P:1;");
}

#[test]
fn a_gotokey_from_the_first_row_runs_the_factbox_at_each_row_passed_and_at_the_row_found() {
    assert_eq!(run("Walk"), "P:2;P:3;");
}

/// Not measured: the walk that finds no row keeps the reads it had, none at the rows passed.
#[test]
fn a_gotokey_that_finds_no_row_runs_no_factbox_at_the_rows_passed() {
    assert_eq!(run("WalkMiss"), "false:");
}

#[test]
fn a_first_on_the_row_shown_runs_no_factbox_whatever_call_came_before() {
    assert_eq!(run("FirstAfterFill"), "");
    assert_eq!(run("FirstAfterFilterAndReads"), "1..31:");
}

/// `name` with `from` in the source replaced by `to`.
fn run_with(name: &str, from: &str, to: &str) -> String {
    assert!(SRC.contains(from), "{from}");
    al_testkit::text(al_testkit::run_in(&SRC.replace(from, to), "TS Test", name))
}

const FACTBOXES: &str = "area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; \"TS Info\") { SubPageLink = Id = field(Id); } }";
const CURRENT: &str = "trigger OnAfterGetCurrRecord() begin L.Add('C:' + Format(Rec.Id) + ';'); end;";

/// Corpus PR 2919 `Plain_Go3Go5`, `Plain_Go3Go1`, `Plain_Go3Go3`.
#[test]
fn a_gotokey_from_a_later_row_runs_the_factbox_from_the_first_row_of_the_view_on() {
    assert_eq!(run("WalkBack"), "P:1;P:2;");
    assert_eq!(run("WalkOn"), "P:1;P:2;P:3;P:4;");
    assert_eq!(run("WalkToTheSameRow"), "P:1;P:2;P:3;");
}

/// Corpus PR 2919 `CurrOwn_Go3Go5` and `Both_Go3Go5`: the walks of a list with OnAfterGetCurrRecord.
#[test]
fn a_gotokey_from_a_later_row_runs_the_factbox_at_each_row_beside_the_current_row_trigger_of_the_host() {
    let walk = "C:1;P:1;C:2;P:2;C:3;P:3;C:4;P:4;";
    assert_eq!(run_with("WalkOn", "// ROW TRIGGERS", CURRENT), walk);
    let both = format!("trigger OnAfterGetRecord() begin end; {CURRENT}");
    assert_eq!(run_with("WalkOn", "// ROW TRIGGERS", &both), walk);
}

/// The answer of every other page: BC reads nothing here (corpus PR 2919 `Plain_Go1`, not served).
#[test]
fn a_gotokey_to_the_first_row_that_the_page_shows_keeps_its_one_read() {
    assert_eq!(run("WalkFirstOnFirst"), "P:1;");
}

/// Corpus PR 2919 `PlainIns_Read`: the FactBox's table has no row for one of the rows stored, so the fill keeps its one read;
/// without a row on the first one, the part runs nothing, as on every page (BC: once, not served).
#[test]
fn an_action_that_stores_a_row_the_factbox_table_lacks_keeps_the_reads_it_had() {
    let stored = "Stored := Rec; Stored.Insert();";
    for (lacking, reads) in [(1, ""), (3, "P:1;")] {
        let to = format!("Stored := Rec; if I <> {lacking} then Stored.Insert();");
        assert_eq!(run_with("Fill", stored, &to), reads, "row {lacking}");
    }
}

/// Corpus PR 2919 `Plain_Go1` while the page shows row 1: the walk passes no row and serves nothing, so no assumption is
/// recorded. The part stands in the content area, where the open and the fill record none either.
#[test]
fn a_gotokey_to_the_first_row_that_the_page_shows_records_no_assumption() {
    let content = "area(Content) { repeater(R) { field(IdF; Rec.Id) { } } part(Info; \"TS Info\") { SubPageLink = Id = field(Id); } }";
    let records = |name: &str| {
        take_hits();
        run_with(name, FACTBOXES, content);
        take_hits().iter().any(|a| *a == Assumption::FilterStayParts)
    };
    assert!(records("WalkOn"));
    assert!(!records("WalkFirstOnFirst"));
}

/// Corpus PR 2919 `PlainDel_First`: the FactBox keeps the values it read.
#[test]
fn a_first_on_the_row_shown_keeps_a_factbox_row_that_was_deleted() {
    assert_eq!(run("FirstAfterDelete"), "1//1");
}

/// Corpus PR 2919 `Find_StayFirst`, `Const_StayFirst` and `Term_StayFirst`.
#[test]
fn a_first_on_the_row_shown_runs_no_factbox_on_each_measured_host_and_link() {
    let find = "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;";
    assert_eq!(run_with("FirstAfterFill", "// ROW TRIGGERS", find), "");
    let link = "SubPageLink = Id = field(Id)";
    for more in ["const(0)", "filter(0 .. 5)"] {
        let to = format!("{link}, \"Kind Filter\" = {more}");
        assert_eq!(run_with("FirstAfterFill", link, &to), "", "{more}");
    }
}

/// Corpus PR 2919 `CardC_Fill`: a part of the content area reads once at the fill.
#[test]
fn an_action_that_fills_the_worksheet_runs_a_part_of_the_content_area_once() {
    let content = "area(Content) { repeater(R) { field(IdF; Rec.Id) { } } part(Info; \"TS Info\") { SubPageLink = Id = field(Id); } }";
    assert_eq!(run_with("Fill", FACTBOXES, content), "P:1;");
    assert_eq!(run_with("WalkOn", FACTBOXES, content), "P:1;P:2;P:3;P:4;");
}

/// A link that passes a FlowFilter of the page is outside the served shape (corpus PR 2919 `Flow_StayNormal`: BC reads once).
#[test]
fn a_factbox_linked_by_a_flowfilter_keeps_its_reads() {
    let link = "SubPageLink = Id = field(Id)";
    let to = format!("{link}, \"Kind Filter\" = field(\"Kind Filter\")");
    assert_eq!(run_with("FirstAfterFill", link, &to), "P:1;");
}

/// Corpus PR 2919 "XA HXS Tests" `RowNone_NotOrder` (open, set1 and set2) and `CurrOwn_NotOrder` (set1 and set2). How many times
/// the host's own trigger runs before the first filter is another rule, so the test does not read it.
#[test]
fn a_second_filter_that_stays_on_the_row_runs_the_current_row_trigger_of_the_host_and_no_factbox() {
    assert_eq!(second_filter(""), "P:0;/P:1;P:1;/P:2;P:3;/P:1;/");
    let ran = second_filter(CURRENT);
    assert!(ran.ends_with("/C:1;P:1;/C:1;"), "{ran}");
}

/// The open asks for the page shape before it knows whether the page has a source table.
#[test]
fn a_worksheet_without_a_source_table_still_opens() {
    assert_eq!(run("NoSource"), "open");
}
