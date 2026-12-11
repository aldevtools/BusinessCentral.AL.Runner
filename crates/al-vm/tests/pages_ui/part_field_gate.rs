//! What a part control's Editable and Enabled say about the fields and actions of its part (al-vm `pages/part_field_gate.rs`,
//! al-runner issue 10709, review round 1 of al-runner PR 10732): the pinned cells pass clean, the cells of corpus PRs 2143
//! and 2161 pass flagged, and what no probe measures is refused.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::run_in;

const SRC: &str = r#"
table 51700 "PG Head" { fields { field(1; "No."; Code[20]) { } field(2; Open; Boolean) { } } keys { key(PK; "No.") { } } }
table 51701 "PG Line"
{
    fields { field(1; Head; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Info; Text[30]) { } field(4; Code; Code[10]) { } }
    keys { key(PK; Head, "Line No.") { } }
}
page 51701 "PG Lines"
{
    PageType = ListPart;
    SourceTable = "PG Line";
    layout { area(Content) { repeater(Rows) { field(Info; Rec.Info) { } field(Code; Rec.Code) { Editable = false; } } } }
    actions { area(Processing) { action(Mark) { trigger OnAction() begin end; } } }
}
page 51702 "PG Pinned"
{
    PageType = Card;
    SourceTable = "PG Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            part(Ed; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; }
            part(En; "PG Lines") { SubPageLink = Head = field("No."); Enabled = Flag; }
            part(EdNot; "PG Lines") { SubPageLink = Head = field("No."); Editable = not Flag; }
            part(EdRec; "PG Lines") { SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(LitEn; "PG Lines") { SubPageLink = Head = field("No."); Editable = false; Enabled = Flag; }
        }
    }
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}
page 51703 "PG Pinned Action"
{
    PageType = Card;
    SourceTable = "PG Head";
    layout { area(Content) { field(No; Rec."No.") { } part(Ed; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } }
    actions { area(Processing) { action(Open) { trigger OnAction() begin Flag := true; end; } } }
    var Flag: Boolean;
}
page 51704 "PG Grouped"
{
    PageType = Card;
    SourceTable = "PG Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            group(G) { Editable = false; part(Ed; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } }
        }
    }
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}
page 51705 "PG Sourceless"
{
    PageType = Card;
    layout { area(Content) { part(Ed; "PG Lines") { Editable = Flag; } } }
    actions { area(Processing) { action(Open) { trigger OnAction() begin Flag := true; end; } } }
    var Flag: Boolean;
}
page 51706 "PG Sourceless Locked"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { part(En; "PG Lines") { Enabled = Flag; } } }
    var Flag: Boolean;
}

codeunit 51707 T
{
    local procedure Seed()
    var
        H: Record "PG Head";
        L: Record "PG Line";
    begin
        H."No." := 'H1'; H.Insert();
        H."No." := 'H2'; H.Open := true; H.Insert();
        L.Head := 'H1'; L."Line No." := 1; L.Insert();
        L.Head := 'H2'; L."Line No." := 1; L.Insert();
    end;

    procedure Pinned(): Text
    var
        P: TestPage "PG Pinned";
        R: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        R := Format(P.Ed.Info.Editable()) + Format(P.Ed.Info.Enabled()) + Format(P.En.Info.Editable()) + Format(P.En.Info.Enabled());
        P.GoToKey('H2');
        exit(R + Format(P.Ed.Info.Editable()) + Format(P.En.Info.Enabled()) + Format(P.Ed.Code.Editable()));
    end;

    procedure PinnedLayoutOtherExpressions(): Text
    var
        P: TestPage "PG Pinned";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(Format(P.EdNot.Info.Editable()) + Format(P.EdRec.Info.Editable()) + Format(P.LitEn.Info.Editable()));
    end;

    procedure PinnedLayoutActionSetter(): Boolean
    var
        P: TestPage "PG Pinned Action";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        P.Open.Invoke();
        exit(P.Ed.Info.Editable());
    end;

    procedure PartAction(): Boolean
    var
        P: TestPage "PG Pinned";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.En.Mark.Enabled());
    end;

    procedure Grouped(): Boolean
    var
        P: TestPage "PG Grouped";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H2');
        exit(P.Ed.Info.Editable());
    end;

    procedure SourcelessViewThenEdit(): Boolean
    var
        P: TestPage "PG Sourceless";
    begin
        Seed();
        P.OpenView();
        P.Edit().Invoke();
        exit(P.Ed.Info.Editable());
    end;

    procedure SourcelessLocked(): Boolean
    var
        P: TestPage "PG Sourceless Locked";
    begin
        Seed();
        P.OpenEdit();
        exit(P.En.Info.Enabled());
    end;

    procedure PinnedViewThenEdit(): Boolean
    var
        P: TestPage "PG Pinned";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H1');
        P.Edit().Invoke();
        exit(P.Ed.Info.Editable());
    end;

    procedure PinnedHostOnNoRow(): Boolean
    var
        P: TestPage "PG Pinned";
    begin
        P.OpenEdit();
        exit(P.Ed.Info.Editable());
    end;

    procedure PinnedHostOnNoRowViewThenEdit(): Boolean
    var
        P: TestPage "PG Pinned";
    begin
        P.OpenView();
        P.Edit().Invoke();
        exit(P.Ed.Info.Editable());
    end;

    procedure SourcelessViewTrue(): Boolean
    var
        P: TestPage "PG Sourceless";
    begin
        Seed();
        P.OpenView();
        P.Open.Invoke();
        exit(P.Ed.Info.Editable());
    end;

    procedure SourcelessViewOwnReadOnly(): Boolean
    var
        P: TestPage "PG Sourceless";
    begin
        Seed();
        P.OpenView();
        P.Open.Invoke();
        exit(P.Ed.Code.Editable());
    end;

    procedure SourceViewTrue(): Boolean
    var
        P: TestPage "PG Pinned";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H2');
        exit(P.Ed.Info.Editable());
    end;
}
"#;

/// Runs `proc` of codeunit T: its answer, and whether it took assumption part-field-under-part-control-property.
fn run(proc: &str) -> (Result<Value, Signal>, bool) {
    take_hits();
    let r = run_in(SRC, "T", proc);
    (r, take_hits().contains(&Assumption::PartFieldUnderPartControlProperty))
}

fn refused(proc: &str, why: &str) {
    let (r, _) = run(proc);
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains(why)),
        "{proc}: {r:?}"
    );
}

// The pin's cells: the reporter's host (a Card with a source table, linked ListParts, OpenEdit), the variable alone in the
// property, set by OnAfterGetRecord from Rec (corpus:"LT BE Part Editable Tests"/PartEditableExpr_FlagFalse_ControlStates
// `H1-ed-editable` No, `H1-ed-enabled` Yes, `H1-en-editable` Yes, `H1-en-enabled` No;
// corpus:"LT BE Part Editable Tests"/PartEditableExpr_HostMoves_ControlStatesFollow `next-ed-editable` Yes). A field that
// says Editable = false itself stays No. No assumption.
#[test]
fn the_pinned_cells_pass_clean() {
    let (r, flagged) = run("Pinned");
    assert_eq!(al_testkit::text(r), "NoYesYesNoYesYesNo");
    assert!(!flagged);
}

// Review round 1, HIGH 1: another expression, the literal Editable = false beside an Enabled expression, or a variable another
// code sets is no pinned cell, also on the pinned layout. Corpus PR 2161 measures them (PartEditableMatrix.al
// `CardLnkLP_Validate` `EdNot`, `EdRec`, `EdLitEnVar`; `CardLnkLP_Action` `EdVar` `Y...` after OpenAll): flagged.
#[test]
fn other_expressions_and_setters_on_the_pinned_layout_are_flagged() {
    let (r, flagged) = run("PinnedLayoutOtherExpressions");
    assert_eq!(al_testkit::text(r), "YesNoNo");
    assert!(flagged);
    let (r, flagged) = run("PinnedLayoutActionSetter");
    assert!(matches!(r, Ok(Value::Boolean(true))), "{r:?}");
    assert!(flagged);
}

// Review round 1, HIGH 4: an action of the part reads Enabled() Yes behind a false Enabled expression (PartEditableMatrix.al,
// `Mark` Yes in every read): flagged.
#[test]
fn an_action_of_the_part_answers_by_itself() {
    let (r, flagged) = run("PartAction");
    assert!(matches!(r, Ok(Value::Boolean(true))), "{r:?}");
    assert!(flagged);
}

// Review round 1, HIGH 5: a group that says Editable above the part control (BC applies it too, PartEditableMatrix.al
// `GrpEdOff_Action`), the Edit action and a page that says Editable off the pinned layout: refused.
#[test]
fn unmeasured_containers_and_flips_are_refused() {
    refused("Grouped", "inside a group");
    refused("SourcelessViewThenEdit", "after the Edit or View action");
    refused("SourcelessLocked", "on a page that says Editable");
}

// Review round 1, HIGH 3 and 5: one flip on the pinned layout is measured (PartEditableMatrix.al `Pinned_OpenViewThenEdit`,
// `Pinned_HostOnNoRow` EdVar `N...`): flagged. Two at once are not: refused.
#[test]
fn one_flip_on_the_pinned_layout_is_served_two_are_refused() {
    for proc in ["PinnedViewThenEdit", "PinnedHostOnNoRow"] {
        let (r, flagged) = run(proc);
        assert!(matches!(r, Ok(Value::Boolean(false))), "{proc}: {r:?}");
        assert!(flagged, "{proc}");
    }
    refused(
        "PinnedHostOnNoRowViewThenEdit",
        "after the Edit or View action, on a host that shows no row",
    );
}

// Review round 1, HIGH 6: on a page without a source table opened for view, a true Editable leaves the field's own answer,
// Yes on BC (PartEditableMatrix.al `CardNoSrcLP_ViewOnOpen` `EdVar` `Y...`) and No here: refused. A field that says
// Editable = false itself reads No there (`..N` in the same cell), its own answer. On a host with a source table every part
// field reads No in view mode (`CardLnkLP_ViewOnOpen` `EdVar` `N...`), its own answer here too: flagged.
#[test]
fn open_view_refuses_only_the_reads_whose_own_answer_differs() {
    refused("SourcelessViewTrue", "without a source table opened for view");
    let (r, flagged) = run("SourcelessViewOwnReadOnly");
    assert!(matches!(r, Ok(Value::Boolean(false))), "{r:?}");
    assert!(flagged);
    let (r, flagged) = run("SourceViewTrue");
    assert!(matches!(r, Ok(Value::Boolean(false))), "{r:?}");
    assert!(flagged);
}
