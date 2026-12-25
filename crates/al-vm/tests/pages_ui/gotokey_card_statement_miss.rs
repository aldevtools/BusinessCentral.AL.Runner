//! GoToKey and GoToRecord called as a statement for a key no row has. On a list page the row error is pinned
//! (corpus:"LT K12 Page Run Filters"/Y7412_Run0_StatementForm Y7412_Run0_StatementForm, pages/list-key-navigation/
//! corpus:"LT K12 GoTo Skipped Row"/Y7409_StatementForm_HiddenAndShownRow Y7409_StatementForm_HiddenAndShownRow). A Card without a repeater and
//! without page triggers raises it too (assumption card-statement-key-miss), whatever makes the key a miss. A Document page is refused.

use al_builtins::native::Signal;
use al_builtins::value::Value;

const SRC: &str = r#"
table 60 "RW Order" { fields { field(1; "No."; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 61 "RW Order Card" { PageType = Card; SourceTable = "RW Order"; layout { area(Content) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
page 62 "RW Order List" { PageType = List; SourceTable = "RW Order"; layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } } }
page 63 "RW Order Doc" { PageType = Document; SourceTable = "RW Order"; layout { area(Content) { group(G) { field("No."; Rec."No.") { } } } } }
codeunit 64 C
{
    local procedure Seed()
    var
        O: Record "RW Order";
    begin
        O.DeleteAll();
        O."No." := 'O1'; O.Insert();
        O."No." := 'O2'; O.Insert();
    end;

    procedure CardGoToKey(): Text
    var P: TestPage "RW Order Card";
    begin
        Seed(); P.OpenView();
        P.GoToKey('ZZ');
        exit(P."No.".Value());
    end;

    procedure CardGoToKeyLowercase(): Text
    var P: TestPage "RW Order Card";
    begin
        Seed(); P.OpenView();
        P.GoToKey('o2');
        exit(P."No.".Value());
    end;

    procedure CardGoToKeyWrongType(): Text
    var P: TestPage "RW Order Card";
    begin
        Seed(); P.OpenView();
        P.GoToKey(1);
        exit(P."No.".Value());
    end;

    procedure DocGoToKey(): Text
    var P: TestPage "RW Order Doc";
    begin
        Seed(); P.OpenView();
        P.GoToKey('ZZ');
        exit(P."No.".Value());
    end;

    procedure CardGoToRecord(): Text
    var P: TestPage "RW Order Card"; O: Record "RW Order";
    begin
        Seed(); P.OpenView();
        O."No." := 'ZZ';
        P.GoToRecord(O);
        exit(P."No.".Value());
    end;

    procedure ListGoToKey(): Text
    var P: TestPage "RW Order List";
    begin
        Seed(); P.OpenView();
        P.GoToKey('ZZ');
        exit(P."No.".Value());
    end;

    procedure CardGoToKeyResultUsed(): Text
    var P: TestPage "RW Order Card"; Found: Boolean;
    begin
        Seed(); P.OpenView();
        Found := P.GoToKey('ZZ');
        exit(Format(Found) + ' ' + P."No.".Value());
    end;
}
"#;

fn run(routine: &str) -> Result<Value, Signal> {
    al_testkit::run_in(SRC, "C", routine)
}

fn refused(routine: &str) {
    match run(routine) {
        Err(Signal::Unsupported(why)) => assert!(
            why.contains("as a statement")
                && why.contains("is not a card of the measured kind")
                && why.contains("not pinned"),
            "{routine}: {why}"
        ),
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

fn row_error(routine: &str) {
    assert_eq!(
        al_testkit::error_message(run(routine)),
        "The row does not exist on the TestPage.",
        "{routine}"
    );
}

#[test]
fn a_statement_miss_on_a_card_raises_the_row_error_and_on_a_document_page_is_refused() {
    row_error("CardGoToKey");
    row_error("CardGoToRecord");
    refused("DocGoToKey");
}

#[test]
fn a_statement_miss_by_a_lowercase_or_mistyped_key_on_a_card_raises_the_row_error() {
    row_error("CardGoToKeyLowercase");
    row_error("CardGoToKeyWrongType");
}

// corpus:"LT K12 Page Run Filters"/Y7412_Run0_StatementForm, corpus:"LT K12 GoTo Skipped Row"/Y7409_StatementForm_HiddenAndShownRow.
#[test]
fn a_statement_miss_on_a_list_raises_the_row_error() {
    assert_eq!(
        al_testkit::error_message(run("ListGoToKey")),
        "The row does not exist on the TestPage."
    );
}

// corpus:"W1 Nav Tests"/GoToKey_Card_WhichRowsAreRead GoToKey_Card_WhichRowsAreRead `goto_99_miss`.
#[test]
fn a_miss_on_a_card_whose_result_is_used_answers_no_and_stays() {
    assert_eq!(al_testkit::text(run("CardGoToKeyResultUsed")), "No O1");
}
