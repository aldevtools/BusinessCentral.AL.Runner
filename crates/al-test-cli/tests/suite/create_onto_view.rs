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
            field(ExtFiltersTyped; Rec.Memo) { }
            field(ExtFiltersHeld; Rec.Memo) { }
            field(ExtClears; Rec.Memo) { }
            field(ExtResets; Rec.Memo) { }
            field(ExtResetsBefore; Rec.Memo) { }
            field(ExtResetsAndWrites; Rec.Memo) { }
            field(ExtChanges; Rec.Memo) { }
            field(Opens; Rec.Memo) { trigger OnValidate() begin Page.RunModal(Page::"COV Wide Card"); end; }
            field(ExtOpens; Rec.Memo) { }
        }
    }
}
table 61202 "COV Wide"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Low; Code[10]) { }
        field(3; F3; Code[10]) { }
        field(4; F4; Code[10]) { }
        field(5; F5; Code[10]) { }
        field(6; F6; Code[10]) { }
        field(7; F7; Code[10]) { }
        field(8; F8; Code[10]) { }
        field(9; F9; Code[10]) { }
        field(10; F10; Code[10]) { }
        field(11; F11; Code[10]) { }
        field(12; High; Code[10]) { }
    }
    keys { key(PK; "No.") { } }
}
page 61203 "COV Wide Card"
{
    PageType = Card;
    SourceTable = "COV Wide";
    layout { area(Content) { field(Low; Rec.Low) { } field(High; Rec.High) { } } }
}
pageextension 61202 "COV Ext" extends "COV Card"
{
    layout
    {
        modify(ExtRaises) { trigger OnAfterValidate() begin Error('ext'); end; }
        modify(ExtFilters) { trigger OnAfterValidate() begin Rec.SetRange(Memo, 'X'); end; }
        modify(ExtFiltersTyped) { trigger OnAfterValidate() begin Rec.SetRange(Memo, Rec.Memo); end; }
        modify(ExtFiltersHeld) { trigger OnAfterValidate() begin Rec.SetRange("Sell-to No.", Rec."Sell-to No."); end; }
        modify(ExtClears) { trigger OnAfterValidate() begin Rec.SetRange("Sell-to No."); end; }
        modify(ExtResets) { trigger OnAfterValidate() begin Rec.Reset(); end; }
        modify(ExtResetsBefore) { trigger OnBeforeValidate() begin Rec.Reset(); end; }
        modify(ExtResetsAndWrites)
        {
            trigger OnAfterValidate()
            var H: Record "COV Host";
            begin
                H."No." := 'H9';
                H.Insert();
                Rec.Reset();
            end;
        }
        modify(ExtChanges) { trigger OnAfterValidate() begin Rec."Sell-to No." := 'X'; end; }
        modify(ExtOpens) { trigger OnAfterValidate() begin Page.RunModal(Page::"COV Wide Card"); end; }
    }
}
"#;

/// The outcome of `step`, called as a TryFunction, and then `after`. The TestPages are globals of the test codeunit: the end of
/// the scope of a local one would refuse first and hide the reason.
fn outcome(step: &str, after: &str) -> Outcome {
    outcome_with_handler("", "", step, after)
}

/// [`outcome`] with a modal page handler: `uses` is the attribute of the test, `handler` the procedure.
fn outcome_with_handler(uses: &str, handler: &str, step: &str, after: &str) -> Outcome {
    let src = format!(
        "{OBJECTS}
codeunit 61200 T
{{
    Subtype = Test;
    var H: TestPage \"COV Host Card\"; C: TestPage \"COV Card\";
    {handler}
    [TryFunction] local procedure Step() begin {step} end;
    [Test] {uses} procedure P()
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
    for control in ["Other", "Own", "Raises"] {
        let why = refusal(&format!("C.{control}.SetValue('M1');"), "C.Close();");
        assert!(
            why.contains("an OnValidate that raised, wrote or changed a field or a filter"),
            "{control}: {why}"
        );
    }
    // An error of extension code comes out as on main (corpus-pr3192:"RPM Create Outside View"/X_E).
    for control in ["Quiet", "ExtChanges", "ExtRaises"] {
        let served = outcome(&format!("C.{control}.SetValue('M1');"), "C.Close();");
        assert!(matches!(served, Outcome::Pass), "{control}: {served:?}");
    }
}

#[test]
fn a_filter_set_by_the_validation_code_decides_whether_the_inserted_row_is_outside_the_view() {
    // The step is a TryFunction and `outcome` fails with `nothing raised` when it returns. The row is stored with a blank
    // Memo and a blank Sell-to No., so a filter on the typed Memo leaves it outside.
    for control in ["ExtFilters", "ExtFiltersTyped"] {
        let served = outcome(&format!("C.{control}.SetValue('M1');"), "C.Close();");
        assert!(matches!(served, Outcome::Pass), "{control}: {served:?}");
    }
    // A filter set before the value is validated counts too, and so does one beside a written row.
    for control in [
        "ExtClears",
        "ExtResets",
        "ExtFiltersHeld",
        "ExtResetsBefore",
        "ExtResetsAndWrites",
    ] {
        let served = format!("{:?}", outcome(&format!("C.{control}.SetValue('M1');"), "C.Close();"));
        assert!(served.contains("nothing raised"), "{control}: {served}");
    }
}

#[test]
fn a_set_value_on_a_modal_page_of_the_validation_does_not_take_the_view_error_of_the_create_page() {
    // The handler goes on after its SetValue; the view error belongs to the SetValue on the Create page.
    let handler = "Reached: Boolean;
        [ModalPageHandler] procedure Typing(var W: TestPage \"COV Wide Card\") begin W.New(); W.Low.SetValue('W'); Reached := true; end;";
    let outcome = outcome_with_handler(
        "[HandlerFunctions('Typing')]",
        handler,
        "C.ExtOpens.SetValue('M1');",
        "if not Reached then Error('handler stopped: %1', GetLastErrorText());",
    );
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
}

#[test]
fn a_set_value_on_a_modal_page_of_the_validation_leaves_the_note_of_the_create_page_alone() {
    // `High` lies beyond the fields of the Create page's table, `Low` within them.
    for field in ["Low", "High"] {
        let handler = format!(
            "[ModalPageHandler] procedure Typing(var W: TestPage \"COV Wide Card\") begin W.{field}.SetValue('W'); end;"
        );
        let run = |control: &str| {
            let step = format!("C.{control}.SetValue('M1');");
            outcome_with_handler("[HandlerFunctions('Typing')]", &handler, &step, "C.Close();")
        };
        // Code of an extension keeps the answer it had before the note existed.
        let served = run("ExtOpens");
        assert!(matches!(served, Outcome::Pass), "{field}: {served:?}");
        // The check of the control's own OnValidate still runs after the nested call.
        let why = format!("{:?}", run("Opens"));
        assert!(
            why.contains("an OnValidate that raised, wrote or changed a field or a filter"),
            "{field}: {why}"
        );
    }
}

const PLAIN_CREATE: &str = r#"
table 61210 "COP Row" { fields { field(1; "No."; Code[10]) { } field(2; Name; Code[10]) { } } keys { key(PK; "No.") { } } }
page 61219 "COP Saving"
{
    PageType = CardPart;
    SourceTable = "COP Row";
    layout
    {
        area(Content)
        {
            field(Plain; Rec.Name) { }
            field(Saves; Rec.Name) { trigger OnValidate() begin CurrPage.SaveRecord(); end; }
            field(Updates; Rec.Name) { trigger OnValidate() begin CurrPage.Update(false); end; }
        }
    }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
}
page 61223 "COP Saving Rows"
{
    PageType = ListPart;
    SourceTable = "COP Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Saves; Rec.Name) { trigger OnValidate() begin CurrPage.SaveRecord(); end; }
                field(Looks; Rec.Name) { trigger OnLookup(var Text: Text): Boolean begin CurrPage.SaveRecord(); end; }
            }
        }
    }
}
page 61220 "COP Saved"
{
    PageType = Document;
    SourceTable = "COP Doc";
    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Memo; Rec.Memo) { } }
        area(FactBoxes)
        {
            part(Rows; "COP Saving Rows") { SubPageLink = "No." = field("Sell-to No."); }
        }
    }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}
page 61224 "COP With Card"
{
    PageType = Document;
    SourceTable = "COP Doc";
    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Memo; Rec.Memo) { } }
        area(FactBoxes)
        {
            part(Info; "COP Saving") { SubPageLink = "No." = field("Sell-to No."); }
            part(Rows; "COP Saving Rows") { SubPageLink = "No." = field("Sell-to No."); }
        }
    }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}
page 61225 "COP Viewed Card"
{
    PageType = Document;
    SourceTable = "COP Doc";
    SourceTableView = order(descending);
    RefreshOnActivate = true;
    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Memo; Rec.Memo) { } }
        area(FactBoxes)
        {
            part(Info; "COP Saving") { SubPageLink = "No." = field("Sell-to No."); }
            part(Rows; "COP Saving Rows") { SubPageLink = "No." = field("Sell-to No."); }
        }
    }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}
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
page 61211 "COP Info" { PageType = ListPart; SourceTable = "COP Row"; layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } } }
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
            action(Both) { RunObject = page "COP Content"; RunPageMode = Create; }
            action(Listed) { RunObject = page "COP List"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(Keyed) { RunObject = page "COP Keyed"; RunPageMode = Create; }
            action(Saved) { RunObject = page "COP Saved"; RunPageMode = Create; }
            action(WithCard) { RunObject = page "COP With Card"; RunPageMode = Create; }
            action(ViewedCard) { RunObject = page "COP Viewed Card"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(Retyped) { RunObject = page "COP Retyped"; RunPageMode = Create; }
            action(Extended) { RunObject = page "COP Extended"; RunPageMode = Create; }
        }
    }
}
codeunit 61211 "COP Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(Entry: Text) begin T += Entry + ';'; end;
    procedure Get(): Text begin exit(T); end;
}
page 61221 "COP Retyped"
{
    PageType = Document;
    SourceTable = "COP Doc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Sell; Rec."Sell-to No.") { }
            field(Memo; Rec.Memo) { }
            field(Coded; Rec.Memo) { trigger OnValidate() begin end; }
            part(Lines; "COP Rows") { SubPageLink = "No." = field("Sell-to No."); }
        }
    }
    actions { area(Processing) { action(Act) { trigger OnAction() begin Log.Add('act'); end; } } }
    trigger OnAfterGetCurrRecord() begin Log.Add('cur'); end;
    trigger OnModifyRecord(): Boolean begin Log.Add('mod'); exit(true); end;
    var Log: Codeunit "COP Log";
}
page 61222 "COP Extended"
{
    PageType = Document;
    SourceTable = "COP Doc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Memo; Rec.Memo) { }
            part(Lines; "COP Rows") { SubPageLink = "No." = field("Sell-to No."); }
        }
    }
    actions { area(Processing) { action(Act) { trigger OnAction() begin Log.Add('act'); end; } } }
    trigger OnModifyRecord(): Boolean begin Log.Add('mod'); exit(true); end;
    var Log: Codeunit "COP Log";
}
pageextension 61222 "COP Extended Ext" extends "COP Extended"
{
    trigger OnAfterGetCurrRecord() begin ExtLog.Add('xcur'); end;
    var ExtLog: Codeunit "COP Log";
}
page 61218 "COP Keyed"
{
    PageType = Card;
    SourceTable = "COP Doc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "COP Rows") { SubPageLink = "No." = field("No."); }
        }
    }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."No." := 'K1'; end;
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
page 61217 "COP Content"
{
    PageType = Document;
    SourceTable = "COP Doc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "COP Rows") { SubPageLink = "No." = field("Sell-to No."); }
        }
        area(FactBoxes) { part(Info; "COP Rows") { SubPageLink = "No." = field("Sell-to No."); } }
    }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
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
    var H: TestPage \"COP Host\"; C: TestPage \"{page}\"; D: Record \"COP Doc\"; N: Record \"COP Row\"; L: Codeunit \"COP Log\";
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
fn every_first_call_on_a_part_keeps_the_rows_of_the_started_values() {
    // corpus-pr3192:"RPM Create Part First Call": the D, F and L cells, each call with (B) and without (E) a row of the blank key.
    let row = "N.\"No.\" := 'H2'; N.Insert();";
    let blank = "N.\"No.\" := ''; N.Insert();";
    for (page, action, part, stored) in [
        ("COP Content", "Both", "Lines", 1),
        ("COP Content", "Both", "Info", 0),
        ("COP List", "Listed", "Lines", 0),
    ] {
        let part = format!("C.{part}");
        for call in [
            format!("{part}.\"No.\".AssertEquals('H2');"),
            format!("if {part}.\"No.\".Value <> 'H2' then Error('value');"),
            format!("if {part}.\"No.\".Caption = '' then Error('caption');"),
            format!("if {part}.Previous() then Error('moved');"),
            format!("if not {part}.Visible() then Error('hidden');"),
            format!("if not {part}.Enabled() then Error('disabled');"),
            format!("{part}.\"No.\".Editable();"),
        ] {
            let step = format!(
                "{call} if D.Count() <> {stored} then Error('%1 rows', D.Count()); {part}.\"No.\".AssertEquals('H2');"
            );
            for before in [row.to_string(), format!("{blank} {row}")] {
                let (kept, flagged) = plain_create(page, action, &before, &step);
                assert!(
                    flagged && matches!(kept, Outcome::Pass),
                    "{page} {step} after {before}: flagged {flagged}, {kept:?}"
                );
            }
        }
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
    // A content part of a key the link reads as blank stores the host at its first call, as any part does; the later calls on
    // the stored host answer as any other part, so nothing is flagged.
    let stored = "if C.Lines.\"No.\".Value <> 'K1' then Error('lines'); C.Lines.First(); if C.Lines.\"No.\".Value <> 'K1' then Error('lines');";
    let (outcome, flagged) = plain_create("COP Keyed", "Keyed", "N.\"No.\" := 'K1'; N.Insert();", stored);
    assert!(
        matches!(outcome, Outcome::Pass) && !flagged,
        "flagged {flagged}, {outcome:?}"
    );
    // The rules belong to the row the open started: a stored row the page moved to, and a row New() started, link as before.
    let moved = "D.\"No.\" := 'A'; D.Insert(); C.GoToRecord(D); C.Memo.SetValue('M1');";
    assert!(!plain_create_flagged("COP Blank", "Unlinked", moved));
    assert!(!plain_create_flagged(
        "COP Blank",
        "Unlinked",
        "C.New(); C.Memo.SetValue('M1');"
    ));
    // A page with a part that is no list has none of these rules, in its list part neither.
    for step in ["C.Memo.SetValue('M1');", "if C.Rows.First() then;", "C.Info.New();"] {
        assert!(!plain_create_flagged("COP With Card", "WithCard", step), "{step}");
    }
}

#[test]
fn last_on_the_new_document_over_rows_of_the_blank_key_answers_no_and_stays() {
    // corpus-pr3246:"RPM Create Part Blank Rows"/Card_Rows_LastAndValues: a stored row comes after the new one.
    let rows = "N.\"No.\" := ''; N.Insert(); N.\"No.\" := 'H2'; N.Insert(); D.\"No.\" := 'D1'; D.Insert();";
    let step = "if C.Last() then Error('moved'); C.\"No.\".AssertEquals('');";
    let (outcome, _) = plain_create("COP Content", "Both", rows, step);
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
}

#[test]
fn a_retyped_value_on_a_caught_create_document_saves_before_the_action() {
    // Neighbor cells `sell_then_ship_twice` and `BlankHost_SameValueAfterPartRead`: BC runs no OnModifyRecord and no
    // OnAfterGetCurrRecord between the value the stored row already holds and the action.
    // Validation code on the control and a field a part links are not measured: they keep the OnAfterGetCurrRecord.
    for (field, trace) in [
        ("Memo", "again;act;"),
        ("Coded", "again;cur;act;"),
        ("Sell", "again;cur;"),
    ] {
        let typed = format!("C.{field}.SetValue('S1'); C.Act.Invoke();");
        let step = format!("{typed} L.Add('again'); {typed} if StrPos(L.Get(), '{trace}') = 0 then Error(L.Get());");
        let (outcome, _) = plain_create("COP Retyped", "Retyped", "", &step);
        assert!(matches!(outcome, Outcome::Pass), "{field}: {outcome:?}");
    }
}

#[test]
fn a_retyped_value_outside_the_measured_shape_keeps_the_read_before_the_action() {
    // No cell has these, so they answer as before: a value typed for the first time, a row the page moved to, and
    // OnAfterGetCurrRecord declared by a page extension alone.
    let first = "C.Sell.SetValue('S1'); C.Act.Invoke(); L.Add('again'); C.Memo.SetValue(''); C.Act.Invoke();";
    let reached = "C.Memo.SetValue('S1'); C.Act.Invoke(); C.GoToRecord(D); L.Add('again'); C.Memo.SetValue('S1'); C.Act.Invoke();";
    let typed = "C.Memo.SetValue('S1'); C.Act.Invoke();";
    let extended = format!("{typed} L.Add('again'); {typed}");
    let row = "D.\"No.\" := 'D1'; D.Memo := 'S1'; D.Insert();";
    for (page, action, before, step, trace) in [
        ("COP Retyped", "Retyped", "", first, "again;cur;act;"),
        ("COP Retyped", "Retyped", row, reached, "again;cur;act;"),
        ("COP Extended", "Extended", "", extended.as_str(), "again;mod;xcur;act;"),
    ] {
        let step = format!("{step} if StrPos(L.Get(), '{trace}') = 0 then Error(L.Get());");
        let (outcome, _) = plain_create(page, action, before, &step);
        assert!(matches!(outcome, Outcome::Pass), "{page} {step}: {outcome:?}");
    }
}

#[test]
fn last_after_a_typed_value_on_a_create_host_over_rows_of_the_blank_key_is_refused() {
    let rows = "N.\"No.\" := ''; N.Insert(); N.\"No.\" := 'H2'; N.Insert(); D.\"No.\" := 'D1'; D.Insert();";
    let (outcome, _) = plain_create(
        "COP Content",
        "Both",
        rows,
        "C.\"No.\".SetValue('A1'); if C.Last() then;",
    );
    let why = format!("{outcome:?}");
    assert!(why.contains("whose part shows rows of the blank key"), "{why}");
}

#[test]
fn a_read_after_activate_inserted_outside_the_view_is_refused() {
    let why = refusal("C.Sell.Activate();", "C.Sell.AssertEquals('');");
    assert!(
        why.contains("after Activate() inserted a new row outside its filters"),
        "{why}"
    );
}

#[test]
fn a_save_from_a_part_lookup_after_a_test_write_is_refused() {
    // The part's OnValidate save is measured (corpus-pr3214:"RPM Create Part Typed Later"/C_Save_CL); a save from its
    // lookup is not, and the write it follows was refused before this rule, so the test keeps that answer.
    let row = "N.\"No.\" := 'H2'; N.Insert();";
    let (saved, flagged) = plain_create("COP Saved", "Saved", row, "C.Rows.Saves.SetValue('N1'); C.Close();");
    assert!(
        flagged && matches!(saved, Outcome::Pass),
        "flagged {flagged}, {saved:?}"
    );
    let step = "C.Rows.Saves.SetValue('N1'); C.Rows.Looks.SetValue('N2'); C.Rows.Looks.Lookup();";
    let (looked, _) = plain_create("COP Saved", "Saved", row, step);
    let why = format!("{looked:?}");
    assert!(
        why.contains("a part line inserted while its host is a new record"),
        "{why}"
    );
}

#[test]
fn a_write_into_a_card_part_over_rows_of_the_blank_key_is_refused() {
    // BC stores the host and no part row (corpus-pr3246:"RPM Create Part Card Write"); al-runner issue 13035.
    let rows = "N.\"No.\" := ''; N.Name := 'B'; N.Insert(); N.\"No.\" := 'H2'; N.Name := 'H'; N.Insert();";
    for step in [
        "C.Info.Plain.SetValue('N1');",
        "C.Memo.SetValue('M1'); C.Info.Plain.SetValue('N1');",
        "C.\"No.\".SetValue('A1'); if C.Info.Plain.Value = 'x' then; C.Info.Plain.SetValue('N1');",
    ] {
        let (outcome, _) = plain_create("COP With Card", "WithCard", rows, step);
        let why = format!("{outcome:?}");
        assert!(why.contains("shows rows of the blank key"), "{step}: {why}");
    }
}

#[test]
fn every_call_after_a_write_into_a_card_part_runs_when_no_row_has_the_blank_key() {
    // Only that these calls run: the value Close stores is not BC's (al-runner issue 13035).
    let typed = "C.\"No.\".SetValue('A1'); C.Memo.SetValue('M1'); C.Info.Plain.SetValue('N1');";
    for call in [
        "C.Info.Plain.AssertEquals('N1');",
        "C.Info.Act.Invoke();",
        "if C.Info.First() then;",
    ] {
        let step = format!("{typed} {call} C.Close();");
        let (outcome, _) = plain_create("COP With Card", "WithCard", "N.\"No.\" := 'H2'; N.Insert();", &step);
        assert!(matches!(outcome, Outcome::Pass), "{call}: {outcome:?}");
    }
}

const ROWS_OF_THE_CARD_PART: &str = "N.\"No.\" := 'H2'; N.Name := 'H'; N.Insert();";

#[test]
fn a_card_part_is_read_on_the_untouched_row_of_a_create_action_with_a_link() {
    // The pages of corpus-pr3246:"RPM Create Part Card Write"/ReadWriteClose, with a view and a link.
    for reads in [
        "C.Info.Plain.AssertEquals('H');",
        "if not C.Info.Plain.Visible() then Error('hidden'); C.Info.Plain.AssertEquals('H');",
        "C.Rows.Saves.AssertEquals('H'); C.Info.Plain.AssertEquals('H');",
        "C.\"No.\".SetValue('A1'); C.Info.Plain.AssertEquals('H');",
    ] {
        let (outcome, flagged) = plain_create("COP Viewed Card", "ViewedCard", ROWS_OF_THE_CARD_PART, reads);
        assert!(
            flagged && matches!(outcome, Outcome::Pass),
            "{reads}: flagged {flagged}, {outcome:?}"
        );
    }
}

#[test]
fn every_other_call_on_a_card_part_of_a_create_action_with_a_link_is_refused() {
    // Such an open was refused before; only the reads above are measured (al-runner issue 13035).
    for step in [
        "C.Info.Plain.SetValue('N1');",
        "C.Info.New();",
        "if C.Info.First() then;",
        "if C.Info.Last() then;",
        "C.Info.Act.Invoke();",
        "C.\"No.\".SetValue('A1'); C.Memo.SetValue('M1'); C.Info.Plain.AssertEquals('H');",
        "if C.Rows.Next() then; C.Info.Plain.AssertEquals('H');",
        "C.Rows.Saves.SetValue('N1'); C.Info.Plain.AssertEquals('H');",
    ] {
        let (outcome, _) = plain_create("COP Viewed Card", "ViewedCard", ROWS_OF_THE_CARD_PART, step);
        let why = format!("{outcome:?}");
        assert!(
            why.contains("RunPageMode = Create with RunPageOnRec, RunPageLink or RunPageView"),
            "{step}: {why}"
        );
    }
}

/// A host opened with OpenView is measured for a link onto a Document, not for a link onto a List
/// (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_HostOpenView).
#[test]
fn a_host_opened_for_view_is_refused_for_a_link_onto_a_list() {
    let run = |page_type: &str| {
        let src = format!(
            r#"
table 61230 "COA Doc"
{{
    fields {{ field(1; "No."; Code[10]) {{ }} field(2; "Sell-to No."; Code[10]) {{ }} }}
    keys {{ key(PK; "No.") {{ }} }}
}}
page 61230 "COA Host"
{{
    PageType = Card;
    SourceTable = "COA Doc";
    layout {{ area(Content) {{ field("No."; Rec."No.") {{ }} }} }}
    actions
    {{
        area(Processing)
        {{
            action(Linked) {{ RunObject = page "COA Target"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }}
        }}
    }}
}}
page 61231 "COA Target"
{{
    PageType = {page_type};
    SourceTable = "COA Doc";
    SourceTableView = order(descending);
    layout {{ area(Content) {{ field("No."; Rec."No.") {{ }} }} }}
}}
codeunit 61230 T
{{
    Subtype = Test;
    [Test] procedure P()
    var H: TestPage "COA Host"; C: TestPage "COA Target"; D: Record "COA Doc";
    begin
        D."No." := 'A';
        D.Insert();
        H.OpenView();
        C.Trap();
        H.Linked.Invoke();
    end;
}}"#
        );
        al_testkit::outcomes_in(&src, "T").pop().expect("one test").1
    };
    let served = run("Document");
    assert!(matches!(served, Outcome::Pass), "{served:?}");
    let refused = run("List");
    assert!(
        matches!(&refused, Outcome::NotRun(why) if why.contains("(not pinned)")),
        "{refused:?}"
    );
}

#[test]
fn a_field_of_a_factbox_part_with_the_started_values_is_not_editable() {
    // corpus-pr3192:"RPM Create Part First Call"/FEDB, FEDE, LEDB, LEDE (No) and DEDB, DEDE (Yes).
    let rows = "N.\"No.\" := ''; N.Insert(); N.\"No.\" := 'H2'; N.Insert();";
    for (page, action, part, editable) in [
        ("COP Content", "Both", "Lines", true),
        ("COP Content", "Both", "Info", false),
        ("COP List", "Listed", "Lines", false),
    ] {
        let step = format!("if C.{part}.\"No.\".Editable() <> {editable} then Error('editable');");
        let (outcome, flagged) = plain_create(page, action, rows, &step);
        assert!(
            flagged && matches!(outcome, Outcome::Pass),
            "{page} {part}: flagged {flagged}, {outcome:?}"
        );
    }
}

#[test]
fn a_factbox_of_the_started_row_is_not_editable_whatever_was_typed_and_linked() {
    // corpus-pr3246:"RPM Create Part Editable"/PlainSet_Key_Fact, PlainSet_Memo_Fact, PlainBlank_Fact, ListsSet_FactPart,
    // CardsSet_Fact, CardsSet_Key_FactPart.
    for (page, action, step, read) in [
        ("COP Saved", "Saved", "C.\"No.\".SetValue('A1');", "Rows.Saves"),
        ("COP Saved", "Saved", "C.Memo.SetValue('M1');", "Rows.Saves"),
        ("COP Saved", "Saved", "", "Rows"),
        ("COP Blank", "Unlinked", "", "Info.\"No.\""),
        ("COP Viewed Card", "ViewedCard", "", "Info.Plain"),
        ("COP Viewed Card", "ViewedCard", "C.\"No.\".SetValue('A1');", "Info"),
    ] {
        let step = format!("{step} if C.{read}.Editable() then Error('editable');");
        let (outcome, flagged) = plain_create(page, action, ROWS_OF_THE_CARD_PART, &step);
        assert!(
            flagged && matches!(outcome, Outcome::Pass),
            "{page} {step}: flagged {flagged}, {outcome:?}"
        );
    }
}

/// Search terms on the target are measured for a Create action with a `RunPageLink` alone
/// (corpus-pr3246:"RPM Create Search Terms"); with `RunPageOnRec` or a `RunPageView` the refusal stays.
#[test]
fn search_terms_are_served_only_for_a_create_action_with_a_link_alone() {
    let run = |action: &str, page_type: &str| {
        let src = format!(
            r#"
table 61220 "COS Doc"
{{
    fields
    {{
        field(1; "Doc Type"; Option) {{ OptionMembers = Quote,Order; }}
        field(2; "No."; Code[10]) {{ }}
        field(3; "Sell-to No."; Code[10]) {{ }}
    }}
    keys {{ key(PK; "Doc Type", "No.") {{ }} }}
}}
page 61220 "COS Host"
{{
    PageType = Card;
    SourceTable = "COS Doc";
    layout {{ area(Content) {{ field("No."; Rec."No.") {{ }} }} }}
    actions
    {{
        area(Processing)
        {{
            action(Linked) {{ RunObject = page "COS Card"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }}
            action(OnRec) {{ RunObject = page "COS Card"; RunPageOnRec = true; RunPageMode = Create; }}
            action(Viewed) {{ RunObject = page "COS Card"; RunPageView = where("No." = filter(A)); RunPageMode = Create; }}
            action(Both)
            {{
                RunObject = page "COS Card"; RunPageLink = "Sell-to No." = field("No.");
                RunPageView = where("No." = filter(A)); RunPageMode = Create;
            }}
        }}
    }}
}}
page 61221 "COS Card"
{{
    PageType = {page_type};
    SourceTable = "COS Doc";
    SourceTableView = where("Doc Type" = filter(Order));
    AdditionalSearchTerms = 'x';
    layout {{ area(Content) {{ field("No."; Rec."No.") {{ }} }} }}
}}
codeunit 61220 T
{{
    Subtype = Test;
    [Test] procedure P()
    var H: TestPage "COS Host"; C: TestPage "COS Card"; D: Record "COS Doc";
    begin
        D."Doc Type" := D."Doc Type"::Order;
        D."No." := 'A';
        D.Insert();
        H.OpenEdit();
        H.GoToRecord(D);
        C.Trap();
        H.{action}.Invoke();
    end;
}}"#
        );
        al_testkit::outcomes_in(&src, "T").pop().expect("one test").1
    };
    let linked = run("Linked", "Document");
    assert!(matches!(linked, Outcome::Pass), "Linked: {linked:?}");
    // Every target of the cells is a Document.
    for (action, page_type) in [
        ("OnRec", "Document"),
        ("Viewed", "Document"),
        ("Both", "Document"),
        ("Linked", "Card"),
    ] {
        let outcome = run(action, page_type);
        assert!(
            matches!(&outcome, Outcome::NotRun(why) if why.contains("(not pinned)")),
            "{action} {page_type}: {outcome:?}"
        );
    }
}
