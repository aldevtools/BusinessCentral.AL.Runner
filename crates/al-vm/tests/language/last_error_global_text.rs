//! `Error(<global Text variable>)` read with `GetLastErrorText(true)`: only a read of the true form of a nonempty message marks
//! assumption `error-global-text-forms`, and the shape the corpus pins stays clean where its catch route holds
//! (corpus:"LT SN LET More Forms"/ErrorOfGlobalFieldCallAndLocalLabel_ExcludeFlag, corpus:"LT SN LET More Forms"/TryGlobalText, corpus:"LT SN LET More Forms"/TryRecordField, corpus:"LT SN LET More Forms"/TryCallResult, corpus:"LT SN LET More Forms"/TryLocalLabel, corpus:"LT SN LET More Forms"/TryLocalLabelArg, corpus:"LT SN LET More Forms"/ErrorOfGlobalFieldCallAndLocalLabel_ExcludeFlag; other
//! shapes: corpus PR 2326, `GlobalTextErrorForms.al`).

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_testkit::{run_in, text};

const HINT: &str = "Use ERROR with a text constant to improve telemetry details";

const SRC: &str = r#"
codeunit 69880 "GT Lib"
{
    var GlobalMsg: Text; Code20: Code[20];

    procedure RaiseAssign() begin GlobalMsg := 'assigned'; Error(GlobalMsg); end;
    procedure RaiseNoAssign() begin Error(GlobalMsg); end;
    procedure RaiseCodeVariable() begin Code20 := 'CODEVAL'; Error(Code20); end;
    procedure RaiseOperands() begin GlobalMsg := 'a %1 b %2 c %3 d %4 e %5'; Error(GlobalMsg, 7, 'x', 1.5, 20261231D, true); end;
    procedure RaiseCodeOperand() var Op: Code[10]; begin GlobalMsg := 'a %1'; Op := 'ABC'; Error(GlobalMsg, Op); end;
    procedure True(): Text begin exit(GetLastErrorText(true)); end;
    procedure Retained() begin GlobalMsg := 'retained'; end;
    [TryFunction] procedure TryNoAssign() begin Error(GlobalMsg); end;
}

codeunit 69881 "GT Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var GlobalMsg: Text;

    [TryFunction]
    local procedure TryGlobalText() begin GlobalMsg := 'try'; Error(GlobalMsg); end;

    [TryFunction]
    local procedure TryNoAssign() begin Error(GlobalMsg); end;

    procedure PinnedUsed(): Text begin if not TryGlobalText() then exit(GetLastErrorText(true)); end;
    procedure PinnedUsedFalse(): Text begin if not TryGlobalText() then exit(GetLastErrorText(false)); end;
    procedure PinnedDiscardedUnderAsserterror(): Text begin asserterror TryGlobalText(); exit(GetLastErrorText(true)); end;
    procedure RetainedUsed(): Text begin GlobalMsg := 'retained'; if not TryNoAssign() then exit(GetLastErrorText(true)); end;
}

table 69883 "GT Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
    var GlobalMsg: Text;
    trigger OnInsert() begin GlobalMsg := 'ins'; Error(GlobalMsg); end;
    trigger OnModify() begin GlobalMsg := 'mod'; Error(GlobalMsg); end;
}

codeunit 69882 "GT Callers"
{
    procedure ViaInsert(): Text var R: Record "GT Row"; begin asserterror R.Insert(true); exit(GetLastErrorText(true)); end;
    procedure ViaModifyAll(): Text var R: Record "GT Row"; begin R.Id := 1; R.Insert(false); asserterror R.ModifyAll(Name, 'x', true); exit(GetLastErrorText(true)); end;
    procedure Direct(): Text var L: Codeunit "GT Lib"; begin asserterror L.RaiseAssign(); exit(GetLastErrorText(true)); end;
    procedure False_(): Text var L: Codeunit "GT Lib"; begin asserterror L.RaiseAssign(); exit(GetLastErrorText(false)); end;
    procedure Code_(): Text var L: Codeunit "GT Lib"; begin asserterror L.RaiseAssign(); exit(GetLastErrorCode()); end;
    procedure Empty(): Text var L: Codeunit "GT Lib"; begin asserterror L.RaiseNoAssign(); exit(GetLastErrorText(true)); end;
    procedure CodeVariable(): Text var L: Codeunit "GT Lib"; begin asserterror L.RaiseCodeVariable(); exit(GetLastErrorText(true)); end;
    procedure Operands(): Text var L: Codeunit "GT Lib"; begin asserterror L.RaiseOperands(); exit(GetLastErrorText(true)); end;
    procedure CodeOperand(): Text var L: Codeunit "GT Lib"; begin asserterror L.RaiseCodeOperand(); exit(GetLastErrorText(true)); end;
    procedure LibraryTryRetained(): Text var L: Codeunit "GT Lib"; begin L.Retained(); if not L.TryNoAssign() then exit(GetLastErrorText(true)); end;
}
"#;

fn run(object: &str, routine: &str) -> (Result<al_builtins::value::Value, Signal>, Vec<Assumption>) {
    clear_hits();
    let r = run_in(SRC, object, routine);
    (r, take_hits())
}

fn served(object: &str, routine: &str, expected: &str, hits: &[Assumption]) {
    let (r, h) = run(object, routine);
    assert_eq!(text(r), expected, "{routine}");
    assert_eq!(h, hits, "{routine}");
}

const FORMS: &[Assumption] = &[Assumption::ErrorGlobalTextForms];

#[test]
fn the_true_read_of_a_nonempty_message_answers_the_hint_and_marks_the_entry() {
    served("GT Callers", "Direct", HINT, FORMS);
    served("GT Callers", "CodeVariable", HINT, FORMS);
    served("GT Callers", "Operands", HINT, FORMS);
    served("GT Callers", "LibraryTryRetained", HINT, FORMS);
}

#[test]
fn a_read_that_does_not_use_the_origin_stays_clean() {
    served("GT Callers", "False_", "assigned", &[]);
    served("GT Callers", "Code_", "Dialog", &[]);
    served("GT Callers", "Empty", "", &[]);
}

#[test]
fn the_pinned_shape_is_clean_where_its_try_function_catches_and_flagged_elsewhere() {
    served("GT Test", "PinnedUsed", HINT, &[]);
    served("GT Test", "PinnedUsedFalse", "try", &[]);
    // The error leaves the TryFunction called as a statement and an outer asserterror catches it; the message was retained.
    served("GT Test", "PinnedDiscardedUnderAsserterror", HINT, FORMS);
    served("GT Test", "RetainedUsed", HINT, FORMS);
}

#[test]
fn an_operand_of_an_unmeasured_type_keeps_the_refusal() {
    let (r, h) = run("GT Callers", "CodeOperand");
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
    assert!(h.is_empty());
}

#[test]
fn an_error_leaves_only_the_builtins_the_cells_measured_with_its_mark() {
    // Insert is measured (table OnInsert); ModifyAll is a boundary no cell reached: main's refusal stays, no mark.
    served("GT Callers", "ViaInsert", HINT, FORMS);
    let (r, h) = run("GT Callers", "ViaModifyAll");
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
    assert!(h.is_empty());
}
