//! A static `Page.Run` / `Page.RunModal` of a List without a source table is answered only for the call shapes corpus PR 2024
//! measured (`pages/sourceless_list_call.rs`): the arguments as the call site declares them and who closed the page. Every
//! other shape keeps what main did: its own answer, or, where main panicked in the hand-back, a refusal that names the cause
//! (al-runner pull request 10434, review round 2 of the bot, findings 1 to 4).

use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
namespace SLN;
table 50900 "SL Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 50901 "SL Unset" { PageType = List; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50902 "SL False" { PageType = List; ApplicationArea = All; UsageCategory = None; Editable = false; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
codeunit 50903 T
{
    Subtype = Test;
    var Mode: Text;
    [ModalPageHandler] procedure HF(var P: TestPage "SL False") begin if Mode = 'OK' then P.OK().Invoke(); if Mode = 'Cancel' then P.Cancel().Invoke(); end;
    [ModalPageHandler] procedure HU(var P: TestPage "SL Unset") begin P.OK().Invoke(); end;
    [PageHandler] procedure PU(var P: TestPage "SL Unset") begin end;

    // Controls: the measured cells.
    [Test] [HandlerFunctions('HF')]
    procedure C1_False_Id_OK() var Act: Action; begin Mode := 'OK'; Act := Page.RunModal(Page::"SL False"); if Act <> Action::LookupOK then Error('action %1', Act); end;
    [Test] [HandlerFunctions('HF')]
    procedure C2_False_Id_Cancel() var Act: Action; begin Mode := 'Cancel'; Act := Page.RunModal(Page::"SL False"); if Act <> Action::LookupCancel then Error('action %1', Act); end;
    [Test]
    procedure C3_Unset_IdRec_Mismatch() var Row: Record "SL Row"; Act: Action; begin asserterror Act := Page.RunModal(Page::"SL Unset", Row); if GetLastErrorCode() <> 'TableIdMismatch' then Error('code %1 %2', GetLastErrorCode(), GetLastErrorText()); end;

    // Finding 1: the page named by its name.
    [Test] [HandlerFunctions('HF')]
    procedure H1_False_Name_OK() var Act: Action; begin Mode := 'OK'; Act := Page.RunModal('SLN.SL False'); end;
    // Finding 2: record overloads on the read-only List.
    [Test] [HandlerFunctions('HF')]
    procedure H2_False_TempRec_OK() var Row: Record "SL Row" temporary; Act: Action; begin Mode := 'OK'; Act := Page.RunModal(Page::"SL False", Row); end;
    [Test] [HandlerFunctions('HF')]
    procedure H2_False_FilteredRec_Cancel() var Row: Record "SL Row"; Act: Action; begin Mode := 'Cancel'; Row.SetRange(Id, 1); Act := Page.RunModal(Page::"SL False", Row); end;
    [Test] [HandlerFunctions('HF')]
    procedure H2_False_VariantRecRef_OK() var Ref: RecordRef; V: Variant; Act: Action; begin Mode := 'OK'; Ref.Open(Database::"SL Row"); V := Ref; Act := Page.RunModal(Page::"SL False", V); end;
    // Finding 3: the handler invokes nothing, the platform closes the page.
    [Test] [HandlerFunctions('HF')]
    procedure H3_False_Id_HandlerInvokesNothing() var Act: Action; begin Mode := 'None'; Act := Page.RunModal(Page::"SL False"); end;
    // Finding 4: a Variant that holds a Record is no Record variable: main's answer (the page opens), no TableIdMismatch.
    [Test] [HandlerFunctions('HU')]
    procedure H4_Unset_VariantRecord_RunModal() var Row: Record "SL Row"; V: Variant; Act: Action; begin V := Row; Act := Page.RunModal(Page::"SL Unset", V); if Act <> Action::LookupOK then Error('action %1', Act); end;
    [Test] [HandlerFunctions('PU')]
    procedure H4_Unset_VariantRecord_Run() var Row: Record "SL Row"; V: Variant; begin V := Row; Page.Run(Page::"SL Unset", V); end;
}
"#;

const HAND_BACK: &str = "the hand-back of Page.RunModal over a page without a source table";

fn outcome(of: &[(String, Outcome)], name: &str) -> Outcome {
    of.iter()
        .find(|(n, _)| n == name)
        .unwrap_or_else(|| panic!("no test {name} in {of:?}"))
        .1
        .clone()
}

fn refused_hand_back(of: &[(String, Outcome)], name: &str) {
    let got = outcome(of, name);
    assert!(
        matches!(&got, Outcome::NotRun(r) if r.contains(HAND_BACK)),
        "{name}: {got:?}"
    );
}

#[test]
fn the_measured_cells_are_served() {
    let got = outcomes_in(SRC, "T");
    for name in ["C1_False_Id_OK", "C2_False_Id_Cancel", "C3_Unset_IdRec_Mismatch"] {
        assert_eq!(outcome(&got, name), Outcome::Pass, "{name}");
    }
}

#[test]
fn a_page_name_does_not_get_the_numeric_id_hand_back() {
    refused_hand_back(&outcomes_in(SRC, "T"), "H1_False_Name_OK");
}

#[test]
fn a_record_overload_does_not_get_the_no_record_hand_back() {
    let got = outcomes_in(SRC, "T");
    for name in [
        "H2_False_TempRec_OK",
        "H2_False_FilteredRec_Cancel",
        "H2_False_VariantRecRef_OK",
    ] {
        refused_hand_back(&got, name);
    }
}

#[test]
fn a_page_the_platform_closed_does_not_get_the_explicit_close_hand_back() {
    refused_hand_back(&outcomes_in(SRC, "T"), "H3_False_Id_HandlerInvokesNothing");
}

#[test]
fn a_variant_that_holds_a_record_keeps_mains_answer() {
    let got = outcomes_in(SRC, "T");
    for name in ["H4_Unset_VariantRecord_RunModal", "H4_Unset_VariantRecord_Run"] {
        assert_eq!(outcome(&got, name), Outcome::Pass, "{name}");
    }
}
