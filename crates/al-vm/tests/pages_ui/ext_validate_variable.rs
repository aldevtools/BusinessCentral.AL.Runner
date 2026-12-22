//! OnBeforeValidate and OnAfterValidate of a pageextension `modify` on a control bound to a page variable (al-runner issues
//! 7372 and 9956). The Card opened by the test is pinned by corpus:"W2 Ext Tests"/Validate_VariableControl, corpus:"W2 Ext Tests"/Validate_VariableControlWithoutOwnTrigger and the
//! StandardDialog without a source table by corpus:"PAG ModVar Tests". The other page types and routes
//! run through assumption `ext-validate-variable-control-page-types`, measured by corpus PR 1822
//! (pages/extensions/ModifyVariableControlPageTypes.al): the extensions' OnBeforeValidate in extension order, the control's own
//! OnValidate, the extensions' OnAfterValidate in extension order. `Editable()` and `Visible()` reads of such a control before
//! the SetValue run through assumption `ext-validate-variable-control-after-property-reads`, measured by corpus PR 1917
//! (pages/extensions/ModifyVariableControlPageTypes.al, the tests ModifyVariableControl_AfterReads_*; al-runner issue 10254). Here are a cell of each kind and the
//! shapes that stay refused, which the probes do not measure.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 50800 "EVV Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

enum 50801 "EVV Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Week) { Caption = 'Week'; }
    value(2; Month) { Caption = 'Month'; }
}

codeunit 50802 "EVV Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}

page 50803 "EVV ListPlus"
{
    PageType = ListPlus; SourceTable = "EVV Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
                field(Locked; LockedText) { Editable = false; }
                field(Hidden; HiddenText) { Visible = false; }
            }
        }
    }
    var Log: Codeunit "EVV Log";
    protected var ViewBy: Enum "EVV Period"; LockedText: Text; HiddenText: Text;
}

pageextension 50804 "EVV ListPlus Low" extends "EVV ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('low.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('low.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "EVV Log";
}

pageextension 50805 "EVV ListPlus High" extends "EVV ListPlus"
{
    layout { modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('high.after.ViewBy(' + Format(ViewBy) + ')'); end; } }
    var Log: Codeunit "EVV Log";
}

page 50806 "EVV List"
{
    PageType = List; SourceTable = "EVV Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
            repeater(Rows) { field("No."; Rec."No.") { } }
        }
    }
    var Log: Codeunit "EVV Log";
    protected var ViewBy: Enum "EVV Period";
}

pageextension 50807 "EVV List Ext" extends "EVV List"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "EVV Log";
}

page 50808 "EVV Dialog"
{
    PageType = StandardDialog; SourceTable = "EVV Row";
    layout
    {
        area(Content)
        {
            field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
        }
    }
    var Log: Codeunit "EVV Log";
    protected var ViewBy: Enum "EVV Period";
}

pageextension 50809 "EVV Dialog Ext" extends "EVV Dialog"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "EVV Log";
}

page 50810 "EVV Card"
{
    PageType = Card; SourceTable = "EVV Row";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
        }
    }
    var Log: Codeunit "EVV Log";
    protected var ViewBy: Enum "EVV Period";
}

pageextension 50811 "EVV Card Ext" extends "EVV Card"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnBeforeValidate() begin Log.Add('ext.before.ViewBy(' + Format(ViewBy) + ')'); end;
            trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end;
        }
    }
    var Log: Codeunit "EVV Log";
}

// A ListPlus page without a source table: the probe's pages all have one.
page 50812 "EVV Bare ListPlus"
{
    PageType = ListPlus;
    layout
    {
        area(Content)
        {
            field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
        }
    }
    var Log: Codeunit "EVV Log";
    protected var ViewBy: Enum "EVV Period";
}

pageextension 50813 "EVV Bare ListPlus Ext" extends "EVV Bare ListPlus"
{
    layout { modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end; } }
    var Log: Codeunit "EVV Log";
}

codeunit 50814 C
{
    var Log: Codeunit "EVV Log";

    local procedure Row()
    var R: Record "EVV Row";
    begin
        R."No." := 'ROW';
        if R.Insert() then;
    end;

    procedure ListPlusOpenEdit(): Text
    var P: TestPage "EVV ListPlus";
    begin
        Row();
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take() + P.ViewBy.Value());
    end;

    procedure ListOpenEdit(): Text
    var P: TestPage "EVV List";
    begin
        Row();
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take() + P.ViewBy.Value());
    end;

    procedure DialogOpenEdit(): Text
    var P: TestPage "EVV Dialog";
    begin
        Row();
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take() + P.ViewBy.Value());
    end;

    procedure CardOpenEdit(): Text
    var P: TestPage "EVV Card";
    begin
        Row();
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take() + P.ViewBy.Value());
    end;

    procedure ListOpenNew(): Text
    var P: TestPage "EVV List";
    begin
        Row();
        P.OpenNew();
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take());
    end;

    procedure ListPlusEditableThenSet(): Text
    var P: TestPage "EVV ListPlus";
    begin
        Row();
        P.OpenEdit();
        Log.Take();
        if not P.ViewBy.Editable() then exit('not editable');
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take() + P.ViewBy.Value());
    end;

    procedure ListPlusLockedEditableThenSet(): Text
    var P: TestPage "EVV ListPlus";
    begin
        Row();
        P.OpenEdit();
        Log.Take();
        if P.Locked.Editable() then exit('editable');
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take() + P.ViewBy.Value());
    end;

    procedure ListPlusHiddenVisibleThenSet(): Text
    var P: TestPage "EVV ListPlus"; Answer: Boolean;
    begin
        Row();
        P.OpenEdit();
        Log.Take();
        asserterror Answer := P.Hidden.Visible();
        if GetLastErrorCode() <> 'TestFieldNotFound' then exit(GetLastErrorCode());
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take() + P.ViewBy.Value());
    end;

    procedure ListPlusHiddenEditableThenSet(): Text
    var P: TestPage "EVV ListPlus"; Answer: Boolean;
    begin
        Row();
        P.OpenEdit();
        asserterror Answer := P.Hidden.Editable();
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take());
    end;

    procedure ListVisibleBetweenSets(): Text
    var P: TestPage "EVV List";
    begin
        Row();
        P.OpenEdit();
        P.ViewBy.SetValue(Enum::"EVV Period"::Week);
        Log.Take();
        if not P.ViewBy.Visible() then exit('not visible');
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take() + P.ViewBy.Value());
    end;

    procedure ListPlusEnabledThenSet(): Text
    var P: TestPage "EVV ListPlus";
    begin
        Row();
        P.OpenEdit();
        if not P.ViewBy.Enabled() then exit('not enabled');
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take());
    end;

    procedure ListPlusPageEditableThenSet(): Text
    var P: TestPage "EVV ListPlus";
    begin
        Row();
        P.OpenEdit();
        if not P.Editable() then exit('not editable');
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take());
    end;

    procedure ListRecFieldEditableThenSet(): Text
    var P: TestPage "EVV List";
    begin
        Row();
        P.OpenEdit();
        if not P."No.".Editable() then exit('not editable');
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take());
    end;

    procedure BareListPlusOpenEdit(): Text
    var P: TestPage "EVV Bare ListPlus";
    begin
        P.OpenEdit();
        P.ViewBy.SetValue(Enum::"EVV Period"::Month);
        exit(Log.Take());
    end;
}
"#;

/// The routine's log and the control's value after the SetValue, and whether the run marked the page-type assumption.
fn run(routine: &str) -> (Result<String, Signal>, bool) {
    assumptions::clear_hits();
    let out = al_testkit::run_in(SRC, "C", routine).map(|v| text(Ok(v)));
    (
        out,
        assumptions::take_hits().contains(&Assumption::ExtValidateVariableControlPageTypes),
    )
}

/// The routine's result and whether it marked the assumption of the `Editable()` and `Visible()` reads before a SetValue.
fn run_reads(routine: &str) -> (Result<String, Signal>, bool) {
    assumptions::clear_hits();
    let out = al_testkit::run_in(SRC, "C", routine).map(|v| text(Ok(v)));
    let hits = assumptions::take_hits();
    let page_types = hits.contains(&Assumption::ExtValidateVariableControlPageTypes);
    let reads = hits.contains(&Assumption::ExtValidateVariableControlAfterPropertyReads);
    assert!(
        !reads || page_types,
        "{routine}: the read assumption marked without the page-type one"
    );
    (out, reads)
}

/// The result of a run that went through the assumption.
fn assumed(routine: &str) -> String {
    match run(routine) {
        (Ok(out), true) => out,
        other => panic!("{routine}: expected a flagged result, got {other:?}"),
    }
}

fn refused(routine: &str) {
    match run(routine) {
        (Err(Signal::Unsupported(why)), false) => {
            assert!(
                why.contains("on a control bound to a variable (not pinned)"),
                "{routine}: {why}"
            )
        }
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

/// ModifyVariableControlPageTypes.al:647 ModifyVariableControl_ListPlus_OpenEdit_BeforePageAfterInExtensionOrder: the
/// extensions' OnBeforeValidate, the control's own OnValidate, the extensions' OnAfterValidate in extension order, each
/// reading the new value (Low has both triggers, High OnAfterValidate alone: the reported extension of Work Center Load).
#[test]
fn a_variable_control_of_a_list_plus_runs_the_modify_triggers_around_its_own_on_validate() {
    assert_eq!(
        assumed("ListPlusOpenEdit"),
        "low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);Month"
    );
}

/// ModifyVariableControlPageTypes.al:885 (List) and :995 (StandardDialog with a source table), both opened with OpenEdit.
#[test]
fn a_variable_control_of_a_list_or_a_dialog_over_a_table_opened_with_open_edit_runs_them_too() {
    let order = "ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);Month";
    assert_eq!(assumed("ListOpenEdit"), order);
    assert_eq!(assumed("DialogOpenEdit"), order);
}

/// The Card the test opens is pinned (corpus:"W2 Ext Tests"/Validate_VariableControl, corpus:"W2 Ext Tests"/Validate_VariableControlWithoutOwnTrigger): its pass carries no mark of the assumption.
#[test]
fn the_pinned_card_runs_them_without_the_assumption() {
    match run("CardOpenEdit") {
        (Ok(out), false) => assert_eq!(
            out,
            "ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);Month"
        ),
        other => panic!("expected a clean result, got {other:?}"),
    }
}

/// The probe opens a List only with OpenEdit, and every ListPlus page it measures has a source table: the rest stays refused.
#[test]
fn unmeasured_routes_and_page_shapes_are_still_refused() {
    refused("ListOpenNew");
    refused("BareListPlusOpenEdit");
}

/// ModifyVariableControlPageTypes.al ModifyVariableControl_AfterReads_* (corpus PR 1917, al-runner issue 10254): `Editable()` or
/// `Visible()` of a control bound to a page variable, before the SetValue or between two, runs no trigger; the SetValue runs the
/// triggers it runs without the read. That holds for a control declaring `Editable = false` (..._Props_EditableFalseOnPage) and
/// after the failed `Visible()` of one declaring `Visible = false` (..._Props_VisibleFalseOnPage). The pass carries both marks.
#[test]
fn editable_or_visible_of_a_variable_control_before_the_set_value_changes_nothing() {
    for (routine, order) in [
        (
            "ListPlusEditableThenSet",
            "low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);Month",
        ),
        (
            "ListPlusLockedEditableThenSet",
            "low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);Month",
        ),
        (
            "ListPlusHiddenVisibleThenSet",
            "low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);Month",
        ),
        (
            "ListVisibleBetweenSets",
            "ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);Month",
        ),
    ] {
        match run_reads(routine) {
            (Ok(out), true) => assert_eq!(out, order, "{routine}"),
            other => panic!("{routine}: expected a result flagged by the read assumption, got {other:?}"),
        }
    }
}

/// A value read alone is a cell of corpus PR 1822: it does not mark the read assumption.
#[test]
fn a_value_read_alone_does_not_mark_the_read_assumption() {
    assert!(matches!(run_reads("ListPlusOpenEdit"), (Ok(_), false)));
}

/// The probe reads only `Editable()` and `Visible()` of controls bound to a page variable: `Enabled()`, the page's own
/// `Editable()` and a read of a control bound to a field of Rec stay refused, as on main. Of the reads that raise it measures
/// only `Visible()` of a control declared `Visible = false`: the failed `Editable()` of that control stays refused.
#[test]
fn other_property_reads_before_the_set_value_are_still_refused() {
    refused("ListPlusEnabledThenSet");
    refused("ListPlusHiddenEditableThenSet");
    refused("ListPlusPageEditableThenSet");
    refused("ListRecFieldEditableThenSet");
}
