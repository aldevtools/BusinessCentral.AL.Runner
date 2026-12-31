//! What a page an action opened with `RunPageMode = Create` refuses once its new row fell outside its filters, beyond
//! the measured cells (al-vm `pages/runobject/create_onto_view.rs`).

use al_test_cli::report::Outcome;

const OBJECTS: &str = r#"
table 61200 "COV Host" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 61201 "COV Doc"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[10]) { }
        field(3; "Sell-to No."; Code[10]) { }
        field(4; Memo; Code[10]) { }
    }
    keys { key(PK; "Doc Type", "No.") { } }
}
page 61200 "COV Host Card"
{
    PageType = Card;
    SourceTable = "COV Host";
    layout { area(Content) { field("No."; Rec."No.") { } } }
    actions { area(Processing) { action(NewDoc) { RunObject = page "COV Card"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; } } }
}
page 61201 "COV Card"
{
    PageType = Card;
    SourceTable = "COV Doc";
    SourceTableView = where("Doc Type" = filter(Order));
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Sell; Rec."Sell-to No.") { }
            field(Quiet; Rec.Memo) { trigger OnValidate() begin end; }
            field(Other; Rec.Memo) { trigger OnValidate() begin Rec."Sell-to No." := 'X'; end; }
            field(Own; Rec.Memo) { trigger OnValidate() begin Rec.Memo := 'X'; end; }
            field(Raises; Rec.Memo) { trigger OnValidate() begin Error('own'); end; }
            field(ExtRaises; Rec.Memo) { }
            field(ExtFilters; Rec.Memo) { }
            field(ExtChanges; Rec.Memo) { }
        }
    }
}
pageextension 61202 "COV Ext" extends "COV Card"
{
    layout
    {
        modify(ExtRaises) { trigger OnAfterValidate() begin Error('ext'); end; }
        modify(ExtFilters) { trigger OnAfterValidate() begin Rec.SetRange(Memo, 'X'); end; }
        modify(ExtChanges) { trigger OnAfterValidate() begin Rec."Sell-to No." := 'X'; end; }
    }
}
"#;

/// The outcome of `step`, called as a TryFunction, and then `after`. The TestPages are globals of the test codeunit: the end of
/// the scope of a local one would refuse first and hide the reason.
fn outcome(step: &str, after: &str) -> Outcome {
    let src = format!(
        "{OBJECTS}
codeunit 61200 T
{{
    Subtype = Test;
    var H: TestPage \"COV Host Card\"; C: TestPage \"COV Card\";
    [TryFunction] local procedure Step() begin {step} end;
    [Test] procedure P()
    var R: Record \"COV Host\";
    begin
        R.\"No.\" := 'H1';
        R.Insert();
        H.OpenEdit();
        C.Trap();
        H.NewDoc.Invoke();
        if Step() then Error('nothing raised');
        {after}
    end;
}}"
    );
    al_testkit::outcomes_in(&src, "T").pop().expect("one test").1
}

fn refusal(step: &str, after: &str) -> String {
    match outcome(step, after) {
        Outcome::NotRun(why) => why,
        other => panic!("{step}: {other:?}"),
    }
}

#[test]
fn an_on_validate_that_does_more_than_the_measured_one_is_refused_after_the_insert_outside_the_view() {
    // The control's own trigger, and the code of a page extension on a control without one.
    for control in ["Other", "Own", "Raises", "ExtRaises", "ExtFilters"] {
        let why = refusal(&format!("C.{control}.SetValue('M1');"), "C.Close();");
        assert!(
            why.contains("an OnValidate that raised, wrote or changed a field or a filter"),
            "{control}: {why}"
        );
    }
    for control in ["Quiet", "ExtChanges"] {
        let served = outcome(&format!("C.{control}.SetValue('M1');"), "C.Close();");
        assert!(matches!(served, Outcome::Pass), "{control}: {served:?}");
    }
}

const PLAIN_CREATE: &str = r#"
table 61210 "COP Row" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 61211 "COP Doc"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[10]) { }
        field(3; "Sell-to No."; Code[10]) { }
        field(4; Memo; Code[10]) { }
    }
    keys { key(PK; "Doc Type", "No.") { } }
}
page 61210 "COP Lines" { PageType = ListPart; SourceTable = "COP Doc"; layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } } }
page 61216 "COP Rows" { PageType = ListPart; SourceTable = "COP Row"; layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } } }
page 61211 "COP Info" { PageType = CardPart; SourceTable = "COP Row"; layout { area(Content) { field("No."; Rec."No.") { } } } }
page 61212 "COP Host"
{
    PageType = Card;
    SourceTable = "COP Row";
    layout { area(Content) { field("No."; Rec."No.") { } } }
    actions
    {
        area(Processing)
        {
            action(Linked) { RunObject = page "COP Set"; RunPageMode = Create; }
            action(Unlinked) { RunObject = page "COP Blank"; RunPageMode = Create; }
            action(Listed) { RunObject = page "COP List"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
        }
    }
}
page 61213 "COP Set"
{
    PageType = Document;
    SourceTable = "COP Doc";
    SourceTableView = where("Doc Type" = filter(Order));
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Sell; Rec."Sell-to No.") { }
            field(Memo; Rec.Memo) { }
            part(Lines; "COP Lines") { SubPageLink = "Doc Type" = field("Doc Type"); }
        }
        area(FactBoxes) { part(Info; "COP Info") { SubPageLink = "No." = field("Sell-to No."); } }
    }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}
page 61214 "COP Blank"
{
    PageType = Document;
    SourceTable = "COP Doc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Memo; Rec.Memo) { }
        }
        area(FactBoxes) { part(Info; "COP Info") { SubPageLink = "No." = field("Sell-to No."); } }
    }
}
page 61215 "COP List"
{
    PageType = List;
    SourceTable = "COP Doc";
    SourceTableView = where("Doc Type" = filter(Order));
    layout
    {
        area(Content)
        {
            repeater(R) { field(Memo; Rec.Memo) { } }
        }
        area(FactBoxes) { part(Lines; "COP Rows") { SubPageLink = "No." = field("Sell-to No."); } }
    }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}
"#;

/// Whether the test that invokes `action` and then runs `step` passes through `run-object-create-onto-view`.
fn plain_create_flagged(page: &str, action: &str, step: &str) -> bool {
    let (outcome, flagged) = plain_create(page, action, "", step);
    assert!(matches!(outcome, Outcome::Pass), "{action} {step}: {outcome:?}");
    flagged
}

/// The outcome of the test that runs `before`, invokes `action` and then runs `step`, and whether it passes through
/// `run-object-create-onto-view`.
fn plain_create(page: &str, action: &str, before: &str, step: &str) -> (Outcome, bool) {
    let src = format!(
        "{PLAIN_CREATE}
codeunit 61210 T
{{
    Subtype = Test;
    [Test] procedure P()
    var H: TestPage \"COP Host\"; C: TestPage \"{page}\"; D: Record \"COP Doc\"; N: Record \"COP Row\";
    begin
        {before}
        H.OpenEdit();
        if N.Get('H2') then H.GoToRecord(N);
        C.Trap();
        H.{action}.Invoke();
        {step}
    end;
}}"
    );
    let (_, outcome, marks) = al_testkit::outcomes_and_marks_in(&src, "T").pop().expect("one test");
    (
        outcome,
        marks.contains(&al_builtins::assumptions::Assumption::RunObjectCreateOntoView),
    )
}

#[test]
fn a_part_call_that_is_not_measured_on_the_rows_of_the_started_values_works_on_the_blank_key() {
    // The lines of the Document link the type Order, those of the List the number H2.
    let order = "D.\"Doc Type\" := D.\"Doc Type\"::Order; D.\"No.\" := 'A'; D.\"Sell-to No.\" := 'H2'; D.Insert(); \
                 N.\"No.\" := 'H2'; N.Insert();";
    let quote = "D.Init(); D.\"Doc Type\" := D.\"Doc Type\"::Quote; D.\"No.\" := 'Q'; D.\"Sell-to No.\" := ''; D.Insert(); \
                 N.\"No.\" := ''; N.Insert();";
    let stored = |n: u32| format!("D.Reset(); if D.Count() <> {n} then Error('%1 rows', D.Count());");
    for (page, action) in [("COP Set", "Linked"), ("COP List", "Listed")] {
        // No row of the blank key: the call runs, stores nothing, and the part shows no row.
        let step = format!(
            "if C.Lines.Previous() then Error('moved'); C.Lines.\"No.\".AssertEquals(''); {}",
            stored(1)
        );
        let (kept, _) = plain_create(page, action, order, &step);
        assert!(matches!(kept, Outcome::Pass), "{page}: {kept:?}");
        // With such rows it is refused, as on every other new row.
        let (refused, _) = plain_create(page, action, &format!("{order} {quote}"), &step);
        assert!(
            matches!(&refused, Outcome::NotRun(why) if why.contains("new, unsaved")),
            "{page}: {refused:?}"
        );
    }
    // Reads keep the rows of the started values: a List host and a FactBox part store nothing, however many reads run.
    for (page, action, field, value) in [
        ("COP List", "Listed", "Lines", "H2"),
        ("COP Set", "Linked", "Info", "H2"),
    ] {
        // `Value`: AssertEquals as the first call is not measured there, and works on the blank key.
        let read = format!("if C.{field}.\"No.\".Value <> '{value}' then Error(C.{field}.\"No.\".Value); ");
        let (kept, flagged) = plain_create(page, action, order, &format!("{read}{read}{}", stored(1)));
        assert!(
            flagged && matches!(kept, Outcome::Pass),
            "{page} {field}: flagged {flagged}, {kept:?}"
        );
    }
}

#[test]
fn a_plain_create_action_is_flagged_only_where_its_parts_answer_differently_than_before() {
    // The lines link the value the view gave the new row.
    assert!(plain_create_flagged("COP Set", "Linked", ""));
    assert!(plain_create_flagged("COP Set", "Linked", "C.Memo.SetValue('M1');"));
    assert!(plain_create_flagged("COP Set", "Linked", "C.Sell.SetValue('H1');"));
    // Every part links the blank value: the open answers as before, a SetValue reads the part again.
    assert!(!plain_create_flagged("COP Blank", "Unlinked", ""));
    assert!(plain_create_flagged("COP Blank", "Unlinked", "C.Memo.SetValue('M1');"));
    // The rules belong to the row the open started: a stored row the page moved to, and a row New() started, link as before.
    let moved = "D.\"No.\" := 'A'; D.Insert(); C.GoToRecord(D); C.Memo.SetValue('M1');";
    assert!(!plain_create_flagged("COP Blank", "Unlinked", moved));
    assert!(!plain_create_flagged(
        "COP Blank",
        "Unlinked",
        "C.New(); C.Memo.SetValue('M1');"
    ));
}

#[test]
fn a_read_after_activate_inserted_outside_the_view_is_refused() {
    let why = refusal("C.Sell.Activate();", "C.Sell.AssertEquals('');");
    assert!(
        why.contains("after Activate() inserted a new row outside its filters"),
        "{why}"
    );
}
