//! What a part control's Editable and Enabled say about the fields and actions of its part (al-vm `pages/part_field_gate.rs`,
//! al-runner issue 10709, review rounds 1 to 4 of al-runner PR 10732): the pinned cells pass clean, the cells of corpus PRs
//! 2143, 2161 and 2166 pass flagged, the cells the host's state decides answer through al-vm `pages/part_host_state.rs`
//! (al-runner issue 10745), and every other cell answers as before.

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
page 51708 "PG Lines Locked"
{
    PageType = ListPart;
    SourceTable = "PG Line";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Info; Rec.Info) { } } } }
}
page 51702 "PG Pinned"
{
    PageType = Card;
    SourceTable = "PG Head";
    ApplicationArea = All;
    UsageCategory = None;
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
            group(E) { Enabled = false; part(EnG; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } }
            group(T) { Editable = true; part(Lit; "PG Lines") { SubPageLink = Head = field("No."); Editable = false; } part(EdT; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } }
        }
    }
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}
page 51705 "PG Sourceless"
{
    PageType = Card;
    layout { area(Content) { part(Ed; "PG Lines") { Editable = Flag; } part(Lit; "PG Lines") { Editable = false; } part(EdLocked; "PG Lines Locked") { Editable = Flag; } } }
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
page 51709 "PG Pinned Modify Off"
{
    PageType = Card;
    SourceTable = "PG Head";
    ApplicationArea = All;
    UsageCategory = None;
    ModifyAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } part(Ed; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } }
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}
page 51710 "PG Pinned Editable"
{
    PageType = Card;
    SourceTable = "PG Head";
    Editable = true;
    layout { area(Content) { field(No; Rec."No.") { } part(Ed; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } }
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}
page 51711 "PG Unlinked"
{
    PageType = Card;
    SourceTable = "PG Head";
    layout { area(Content) { field(No; Rec."No.") { } part(Ed; "PG Lines") { Editable = Flag; } part(En; "PG Lines") { Enabled = Flag; } } }
    actions { area(Processing) { action(Open) { trigger OnAction() begin Flag := true; end; } } }
    var Flag: Boolean;
}
page 51712 "PG Line Card"
{
    PageType = CardPart;
    SourceTable = "PG Line";
    layout { area(Content) { field(Info; Rec.Info) { } field(Code; Rec.Code) { Editable = false; } } }
}
page 51713 "PG Card Part Host"
{
    PageType = Card;
    SourceTable = "PG Head";
    layout { area(Content) { field(No; Rec."No.") { } part(Ed; "PG Line Card") { SubPageLink = Head = field("No."); Editable = Flag; } } }
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}

page 51714 "PG Grouped Locked"
{
    PageType = Card;
    SourceTable = "PG Head";
    layout { area(Content) { field(No; Rec."No.") { } group(G) { Editable = false; part(Ed; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } } }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}
page 51715 "PG Doc Grouped"
{
    PageType = Document;
    SourceTable = "PG Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            group(E) { Enabled = false; part(EnOff; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } }
            group(X) { Editable = not Flag; part(EdX; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } }
        }
    }
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}

page 51716 "PG Grouped Mixed"
{
    PageType = Card;
    SourceTable = "PG Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            group(M) { Editable = true; Enabled = false; part(Mix; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } }
            group(O) { Editable = true; group(I) { Enabled = false; part(Nest; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } }
            group(R) { Editable = false; Enabled = true; part(Rev; "PG Lines") { SubPageLink = Head = field("No."); Editable = Flag; } }
        }
    }
    trigger OnAfterGetRecord() begin Flag := Rec.Open; end;
    var Flag: Boolean;
}

page 51717 "PG Lines Own Lock"
{
    PageType = ListPart;
    SourceTable = "PG Line";
    layout { area(Content) { repeater(Rows) { field(Info; Rec.Info) { } } } }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
}
page 51718 "PG Step Fails"
{
    PageType = Card;
    SourceTable = "PG Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            field(Turn; TurnText) { trigger OnDrillDown() begin Flag := not Flag; end; }
            field(TurnFails; TurnText) { trigger OnDrillDown() begin Flag := not Flag; Error('Stop'); end; }
            part(Ed; "PG Lines Own Lock") { SubPageLink = Head = field("No."); Editable = Flag; }
        }
    }
    var Flag: Boolean; TurnText: Text[10];
}

codeunit 51707 T
{
    procedure OwnLockAfterStep(): Boolean
    var
        P: TestPage "PG Step Fails";
    begin
        Seed();
        P.OpenEdit();
        P.Turn.DrillDown();
        exit(P.Ed.Info.Editable());
    end;

    procedure OwnLockAfterFailedStep(): Boolean
    var
        P: TestPage "PG Step Fails";
    begin
        Seed();
        P.OpenEdit();
        asserterror P.TurnFails.DrillDown();
        exit(P.Ed.Info.Editable());
    end;

    local procedure Seed()
    var
        H: Record "PG Head";
        L: Record "PG Line";
    begin
        H."No." := 'H1'; H.Insert();
        H."No." := 'H2'; H.Open := true; H.Insert();
        H."No." := 'H3'; H.Open := true; H.Insert();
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

    procedure PinnedModifyOff(): Boolean
    var
        P: TestPage "PG Pinned Modify Off";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.Ed.Info.Editable());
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

    procedure PartActionUnmeasured(): Boolean
    var
        P: TestPage "PG Unlinked";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H1');
        P.Edit().Invoke();
        exit(P.En.Mark.Enabled());
    end;

    procedure GroupedFalse(): Boolean
    var
        P: TestPage "PG Grouped";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.Ed.Info.Editable());
    end;

    procedure GroupedTrue(): Boolean
    var
        P: TestPage "PG Grouped";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H2');
        exit(P.Ed.Info.Editable());
    end;

    procedure GroupedEnabledView(): Boolean
    var
        P: TestPage "PG Grouped";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H1');
        exit(P.Ed.Info.Enabled());
    end;

    procedure EnabledGroupEditableView(): Boolean
    var
        P: TestPage "PG Grouped";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H2');
        exit(P.EnG.Info.Editable());
    end;

    procedure GroupedEnabled(): Boolean
    var
        P: TestPage "PG Grouped";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.Ed.Info.Enabled());
    end;

    procedure GroupTrueLiteral(): Boolean
    var
        P: TestPage "PG Grouped";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H3');
        exit(P.Lit.Info.Editable());
    end;

    procedure GroupTrueThreeFlips(): Boolean
    var
        P: TestPage "PG Grouped";
        H: Record "PG Head";
    begin
        Seed();
        H.DeleteAll();
        P.OpenView();
        P.Edit().Invoke();
        exit(P.EdT.Info.Editable());
    end;

    procedure SourcelessEmptyLiteral(): Boolean
    var
        P: TestPage "PG Sourceless";
        L: Record "PG Line";
    begin
        Seed();
        L.DeleteAll();
        P.OpenEdit();
        exit(P.Lit.Info.Editable());
    end;

    procedure SourcelessEditThenView(): Boolean
    var
        P: TestPage "PG Sourceless";
    begin
        Seed();
        P.OpenEdit();
        P.View().Invoke();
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

    procedure EmptyCardPart(): Boolean
    var
        P: TestPage "PG Card Part Host";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H3');
        exit(P.Ed.Info.Editable());
    end;

    procedure EmptyCardPartFalse(): Boolean
    var
        P: TestPage "PG Card Part Host";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H3');
        exit(P.Ed.Code.Editable());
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

    procedure PinnedEditableEmptyPartViewThenEdit(): Boolean
    var
        P: TestPage "PG Pinned Editable";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H3');
        P.Edit().Invoke();
        exit(P.Ed.Info.Editable());
    end;

    procedure UnlinkedViewThenEdit(): Boolean
    var
        P: TestPage "PG Unlinked";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H1');
        P.Edit().Invoke();
        P.Open.Invoke();
        exit(P.Ed.Info.Editable());
    end;

    procedure UnlinkedViewThenEditFalse(): Boolean
    var
        P: TestPage "PG Unlinked";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H1');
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

    procedure SourcelessViewPartPageReadOnly(): Boolean
    var
        P: TestPage "PG Sourceless";
    begin
        Seed();
        P.OpenView();
        P.Open.Invoke();
        exit(P.EdLocked.Info.Editable());
    end;

    procedure SourceViewTrue(): Boolean
    var
        P: TestPage "PG Pinned";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H2');
        exit(P.Ed.Info.Editable());
    end;
    procedure GroupLockedByCode(): Boolean
    var
        P: TestPage "PG Grouped Locked";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.Ed.Info.Editable());
    end;

    procedure GroupFalseThreeFlips(): Boolean
    var
        P: TestPage "PG Grouped";
        H: Record "PG Head";
    begin
        Seed();
        H.DeleteAll();
        P.OpenView();
        P.Edit().Invoke();
        exit(P.Ed.Info.Editable());
    end;

    procedure GroupEnabledFalseAction(): Boolean
    var
        P: TestPage "PG Grouped";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.EnG.Mark.Enabled());
    end;

    procedure DocGroupEnabledFalseAction(): Boolean
    var
        P: TestPage "PG Doc Grouped";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.EnOff.Mark.Enabled());
    end;

    procedure DocGroupExpression(): Boolean
    var
        P: TestPage "PG Doc Grouped";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.EdX.Info.Editable());
    end;

    procedure UnlinkedHostOnNoRow(): Boolean
    var
        P: TestPage "PG Unlinked";
        H: Record "PG Head";
    begin
        Seed();
        H.DeleteAll();
        P.OpenEdit();
        exit(P.Ed.Info.Editable());
    end;

    procedure UnlinkedHostOnNoRowEmptyPart(): Boolean
    var
        P: TestPage "PG Unlinked";
        H: Record "PG Head";
        L: Record "PG Line";
    begin
        Seed();
        H.DeleteAll();
        L.DeleteAll();
        P.OpenEdit();
        exit(P.Ed.Info.Editable());
    end;
    procedure PartPastItsRows(): Boolean
    var
        P: TestPage "PG Pinned";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        P.Ed.New();
        exit(P.Ed.Info.Editable());
    end;
    procedure MixedGroupEnabled(): Boolean
    var
        P: TestPage "PG Grouped Mixed";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.Mix.Info.Enabled());
    end;

    procedure MixedGroupAction(): Boolean
    var
        P: TestPage "PG Grouped Mixed";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.Mix.Mark.Enabled());
    end;

    procedure NestedMixedGroupEnabled(): Boolean
    var
        P: TestPage "PG Grouped Mixed";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.Nest.Info.Enabled());
    end;

    procedure ReverseMixedGroupEditable(): Boolean
    var
        P: TestPage "PG Grouped Mixed";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.Rev.Info.Editable());
    end;

    procedure ReverseMixedGroupEditableTrue(): Boolean
    var
        P: TestPage "PG Grouped Mixed";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H2');
        exit(P.Rev.Info.Editable());
    end;
}
"#;

/// Runs `proc` of codeunit T: its answer, and the assumptions it took.
fn run_hits(proc: &str) -> (Result<Value, Signal>, Vec<Assumption>) {
    take_hits();
    let r = run_in(SRC, "T", proc);
    (r, take_hits())
}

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

fn answers(proc: &str, want: bool, flagged: bool) {
    let (r, f) = run(proc);
    assert!(matches!(r, Ok(Value::Boolean(b)) if b == want), "{proc}: {r:?}");
    assert_eq!(f, flagged, "{proc}: flagged");
}

// The pin's cells: the reporter's host (a Card with a source table, linked ListParts, OpenEdit, the pin's page properties),
// the variable alone in the property, set by OnAfterGetRecord from Rec (corpus:"LT BE Part Editable Tests"/PartEditableExpr_FlagFalse_ControlStates
// `H1-ed-editable` No, `H1-ed-enabled` Yes, `H1-en-editable` Yes, `H1-en-enabled` No;
// corpus:"LT BE Part Editable Tests"/PartEditableExpr_HostMoves_ControlStatesFollow `next-ed-editable` Yes). A field that
// says Editable = false itself stays No. No assumption.
#[test]
fn the_pinned_cells_pass_clean() {
    let (r, flagged) = run("Pinned");
    assert_eq!(al_testkit::text(r), "NoYesYesNoYesYesNo");
    assert!(!flagged);
}

// Review round 2, HIGH 4: a host with a page property the pin's host does not have (`ModifyAllowed = false`) is no pinned
// cell: flagged.
#[test]
fn a_host_with_other_page_properties_is_flagged() {
    answers("PinnedModifyOff", false, true);
}

// Review round 1, HIGH 1: another expression, the literal Editable = false beside an Enabled expression, or a variable another
// code sets is no pinned cell, also on the pinned layout. Corpus PR 2161 measures them (PartEditableMatrix.al
// `CardLnkLP_Validate` `EdNot`, `EdRec`, `EdLitEnVar`; `CardLnkLP_Action` `EdVar` `Y...` after OpenAll): flagged.
#[test]
fn other_expressions_and_setters_on_the_pinned_layout_are_flagged() {
    let (r, flagged) = run("PinnedLayoutOtherExpressions");
    assert_eq!(al_testkit::text(r), "YesNoNo");
    assert!(flagged);
    answers("PinnedLayoutActionSetter", true, true);
}

// Review round 1, HIGH 4: an action of the part reads Enabled() Yes behind a false Enabled expression (PartEditableMatrix.al,
// `Mark` Yes in every read): flagged. Review round 2, HIGH 3: on a flip no probe measures for its layout (the Edit action on a
// Card with an unlinked ListPart) it answers as before: a false Enabled expression is refused.
#[test]
fn an_action_of_the_part_answers_by_itself_where_measured() {
    answers("PartAction", true, true);
    refused("PartActionUnmeasured", "Enabled expression that is false (not pinned)");
}

// Review round 2, HIGH 1: the literal `Editable = false` alone, read with Editable(), is pinned on any part control
// (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`): No inside a group and on a part on no row, clean.
#[test]
fn the_literal_editable_false_answers_no_before_any_other_fact() {
    answers("GroupTrueLiteral", false, false);
    answers("SourcelessEmptyLiteral", false, false);
}

// A group of the host that says Editable = false: BC answers No for the part's fields, behind a part control that says No
// and behind one that says Yes (PartEditableMatrix.al `GrpEdOff_Action`; PartUnderGroupNeighbours.al `OffCtlTrue`, corpus PR
// 2207): the host's state answers first (assumption part-field-under-host-state). A group's Editable does not decide
// Enabled() (`GrpEdOff_Action` `.N..` with Flag false): the part control decides, flagged.
#[test]
fn a_host_group_that_says_false_answers_no() {
    for proc in ["GroupedFalse", "GroupedTrue"] {
        let (r, hits) = run_hits(proc);
        assert!(matches!(r, Ok(Value::Boolean(false))), "{proc}: {r:?}");
        assert!(hits.contains(&Assumption::PartFieldUnderHostState), "{proc}");
    }
    answers("GroupedEnabled", true, true);
    // Opened for view, a group that says false for the other property is measured only around a part control that says
    // Enabled = Flag, read with Enabled() (PartUnderGroupState.al Card_View `EdOffEnPart`, corpus PR 2163). Around an Editable
    // expression it answers as main does (review round 1 of PR 10769, HIGH 2): Enabled() under Editable = false refuses,
    // Editable() under Enabled = false reads the field's own answer, without the part-control assumption. Enabled() of a part
    // control's Editable expression under a group that says Editable = false, opened for view, reads Yes on BC (PR 2823,
    // PartLockAfterChanges.al PartState_Card_OpenView_HostNone_PartNone_ReadGroupReadFlagRead, `LEdEdFlag`).
    answers("GroupedEnabledView", true, true);
    answers("EnabledGroupEditableView", false, false);
}

// PartEditableFlips.al: on its hosts one flip and two flips at once are measured; the part control decides as without them.
// The View action on a Card without a source table (`CardNoSrcLP_Base_ViewAction` `EdVar` `N...`), a page that says
// Editable = false (`CardNoSrcLP_HostEdOff_Action` `EnVar` `.N..`), the Edit action on the pinned layout and on its host on no
// row (`CardLnkLP_Base_EditAction`, `CardLnkLP_Base_HostNoRowEdit`), a page that says Editable = true with the Edit action on
// a part on no row (review round 2, HIGH 2: `Editable = true` is no flip; `CardLnkLP_HostEdOn_EditAction`,
// `CardLnkLP_Base_EmptyPartEdit`): flagged.
#[test]
fn one_or_two_flips_on_the_flipped_hosts_are_served() {
    answers("SourcelessEditThenView", false, true);
    answers("SourcelessLocked", false, true);
    answers("PinnedViewThenEdit", false, true);
    answers("PinnedHostOnNoRow", false, true);
    answers("PinnedHostOnNoRowViewThenEdit", false, true);
    answers("PinnedEditableEmptyPartViewThenEdit", true, true);
}

// Review round 2, HIGH 1: a flip no probe measures for its layout answers as before this change: a true expression is taken
// as no property (assumption part-field-under-true-part-expression), a false one is refused. The Edit action on a Card with
// an unlinked ListPart; three flips at once (a group that says Editable = true, the Edit action, a host on no row).
#[test]
fn unmeasured_flips_answer_as_before() {
    let (r, hits) = run_hits("UnlinkedViewThenEdit");
    assert!(matches!(r, Ok(Value::Boolean(true))), "{r:?}");
    assert!(hits.contains(&Assumption::PartFieldUnderTruePartExpression));
    assert!(!hits.contains(&Assumption::PartFieldUnderPartControlProperty));
    refused(
        "UnlinkedViewThenEditFalse",
        "Editable expression that is false (not pinned)",
    );
    refused("GroupTrueThreeFlips", "Editable expression that is false (not pinned)");
    // A page without a source table has no Edit action on BC (PartEditableFlips.al, header): no cell, as before.
    refused(
        "SourcelessViewThenEdit",
        "Editable expression that is false (not pinned)",
    );
}

// PartEditableFlips.al `CardLnkCP_Base_EmptyPart`: every field of a CardPart that shows no row reads Editable() No, also
// behind a part control that says Yes: the host's state answers first (CardPartNoRowNeighbours.al, corpus PR 2206; assumption
// part-field-under-host-state).
#[test]
fn an_empty_card_part_reads_no() {
    for proc in ["EmptyCardPart", "EmptyCardPartFalse"] {
        let (r, hits) = run_hits(proc);
        assert!(matches!(r, Ok(Value::Boolean(false))), "{proc}: {r:?}");
        assert!(hits.contains(&Assumption::PartFieldUnderHostState), "{proc}");
    }
}

// Review round 1, HIGH 6: on a page without a source table opened for view, a true Editable leaves the field's own answer,
// Yes on BC (PartEditableMatrix.al `CardNoSrcLP_ViewOnOpen` `EdVar` `Y...`): the field reads as with the part opened for edit
// (PartFieldOpenViewNeighbours.al Card_OpenView, corpus PR 2205; assumption part-field-under-host-state). A field that says
// Editable = false itself reads No there (`..N` in the same cell), its own answer: flagged. Review round 2, HIGH 1: a field
// read-only through its part page reads No, its own answer in edit mode too (PartFieldOpenViewNeighbours.al `Locked NYNN`). On
// a host with a source table every part field reads No in view mode (`CardLnkLP_ViewOnOpen` `EdVar` `N...`), its own answer
// here too: flagged.
#[test]
fn open_view_on_a_page_without_a_source_table_reads_the_fields_as_for_edit() {
    let (r, hits) = run_hits("SourcelessViewTrue");
    assert!(matches!(r, Ok(Value::Boolean(true))), "{r:?}");
    assert!(hits.contains(&Assumption::PartFieldUnderHostState));
    answers("SourcelessViewOwnReadOnly", false, true);
    let (r, hits) = run_hits("SourcelessViewPartPageReadOnly");
    assert!(matches!(r, Ok(Value::Boolean(false))), "{r:?}");
    assert!(hits.contains(&Assumption::PartFieldUnderHostState));
    answers("SourceViewTrue", false, true);
}

// Review round 3, HIGH 1: a group of the host that says false is a flip of its own, measured on the pinned layout opened for
// edit with no other flip (PartEditableMatrix.al `GrpEdOff_Action`), and on a host that ran CurrPage.Editable(false): No (PR
// 2823, PartLockAfterChanges.al PartState_Card_OpenEdit_HostOpen_PartNone_ReadGroupReadFlagRead, `LEdEdFlag`). With three
// flips the cell is unmeasured and answers as before: a false expression is refused.
#[test]
fn a_host_group_that_says_false_with_other_flips_is_served_where_measured() {
    answers("GroupLockedByCode", false, true);
    refused("GroupFalseThreeFlips", "Editable expression that is false (not pinned)");
}

// Review round 3, HIGH 2: an action of the part under a group that says Enabled = false reads Enabled() Yes on the pinned
// layout (PartEditableMatrix.al `GrpEnOff_Action` `....Y`): flagged. On a Document no probe measures that group for an
// action: as before (a false Editable expression is refused). A field on a Document under a group whose Editable is an
// expression reads No (PR 2823, PartLockAfterChanges.al
// PartState_Document_OpenEdit_HostNone_PartNone_ReadGroupReadFlagRead, `GEdEdFlag`).
#[test]
fn a_host_group_is_served_only_where_its_form_and_value_are_measured() {
    answers("GroupEnabledFalseAction", true, true);
    refused(
        "DocGroupEnabledFalseAction",
        "Editable expression that is false (not pinned)",
    );
    answers("DocGroupExpression", false, true);
}

// Review round 3, HIGH 3: an unlinked ListPart shows its own table, so a host on no row says nothing of the part's rows. With
// rows in the part's table the host on no row is the measured cell (PartEditableMatrix.al `Unlinked_HostOnNoRow`, whose
// `Seed` keeps the lines): flagged. With none it is a second flip no probe measures on that layout: as before, refused.
#[test]
fn an_unlinked_part_on_a_host_on_no_row_counts_its_own_rows() {
    answers("UnlinkedHostOnNoRow", false, true);
    refused(
        "UnlinkedHostOnNoRowEmptyPart",
        "Editable expression that is false (not pinned)",
    );
}

// An empty ListPart opened for edit shows only its blank new line: that is the part on no row PartEditableFlips.al measures
// (`CardLnkLP_Base_EmptyPart`). A cursor on the blank line past rows the part shows reads the same: No (PR 2823,
// PartLockAfterChanges.al PartState_Card_OpenEdit_HostNone_PartNone_PartsNewRead_EdFlag).
#[test]
fn a_part_past_its_rows_reads_no() {
    answers("PartPastItsRows", false, true);
}

// Review round 4, HIGH 1: a group that says a literal true beside a literal false, on the same group or on a group around it.
// For a field, the false group decides the property it says, through a true group around or inside it, and the other
// property's true changes nothing (PartUnderGroupNeighbours.al `OffInnerOn`, `OnOuterOff`, `EnOff`, corpus PR 2207): No,
// whatever the part control's expression (assumption part-field-under-host-state). An action of the part keeps its path: two
// flips, as before, a false part control expression refused.
#[test]
fn a_false_group_beside_a_true_one_decides_the_fields() {
    for proc in [
        "MixedGroupEnabled",
        "NestedMixedGroupEnabled",
        "ReverseMixedGroupEditable",
        "ReverseMixedGroupEditableTrue",
    ] {
        let (r, hits) = run_hits(proc);
        assert!(matches!(r, Ok(Value::Boolean(false))), "{proc}: {r:?}");
        assert!(hits.contains(&Assumption::PartFieldUnderHostState), "{proc}");
    }
    refused(
        "MixedGroupAction",
        "Enabled() of a field on a part whose control has an Editable expression that is false",
    );
}

// A drill-down of the host turns Flag, and the part's own lock is gone: Yes (corpus PR 2823, PartLockAfterHostSteps.al
// PartStep_Card_Drill1_Off, second word). One whose trigger then raises an error puts the part out of the rule: No, as before the
// rule and as on BC, which puts Flag back (al-runner issue 11916).
#[test]
fn a_host_step_that_raised_an_error_leaves_the_own_lock() {
    answers("OwnLockAfterStep", true, true);
    let (r, f) = run("OwnLockAfterFailedStep");
    assert!(matches!(r, Ok(Value::Boolean(false))), "{r:?}");
    assert!(!f, "the part rule answered");
}
