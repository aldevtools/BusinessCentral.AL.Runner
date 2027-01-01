//! A ListPart with page triggers inside a Document, whose page extension's OnAfterValidate reads xRec: pinned for the
//! three triggers of the first probe (corpus:"PXT Part Triggers Save Tests"); other measured triggers run through the
//! assumption `xrec-triggered-part-ext-after` (corpus PR 2931, and corpus PR 2999 for the trigger-set cells); every
//! other shape stays refused.

use al_testkit::outcomes_in;
use al_testrun::Outcome;

fn src(part_triggers: &str) -> String {
    format!(
        r#"
table 50400 "VX Head" {{ fields {{ field(1; "No."; Code[20]) {{ }} }} keys {{ key(PK; "No.") {{ Clustered = true; }} }} }}
table 50401 "VX Line" {{ fields {{ field(1; "Doc No."; Code[20]) {{ }} field(2; "Line No."; Integer) {{ }} field(3; Qty; Integer) {{ }} }} keys {{ key(PK; "Doc No.", "Line No.") {{ Clustered = true; }} }} }}
codeunit 50402 "VX Log" {{ SingleInstance = true; var Log: Text; procedure Add(V: Text) begin Log += V + ';'; end; procedure Take(): Text var R: Text; begin R := Log; Log := ''; exit(R); end; }}
page 50403 "VX Lines"
{{
    PageType = ListPart; SourceTable = "VX Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All; UsageCategory = None;
    layout {{ area(Content) {{ repeater(Rows) {{
        field("Line No."; Rec."Line No.") {{ ApplicationArea = All; Editable = false; }}
        field(Qty; Rec.Qty) {{ ApplicationArea = All; trigger OnValidate() begin Log.Add('base x=' + Format(xRec.Qty)); CurrPage.SaveRecord(); end; }} }} }} }}
    var Log: Codeunit "VX Log";
    {part_triggers}
}}
page 50404 "VX Doc"
{{
    PageType = Document; SourceTable = "VX Head"; ApplicationArea = All; UsageCategory = None;
    layout {{ area(Content) {{ field("No."; Rec."No.") {{ ApplicationArea = All; }} part(Lines; "VX Lines") {{ ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }} }} }}
}}
pageextension 50405 "VX Lines Ext" extends "VX Lines"
{{
    layout {{ modify(Qty) {{ trigger OnAfterValidate() begin Log.Add('after x=' + Format(xRec.Qty)); end; }} }}
    var Log: Codeunit "VX Log";
}}
codeunit 50406 "VX Tests"
{{
    Subtype = Test; TestPermissions = Disabled;
    [Test] procedure StoredLineQty()
    var Head: Record "VX Head"; Line: Record "VX Line"; Doc: TestPage "VX Doc"; Log: Codeunit "VX Log";
    begin
        Head.DeleteAll(); Line.DeleteAll();
        Head."No." := 'H1'; Head.Insert();
        Line."Doc No." := 'H1'; Line."Line No." := 10000; Line.Qty := 1; Line.Insert();
        Doc.OpenEdit(); Doc.GoToRecord(Head);
        Log.Take();
        Doc.Lines.First(); Doc.Lines.Qty.SetValue(5);
        Doc.Close();
    end;
}}
"#
    )
}

const AGR: &str = "trigger OnAfterGetRecord() begin Log.Add('agr'); end;";
const NEW: &str = "trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('new'); end;";
const AGCR: &str = "trigger OnAfterGetCurrRecord() begin Log.Add('agcr'); end;";

fn assert_refused(source: &str) {
    let o = outcomes_in(source, "VX Tests");
    assert!(matches!(o.as_slice(), [(_, Outcome::NotRun(_))]), "{source}: {o:?}");
}

#[test]
fn a_part_whose_triggers_are_all_measured_runs() {
    let modify = "trigger OnModifyRecord(): Boolean begin Log.Add('mod'); end;";
    for triggers in [
        AGR.to_string(),
        format!("{NEW} {AGCR}"),
        format!("{AGR} {NEW} {AGCR}"),
        format!("{AGR} {modify}"),
    ] {
        let o = outcomes_in(&src(&triggers), "VX Tests");
        assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "{triggers}: {o:?}");
    }
}

/// Trigger-set cell S12 (corpus PR 2999): its Document has no OnInsertRecord, so it is not the order page set.
#[test]
fn a_measured_pair_with_document_triggers_runs() {
    let doc = "trigger OnInit() begin end; trigger OnOpenPage() begin end; trigger OnAfterGetRecord() begin end; \
               trigger OnAfterGetCurrRecord() begin end; trigger OnNewRecord(B: Boolean) begin end; \
               trigger OnDeleteRecord(): Boolean begin exit(true); end; \
               trigger OnQueryClosePage(A: Action): Boolean begin exit(true); end;";
    let source = src(&format!("{AGR} {AGCR}")).replace(
        "\n}\npageextension 50405",
        &format!("\n    {doc}\n}}\npageextension 50405"),
    );
    let o = outcomes_in(&source, "VX Tests");
    assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "{o:?}");
}

/// The properties and triggers of an order page as the Document (corpus PR 2931, the order page cells).
#[test]
fn a_document_shaped_as_an_order_page_runs() {
    // The part of the order page cells: eight triggers.
    let measured = src(&format!(
        "trigger OnInit() begin end; trigger OnOpenPage() begin end; {AGR} {AGCR} {NEW} \
         trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end; \
         trigger OnModifyRecord(): Boolean begin exit(true); end; trigger OnDeleteRecord(): Boolean begin exit(true); end;"
    ));
    let trigger = |t: &str| {
        (
            "\n}\npageextension 50405",
            format!("\n    {t}\n}}\npageextension 50405"),
        )
    };
    for (from, to) in [
        (
            "PageType = Document;",
            "PageType = Document; RefreshOnActivate = true;".to_string(),
        ),
        ("SubPageLink = ", "UpdatePropagation = Both; SubPageLink = ".to_string()),
        trigger("trigger OnInit() begin end;"),
        trigger("trigger OnDeleteRecord(): Boolean begin CurrPage.SaveRecord(); exit(true); end;"),
    ] {
        let source = measured.replace(from, &to);
        assert_ne!(source, measured, "{from}");
        let o = outcomes_in(&source, "VX Tests");
        assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "{to}: {o:?}");
    }
}

#[test]
fn a_shape_the_cells_do_not_have_stays_refused() {
    // A trigger measured on the Document only.
    assert_refused(&src("trigger OnQueryClosePage(A: Action): Boolean begin end;"));
    // A subset of a measured pair, and the order page's Document property with another part than the eight-trigger one.
    assert_refused(&src(&format!("{AGR} {NEW}")));
    assert_refused(&src(AGR).replace("PageType = Document;", "PageType = Document; RefreshOnActivate = true;"));
    // A Card host, and RefreshOnActivate on the part (measured on the Document only).
    let measured = src(AGR);
    for (from, to) in [
        ("PageType = Document;", "PageType = Card;"),
        ("PageType = ListPart;", "PageType = ListPart; RefreshOnActivate = true;"),
    ] {
        assert_refused(&measured.replace(from, to));
    }
    // CurrPage.Update(false) before or after the save: which xRec the extension sees then is not measured.
    for calls in [
        "CurrPage.Update(false); CurrPage.SaveRecord();",
        "CurrPage.SaveRecord(); CurrPage.Update(false);",
    ] {
        let both = measured.replace("SubPageLink = ", "UpdatePropagation = Both; SubPageLink = ");
        assert_refused(&measured.replace("CurrPage.SaveRecord();", calls));
        assert_refused(&both.replace("CurrPage.SaveRecord();", calls));
    }
}
