//! The flag of `forced-close-events` on a modal Card closed by its deleted row (`note_gone_rec`,
//! `pages/forced_close_events.rs`): a static `Page.RunModal` without a record, called as a statement, hands nothing back, so a
//! page without close code keeps a clean pass. With the return value used, the answer is main's Cancel no longer: flagged.

use al_builtins::assumptions::Assumption::ForcedCloseEvents as A;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50180 "FcF Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 50181 "FcF Delete"
{
    TableNo = "FcF Row";
    trigger OnRun() begin Rec.Delete(); end;
}
page 50182 "FcF Card"
{
    PageType = Card;
    SourceTable = "FcF Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
    actions { area(Processing) { action(Del) { RunObject = codeunit "FcF Delete"; } } }
}
codeunit 50183 "FcF Tests"
{
    Subtype = Test;

    local procedure OneRow()
    var R: Record "FcF Row";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
    end;

    [Test]
    [HandlerFunctions('DeleteHandler')]
    procedure Statement()
    begin
        OneRow();
        Page.RunModal(Page::"FcF Card");
    end;

    [Test]
    [HandlerFunctions('DeleteHandler')]
    procedure AnswerUsed()
    var A: Action;
    begin
        OneRow();
        A := Page.RunModal(Page::"FcF Card");
    end;

    [ModalPageHandler]
    procedure DeleteHandler(var P: TestPage "FcF Card")
    begin
        P.Del.Invoke();
    end;
}
"#;

const PART_SRC: &str = r#"
table 50184 "FcP Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
page 50185 "FcP Lines"
{
    PageType = ListPart;
    SourceTable = "FcP Row";
    layout { area(Content) { repeater(G) { field(Id; Rec.Id) { } } } }
}
page 50186 "FcP Card"
{
    PageType = Card;
    SourceTable = "FcP Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            part(Lines; "FcP Lines") { SubPageLink = Id = field(Id); }
        }
    }
    actions { area(Processing) { action(Del) { trigger OnAction() begin Rec.Delete(); end; } } }
}
codeunit 50187 "FcP Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('DeleteHandler')]
    procedure RowHandedBack()
    var
        R: Record "FcP Row";
        A: Action;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        R.Insert();
        R.Get(1);
        A := Page.RunModal(Page::"FcP Card", R);
        if R.Id <> 2 then
            Error('row %1', R.Id);
    end;

    [ModalPageHandler]
    procedure DeleteHandler(var P: TestPage "FcP Card")
    begin
        P.Del.Invoke();
    end;
}
"#;

/// No event is raised here, so only the hand-back of `hands_back_row_closed_on` can carry the id.
#[test]
fn a_row_handed_back_by_a_card_with_a_part_is_flagged_without_a_subscriber() {
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_alone_in(PART_SRC, "FcP Tests") {
        assert_eq!(outcome, Outcome::Pass, "{name}");
        assert!(marks.contains(&A), "{name}: {marks:?}");
    }
}

#[test]
fn a_static_run_modal_statement_hands_nothing_back_and_stays_unflagged() {
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_alone_in(SRC, "FcF Tests") {
        assert_eq!(outcome, Outcome::Pass, "{name}");
        assert_eq!(marks.contains(&A), name == "AnswerUsed", "{name}");
    }
}
