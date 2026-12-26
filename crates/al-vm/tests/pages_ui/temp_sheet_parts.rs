//! A Worksheet with InsertAllowed = false over a temporary table runs its FactBox each time the row it shows changes (corpus PR
//! 2870 "XA HXG Tests" `TestFilter_SetFilter_PartOpen*`, corpus PR 2669 "WGP Tests" `Cc_*`; assumption `filter-stay-parts`).

const SRC: &str = r#"
table 51520 "TS Line" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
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
    procedure NoSource(): Text
    var P: TestPage "TS No Source";
    begin P.OpenView(); P.Close(); exit('open'); end;
}
"#;

fn run(name: &str) -> String {
    al_testkit::text(al_testkit::run_in(SRC, "TS Test", name))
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

/// The open asks for the page shape before it knows whether the page has a source table.
#[test]
fn a_worksheet_without_a_source_table_still_opens() {
    assert_eq!(run("NoSource"), "open");
}
