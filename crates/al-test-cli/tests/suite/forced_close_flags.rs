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

#[test]
fn a_static_run_modal_statement_hands_nothing_back_and_stays_unflagged() {
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_alone_in(SRC, "FcF Tests") {
        assert_eq!(outcome, Outcome::Pass, "{name}");
        assert_eq!(marks.contains(&A), name == "AnswerUsed", "{name}");
    }
}
