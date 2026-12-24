//! What the host's state says about Editable() and Enabled() of a field of a part, whatever the part control's own properties
//! say (al-vm `pages/part_host_state.rs`, al-runner issues 10734, 10737 and 10744, combined into 10745): a group of the host,
//! a CardPart that shows no row, a host without a source table opened with OpenView. The measured cells pass flagged with
//! assumption part-field-under-host-state; every other host, route, part or area answers as before, unflagged.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::value::Value;
use al_testkit::run_in;

const SRC: &str = r#"
table 51750 "PH Head" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { } } }
table 51751 "PH Line"
{
    fields { field(1; "No."; Code[20]) { } field(2; Head; Code[20]) { } field(3; Quantity; Decimal) { } }
    keys { key(PK; "No.") { } }
}
page 51751 "PH Lines"
{
    PageType = ListPart;
    SourceTable = "PH Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Quantity; Rec.Quantity) { }
                field(NoteField; Note) { }
                field(QtyTrue; Rec.Quantity) { Editable = true; Enabled = true; }
            }
        }
    }
    actions { area(Processing) { action(Mark) { trigger OnAction() begin end; } } }
    var Note: Text[30];
}
page 51752 "PH Line Card"
{
    PageType = CardPart;
    SourceTable = "PH Line";
    layout { area(Content) { field(Quantity; Rec.Quantity) { } field(NoteField; Note) { } field(QtyTrue; Rec.Quantity) { Editable = true; } } }
    var Note: Text[30];
}
page 51753 "PH Card"
{
    PageType = Card;
    SourceTable = "PH Head";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            part(Plain; "PH Lines") { SubPageLink = Head = field("No."); }
            group(GrpOff) { Editable = false; part(Off; "PH Lines") { SubPageLink = Head = field("No."); } }
            group(GrpEnOff) { Enabled = false; part(EnOff; "PH Lines") { SubPageLink = Head = field("No."); } }
            group(GrpOuter) { Editable = false; group(GrpInner) { Editable = true; part(OffInnerOn; "PH Lines") { SubPageLink = Head = field("No."); } } }
            group(GrpCtl) { Editable = false; part(OffCtlTrue; "PH Lines") { SubPageLink = Head = field("No."); Editable = true; } }
            group(GrpCardView) { Editable = false; part(OffCardView; "PH Line Card") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(<> 99)); } }
            group(GrpFlag) { Editable = Flag; part(FlagOff; "PH Lines") { SubPageLink = Head = field("No."); } }
            part(CardP; "PH Line Card") { SubPageLink = Head = field("No."); }
        }
        area(FactBoxes) { part(FactBox; "PH Line Card") { SubPageLink = Head = field("No."); } }
    }
    trigger OnAfterGetRecord() begin Flag := false; end;
    var Flag: Boolean;
}
page 51754 "PH Card Locked"
{
    PageType = Card;
    SourceTable = "PH Head";
    layout { area(Content) { field(No; Rec."No.") { } group(GrpOff) { Editable = false; part(Off; "PH Lines") { SubPageLink = Head = field("No."); } } part(CardP; "PH Line Card") { SubPageLink = Head = field("No."); } } }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
}
page 51769 "PH Off Cross"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { part(ConstTrue; "PH Lines") { SubPageLink = Head = const('H1'); Editable = true; } part(CardEn; "PH Line Card") { Enabled = true; } } }
}
page 51768 "PH Off Plus"
{
    PageType = ListPlus;
    Editable = false;
    layout { area(Content) { part(Lines; "PH Lines") { } } }
}
page 51767 "PH Off Lines"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { part(LinesTrue; "PH Lines") { Editable = true; } } }
}
page 51766 "PH NoSrc EnOff"
{
    PageType = Card;
    layout { area(Content) { group(G) { Enabled = false; part(L; "PH Lines") { Enabled = Flag; } } } }
    var Flag: Boolean;
}
page 51756 "PH NoSrc"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(HostNote; Note) { }
            part(Lines; "PH Lines") { }
            part(CardP; "PH Line Card") { }
            group(GrpOff)
            {
                Editable = false;
                part(OffConst; "PH Lines") { SubPageLink = Head = const('H1'); }
                part(OffEdExpr; "PH Lines") { Editable = Flag; }
            }
        }
    }
    trigger OnOpenPage() begin Flag := true; end;
    var
        Note: Text[30];
        Flag: Boolean;
}
page 51757 "PH NoSrc Locked"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { part(Lines; "PH Lines") { } } }
}
page 51760 "PH Src Locked"
{
    PageType = Card;
    SourceTable = "PH Head";
    Editable = false;
    layout { area(Content) { field(No; Rec."No.") { } part(Lines; "PH Lines") { SubPageLink = Head = field("No."); } } }
}
page 51758 "PH NoSrc List"
{
    PageType = List;
    layout { area(Content) { part(Lines; "PH Lines") { } } }
}
codeunit 51759 T
{
    local procedure Seed()
    var
        H: Record "PH Head";
        L: Record "PH Line";
    begin
        H.DeleteAll(); L.DeleteAll();
        H."No." := 'H1'; H.Insert();
        H."No." := 'H2'; H.Insert();
        L."No." := 'L1'; L.Head := 'H1'; L.Quantity := 8; L.Insert();
    end;

    local procedure B(Value: Boolean): Text
    begin
        if Value then exit('Y');
        exit('N');
    end;

    procedure GroupOff(): Text
    var
        P: TestPage "PH Card";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(B(P.Plain.Quantity.Editable()) + B(P.Off.Quantity.Editable()) + B(P.Off.NoteField.Editable()) +
            B(P.Off.QtyTrue.Editable()) + B(P.Off.Quantity.Enabled()) + B(P.OffInnerOn.Quantity.Editable()) +
            B(P.OffCtlTrue.Quantity.Editable()) + B(P.FlagOff.Quantity.Editable()));
    end;

    procedure GroupEnabledOff(): Text
    var
        P: TestPage "PH Card";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(B(P.EnOff.Quantity.Enabled()) + B(P.EnOff.QtyTrue.Enabled()) + B(P.EnOff.Quantity.Editable()) +
            B(P.EnOff.Mark.Enabled()));
    end;

    procedure GroupOffNoRow(): Text
    var
        P: TestPage "PH Card";
        L: Record "PH Line";
    begin
        Seed();
        L.DeleteAll();
        P.OpenNew();
        exit(B(P.Off.Quantity.Editable()) + B(P.Off.NoteField.Editable()));
    end;

    procedure GroupOffLocked(): Boolean
    var
        P: TestPage "PH Card Locked";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H1');
        exit(P.Off.NoteField.Editable());
    end;

    procedure EmptyCardPart(): Text
    var
        P: TestPage "PH Card";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H2');
        exit(B(P.CardP.Quantity.Editable()) + B(P.CardP.QtyTrue.Editable()) + B(P.CardP.NoteField.Editable()) +
            B(P.CardP.Quantity.Enabled()) + B(P.Plain.Quantity.Editable()));
    end;

    procedure CardPartWithRow(): Boolean
    var
        P: TestPage "PH Card";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        exit(P.CardP.Quantity.Editable());
    end;

    procedure EmptyFactBox(): Boolean
    var
        P: TestPage "PH Card";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H2');
        exit(P.FactBox.Quantity.Editable());
    end;

    procedure EmptyCardPartLocked(): Boolean
    var
        P: TestPage "PH Card Locked";
    begin
        Seed();
        P.OpenNew();
        exit(P.CardP.NoteField.Editable());
    end;

    procedure SourcelessView(): Text
    var
        P: TestPage "PH NoSrc";
    begin
        Seed();
        P.OpenView();
        exit(B(P.Lines.Quantity.Editable()) + B(P.Lines.NoteField.Editable()) + B(P.Lines.QtyTrue.Editable()) +
            B(P.Lines.Editable()) + B(P.CardP.Quantity.Editable()) + B(P.HostNote.Editable()));
    end;

    procedure SourceView(): Text
    var
        P: TestPage "PH Card";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H1');
        exit(B(P.Plain.Quantity.Editable()) + B(P.Plain.NoteField.Editable()));
    end;

    procedure SourcelessLockedView(): Text
    var
        P: TestPage "PH NoSrc Locked";
    begin
        Seed();
        P.OpenView();
        exit(B(P.Lines.Quantity.Editable()) + B(P.Lines.NoteField.Editable()));
    end;

    procedure SourceLockedView(): Boolean
    var
        P: TestPage "PH Src Locked";
    begin
        Seed();
        P.OpenView(); P.GoToKey('H1');
        exit(P.Lines.NoteField.Editable());
    end;

    procedure TrappedRunGroupOff(): Boolean
    var
        CardPage: Page "PH Card";
        P: TestPage "PH Card";
    begin
        Seed();
        P.Trap();
        CardPage.Run();
        exit(P.Off.NoteField.Editable());
    end;

    procedure SourcelessListView(): Boolean
    var
        P: TestPage "PH NoSrc List";
    begin
        Seed();
        P.OpenView();
        exit(P.Lines.Quantity.Editable());
    end;

    procedure SourcelessViewGroupConst(): Boolean
    var
        P: TestPage "PH NoSrc";
    begin
        Seed();
        P.OpenView();
        exit(P.OffConst.Quantity.Editable());
    end;

    procedure SourcelessViewGroupExpr(): Boolean
    var
        P: TestPage "PH NoSrc";
    begin
        Seed();
        P.OpenView();
        exit(P.OffEdExpr.Quantity.Editable());
    end;

    procedure OffCrossConst(): Boolean
    var
        P: TestPage "PH Off Cross";
    begin
        Seed();
        P.OpenEdit();
        exit(P.ConstTrue.Quantity.Editable());
    end;

    procedure OffCrossCardEnabled(): Boolean
    var
        P: TestPage "PH Off Cross";
    begin
        Seed();
        P.OpenEdit();
        exit(P.CardEn.Quantity.Editable());
    end;

    procedure OffPlusNoRow(): Boolean
    var
        Line: Record "PH Line";
        P: TestPage "PH Off Plus";
    begin
        Seed();
        Line.DeleteAll();
        P.OpenEdit();
        exit(P.Lines.NoteField.Editable());
    end;

    procedure OffLinesNoRowVar(): Boolean
    var
        Line: Record "PH Line";
        P: TestPage "PH Off Lines";
    begin
        Seed();
        Line.DeleteAll();
        P.OpenEdit();
        exit(P.LinesTrue.NoteField.Editable());
    end;

    procedure GroupFalseExpression(): Boolean
    var
        P: TestPage "PH NoSrc EnOff";
    begin
        Seed();
        P.OpenEdit();
        exit(P.L.Quantity.Enabled());
    end;

    procedure EmptyCardPartGroupSubPageView(): Boolean
    var
        P: TestPage "PH Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H2');
        exit(P.OffCardView.Quantity.Editable());
    end;
}
"#;

/// Runs `proc` of codeunit T: its answer as text, and whether it took assumption part-field-under-host-state.
fn run(proc: &str) -> (String, bool) {
    take_hits();
    let r = run_in(SRC, "T", proc);
    let flagged = take_hits().contains(&Assumption::PartFieldUnderHostState);
    let text = match r {
        Ok(Value::Boolean(b)) => if b { "Y" } else { "N" }.to_string(),
        other => al_testkit::text(other),
    };
    (text, flagged)
}

fn answers(proc: &str, want: &str, flagged: bool) {
    assert_eq!(run(proc), (want.to_string(), flagged), "{proc}");
}

// A group of the host that says Editable = false makes every field of a part inside it read Editable() No: a field of the
// record, a page variable, a field with its own Editable = true, through a group that says true inside it, behind a part
// control that says Editable = true, and a group whose Editable is an expression that is false (PartUnderGroupNeighbours.al
// Card_Edit `Off NYNNNYYYY`, `OffInnerOn`, `OffCtlTrue`, corpus PR 2207; PartUnderGroupState.al `Editable = Flag`, corpus PR
// 2163). Its Enabled() and a part outside the group answer by themselves.
#[test]
fn a_host_group_that_says_editable_false_makes_the_fields_read_no() {
    answers("GroupOff", "YNNNYNNN", true);
}

// Enabled = false does the same for Enabled(), a field with its own Enabled = true too, and leaves Editable() and Enabled()
// of the part's action as they were (Card_Edit `EnOff YNNYYNYYN`).
#[test]
fn a_host_group_that_says_enabled_false_makes_the_fields_read_disabled() {
    answers("GroupEnabledOff", "NNYY", true);
}

// The host opened with OpenNew, its parts on no row (Card_OpenNew `Off NYNNNYYYY`), and run by a trapped Page variable
// (PartFieldOpenViewNeighbours.al Card_PageRun `GrpOff NYNNNY`, corpus PR 2205).
#[test]
fn a_host_group_reads_no_on_every_measured_route_and_row() {
    answers("GroupOffNoRow", "NN", true);
    answers("TrappedRunGroupOff", "N", true);
}

// A host whose OnOpenPage calls CurrPage.Editable(false): no cell has a group there. As before: the page variable of the
// part reads Yes under OpenView.
#[test]
fn a_host_group_on_a_locked_host_answers_as_before() {
    answers("GroupOffLocked", "Y", false);
}

// A CardPart that shows no row reads Editable() No for the fields of its record, also one with its own Editable = true; a page
// variable reads Yes, Enabled() Yes, and a ListPart on no row Yes (CardPartNoRowNeighbours.al Card_RowWithoutLines `Base
// NYNYNNY`, `List YYNYYYY`, corpus PR 2206). A CardPart that shows a row answers by itself (Card_RowWithLine).
#[test]
fn a_card_part_that_shows_no_row_reads_its_record_fields_no() {
    answers("EmptyCardPart", "NNYYY", true);
    answers("CardPartWithRow", "Y", false);
}

// A CardPart in the FactBoxes area (answered by `factbox_part_editable` since #10797, not `part_host_state`) or on a
// locked host: `part_host_state` leaves both alone (`PartFieldUnderHostState` is false).
#[test]
fn a_card_part_outside_the_measured_hosts_and_area_answers_as_before() {
    answers("EmptyFactBox", "N", false);
    answers("EmptyCardPartLocked", "Y", false);
}

// On a host without a source table opened with OpenView, a field of a part reads Editable() as with the part opened for edit:
// Yes for the record's field, the page variable and a field with its own Editable = true, on a ListPart and on a CardPart that
// shows a row; TestPart.Editable() No (PartFieldOpenViewNeighbours.al Card_OpenView `Lines YYNYYN`, `CardP YYNN`, corpus PR
// 2205). The host's own page variable reads Yes (`host NY`).
#[test]
fn a_host_without_a_source_table_opened_for_view_reads_its_parts_as_for_edit() {
    answers("SourcelessView", "YYYNYY", true);
}

// Such a host whose page says Editable = false makes every field of the part read No, the page variable too
// (CardEdFalse_OpenView `Lines NYNNNN`).
#[test]
fn a_host_without_a_source_table_that_says_editable_false_reads_its_parts_no() {
    answers("SourcelessLockedView", "NN", true);
}

// With a source table (CardSrc_NoRow_OpenView `Lines NYNYNN`), with a source table and Editable = false (no cell), or on a
// List host: as before. Under a host group that says Editable = false, unmeasured const-linked and Editable-expression
// part controls on a sourceless OpenView host keep the view answer No (review round 2 HIGH 1).
#[test]
fn other_hosts_opened_for_view_answer_as_before() {
    answers("SourceView", "NY", false);
    answers("SourceLockedView", "Y", false);
    answers("SourcelessListView", "N", false);
    answers("SourcelessViewGroupConst", "N", false);
    answers("SourcelessViewGroupExpr", "N", false);
}

// An unmeasured group arm falls through to the CardPart-on-no-row rule (review round 2 HIGH 2).
#[test]
fn empty_card_part_with_subpageview_under_false_group_answers_no() {
    answers("EmptyCardPartGroupSubPageView", "N", true);
}

// A page that says Editable = false: no cell has a const-linked part behind Editable = true, or a CardPart behind
// Enabled = true (PartUnderGroupRowState.al `EdF_*`, corpus PR 2588). Those reads stay without the assumption.
#[test]
fn a_part_control_no_cell_has_on_a_read_only_page_takes_no_assumption() {
    answers("OffCrossConst", "N", false);
    answers("OffCrossCardEnabled", "N", false);
}

// Nor a ListPlus part that shows no row (`EdFP_*` have rows, PartUnderGroupNeighbours.al, corpus PR 2513).
#[test]
fn a_list_plus_part_on_no_row_under_a_read_only_page_takes_no_assumption() {
    answers("OffPlusNoRow", "Y", false);
}

// Nor a page variable of a ListPart behind Editable = true on no row (PartEditableFlips.al has its record fields there),
// nor a part under a false group whose Enabled expression is false now (the cells have it true): no flag, and the second
// is refused by the control-property gate.
#[test]
fn a_no_row_page_variable_and_a_false_part_expression_take_no_assumption() {
    assert!(!run("OffLinesNoRowVar").1);
    take_hits();
    let refused = format!("{:?}", run_in(SRC, "T", "GroupFalseExpression"));
    assert!(!take_hits().contains(&Assumption::PartFieldUnderHostState), "{refused}");
    assert!(refused.contains("Enabled expression that is false"), "{refused}");
}
