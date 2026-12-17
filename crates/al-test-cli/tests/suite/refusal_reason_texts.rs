//! Refusals whose reason text named the wrong cause (al-runner issues 7400, 7414, 7362). The reason now says what actually
//! stopped the run; the shapes of 7400 and 7414 are pinned since and run.

use al_test_cli::report::Outcome;

/// Issue 7400: the list saves the row the ModalPageHandler edited as the platform closes it, and OnModifyRecord raises. It was
/// refused with a reason naming OnQueryClosePage; corpus PR 1323 pins it (corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_HandlerEditReturns):
/// RunModal fails with the TestField error, so the test passes with no assumption.
#[test]
fn issue_7400_error_of_the_save_at_modal_close_runs() {
    let src = r#"
table 50400 "RR Entry" { fields { field(1; "No."; Integer) { } field(2; Canceled; Boolean) { } field(3; Code; Code[10]) { } } keys { key(PK; "No.") { } } }
codeunit 50401 "RR Entry-Edit"
{
    TableNo = "RR Entry";
    trigger OnRun() begin Rec.TestField(Canceled, false); end;
}
page 50402 "RR Entries"
{
    PageType = List; SourceTable = "RR Entry"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Code; Rec.Code) { } } } }
    trigger OnModifyRecord(): Boolean
    begin
        Codeunit.Run(Codeunit::"RR Entry-Edit", Rec);
        exit(false);
    end;
}
codeunit 50403 "RR Save Tests"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('EditHandler')]
    procedure SaveAtCloseRaises()
    var E: Record "RR Entry";
    begin
        E."No." := 1; E.Canceled := true; E.Insert();
        asserterror Page.RunModal(Page::"RR Entries", E);
    end;
    [ModalPageHandler]
    procedure EditHandler(var P: TestPage "RR Entries")
    begin
        P.Code.SetValue('X');
    end;
}
"#;
    let o = al_testkit::outcomes_in(src, "RR Save Tests");
    assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "{o:#?}");
}

/// Issue 7414: a bare read of `UseRequestPage` in a report trigger is a read, not an assignment. It is no longer refused:
/// in a running report it answers whether that run showed its request page (corpus
/// corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetFalse_Run, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetFalse_RunModal, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunFalse, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunModalFalse, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_Run_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetTrue_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunTrue_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunModalTrue_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_RunModal_RequestPageCancel, corpus:"RPT UseRp Read Tests"/UseRp_Read_ExecuteEmptyParameters, corpus:"RPT UseRp Read Tests"/UseRp_Read_RunRequestPageThenExecute, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_VariableDefault_RunModal, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_StaticRunTrue, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_VariableSetTrue_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/OkHandlerA, corpus:"RPT UseRp Read Tests"/CancelHandlerA, PR 7815), so after `UseRequestPage(false)` the
/// report's own `Error` ends the test.
#[test]
fn issue_7414_bare_use_request_page_read_is_not_called_unassignable() {
    let src = r#"
table 50410 "RR Header" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
report 50411 "RR Batch"
{
    ProcessingOnly = true;
    dataset { dataitem(H; "RR Header") { } }
    trigger OnPreReport()
    begin
        if not UseRequestPage then
            Error('no request page');
    end;
}
codeunit 50412 "RR Batch Tests"
{
    Subtype = Test;
    [Test]
    procedure RunIt()
    var B: Report "RR Batch";
    begin
        B.UseRequestPage(false);
        B.Run();
    end;
}
"#;
    let o = al_testkit::outcomes_in(src, "RR Batch Tests");
    assert!(
        matches!(o.as_slice(), [(_, Outcome::Fail(m))] if m == "no request page"),
        "{o:#?}"
    );
}

/// Issue 7362: a part linked through `Provider` to another part, both with a source table. When the provider part is not among
/// the open parts (here its Visible expression hid it), the reason must say so, not that a page has no source table.
#[test]
fn issue_7362_provider_linked_part_does_not_blame_a_missing_source_table() {
    let src = r#"
table 50420 "RR Host" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 50421 "RR Assign" { fields { field(1; "No."; Code[10]) { } field(2; "Doc No."; Code[10]) { } } keys { key(PK; "No.", "Doc No.") { } } }
table 50422 "RR Data" { fields { field(1; "Doc No."; Code[10]) { } field(2; Val; Text[20]) { } } keys { key(PK; "Doc No.") { } } }
page 50423 "RR Assign Part" { PageType = ListPart; SourceTable = "RR Assign"; layout { area(Content) { repeater(R) { field("Doc No."; Rec."Doc No.") { } } } } }
page 50424 "RR Data Part" { PageType = ListPart; SourceTable = "RR Data"; layout { area(Content) { repeater(R) { field(Val; Rec.Val) { } } } } }
page 50425 "RR Host Card"
{
    PageType = ListPlus; SourceTable = "RR Host"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("No."; Rec."No.") { } } area(FactBoxes) { part(Base; "RR Data Part") { } } }
}
pageextension 50426 "RR Host Ext" extends "RR Host Card"
{
    layout
    {
        addfirst(FactBoxes)
        {
            part(Assign; "RR Assign Part") { SubPageLink = "No." = field("No."); Visible = ShowAssign; }
            part(Data; "RR Data Part") { Provider = Assign; SubPageLink = "Doc No." = field("Doc No."); }
        }
    }
    var ShowAssign: Boolean;
}
codeunit 50427 "RR Provider Tests"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('HostHandler')]
    procedure OpenIt()
    var H: Record "RR Host"; A: Record "RR Assign"; D: Record "RR Data";
    begin
        H."No." := 'H1'; H.Insert();
        A."No." := 'H1'; A."Doc No." := 'D1'; A.Insert();
        D."Doc No." := 'D1'; D.Val := 'V'; D.Insert();
        Page.RunModal(Page::"RR Host Card", H);
        Error('stop');
    end;
    [ModalPageHandler]
    procedure HostHandler(var P: TestPage "RR Host Card")
    begin
        P.OK().Invoke();
    end;
}
"#;
    // Parts hidden by a Visible expression follow their Provider now (corpus:"LT PV Provider Matrix"), so the test runs to its
    // own Error('stop'); whatever it ends as, no refusal may blame a missing source table.
    for (test, outcome) in al_testkit::outcomes_in(src, "RR Provider Tests") {
        if let Outcome::NotRun(r) = outcome {
            assert!(!r.contains("without a source table"), "{test}: {r}");
        }
    }
}
