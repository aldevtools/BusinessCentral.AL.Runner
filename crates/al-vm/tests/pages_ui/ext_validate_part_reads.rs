//! `Visible()` and `Editable()` of a part, or of a column of a part, before a TestPage sets a control bound to a page variable
//! of a ListPlus page that a pageextension's `modify()` gives an OnAfterValidate trigger (al-runner issue 10400). Corpus PR
//! 2006 (pages/extensions/ModifyVariableControlPartReads.al, the tests ModifyVariableControl_AfterPartReads_*) measures that
//! the read runs no trigger and the SetValue runs what it runs without it; the pass runs through assumption
//! `ext-validate-variable-control-after-part-reads` (al-vm pages/ext_validate_part_reads.rs). Here are served cells, and the
//! shapes the probe does not measure, which stay refused.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 50820 "EVP Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50821 "EVP Line"
{
    fields { field(1; "Line No."; Integer) { } field(2; Capacity; Decimal) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

enum 50822 "EVP Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Week) { Caption = 'Week'; }
    value(2; Month) { Caption = 'Month'; }
}

codeunit 50823 "EVP Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}

table 50832 "EVP Temp Line"
{
    TableType = Temporary;
    fields { field(1; "Line No."; Integer) { } field(2; Capacity; Decimal) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

page 50833 "EVP Temp Lines"
{
    PageType = ListPart; SourceTable = "EVP Temp Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }
}

page 50834 "EVP Temp Card"
{
    PageType = CardPart; SourceTable = "EVP Temp Line"; SourceTableTemporary = true;
    layout { area(Content) { field(Capacity; Rec.Capacity) { ApplicationArea = All; } } }
}

page 50824 "EVP Lines"
{
    PageType = ListPart; SourceTable = "EVP Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }
}

page 50825 "EVP Card"
{
    PageType = CardPart; SourceTable = "EVP Line"; SourceTableTemporary = true;
    layout { area(Content) { field(Capacity; Rec.Capacity) { ApplicationArea = All; } } }
}

// A ListPart with code of its own: not a part the probe reads.
page 50826 "EVP Coded Lines"
{
    PageType = ListPart; SourceTable = "EVP Line";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }
    trigger OnAfterGetRecord() begin end;
}

// A ListPart whose column declares Visible: not a column the probe reads.
page 50827 "EVP Shown Lines"
{
    PageType = ListPart; SourceTable = "EVP Line";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Capacity; Rec.Capacity) { ApplicationArea = All; Visible = true; } }
        }
    }
}

page 50828 "EVP ListPlus"
{
    PageType = ListPlus; SourceTable = "EVP Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
                field(Note; NoteText) { }
            }
            part(Lines; "EVP Lines") { ApplicationArea = All; }
            part(Coded; "EVP Coded Lines") { ApplicationArea = All; }
            part(Shown; "EVP Shown Lines") { ApplicationArea = All; }
            part(Linked; "EVP Lines") { ApplicationArea = All; SubPageLink = "Line No." = const(1); }
            part(TempLines; "EVP Temp Lines") { ApplicationArea = All; }
        }
    }
    var Log: Codeunit "EVP Log";
    protected var ViewBy: Enum "EVP Period"; NoteText: Text;
}

pageextension 50829 "EVP ListPlus Ext" extends "EVP ListPlus"
{
    layout
    {
        modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end; }
        addlast(Content)
        {
            part(ExtCard; "EVP Card") { ApplicationArea = All; Visible = ShowExtCard; }
            part(ExtLines; "EVP Lines") { ApplicationArea = All; }
            part(ExtTempCard; "EVP Temp Card") { ApplicationArea = All; }
        }
    }
    var Log: Codeunit "EVP Log"; ShowExtCard: Boolean;
}

page 50830 "EVP List"
{
    PageType = List; SourceTable = "EVP Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
            repeater(Rows) { field("No."; Rec."No.") { } }
            part(Lines; "EVP Lines") { ApplicationArea = All; }
        }
    }
    var Log: Codeunit "EVP Log";
    protected var ViewBy: Enum "EVP Period";
}

pageextension 50831 "EVP List Ext" extends "EVP List"
{
    layout
    {
        modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end; }
    }
    var Log: Codeunit "EVP Log";
}

codeunit 50832 C
{
    var Log: Codeunit "EVP Log";

    local procedure Rows()
    var R: Record "EVP Row"; L: Record "EVP Line";
    begin
        R."No." := 'ROW';
        if R.Insert() then;
        L."Line No." := 1;
        L.Capacity := 8;
        if L.Insert() then;
    end;

    local procedure Answer(Value: Boolean): Text
    begin
        if Value then exit('true;');
        exit('false;');
    end;

    procedure ColumnVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.Lines.Capacity.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take() + P.ViewBy.Value());
    end;

    procedure HiddenExtensionPartVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.ExtCard.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take() + P.ViewBy.Value());
    end;

    procedure PartReadsBetweenSets(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        P.ViewBy.SetValue(Enum::"EVP Period"::Week);
        Log.Take();
        Read := Answer(P.Lines.Editable()) + Answer(P.Lines.Capacity.Editable());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take() + P.ViewBy.Value());
    end;

    procedure ControlReadThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.Note.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take() + P.ViewBy.Value());
    end;

    procedure ColumnEnabledThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.Lines.Capacity.Enabled());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure ColumnValueThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := P.Lines.Capacity.Value();
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure CodedPartColumnVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.Coded.Capacity.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure ShownColumnVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.Shown.Capacity.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure LinkedPartVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.Linked.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure ExtensionPartColumnVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.ExtLines.Capacity.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure TemporaryTablePartColumnVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.TempLines.Capacity.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure TemporaryTablePartVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.TempLines.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure TemporaryTableExtensionPartVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.ExtTempCard.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure OpenNewPartVisibleThenSet(): Text
    var P: TestPage "EVP ListPlus"; Read: Text;
    begin
        Rows();
        P.OpenNew();
        Read := Answer(P.Lines.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;

    procedure ListColumnVisibleThenSet(): Text
    var P: TestPage "EVP List"; Read: Text;
    begin
        Rows();
        P.OpenEdit();
        Read := Answer(P.Lines.Capacity.Visible());
        P.ViewBy.SetValue(Enum::"EVP Period"::Month);
        exit(Read + Log.Take());
    end;
}
"#;

/// The routine's result, and whether it marked the assumption of the part reads (which never goes without the page-type one)
/// and the assumption of the reads of the page's own controls.
fn run(routine: &str) -> (Result<String, Signal>, bool, bool) {
    assumptions::clear_hits();
    let out = al_testkit::run_in(SRC, "C", routine).map(|v| text(Ok(v)));
    let hits = assumptions::take_hits();
    let part = hits.contains(&Assumption::ExtValidateVariableControlAfterPartReads);
    assert!(
        !part || hits.contains(&Assumption::ExtValidateVariableControlPageTypes),
        "{routine}: the part-read assumption marked without the page-type one"
    );
    (
        out,
        part,
        hits.contains(&Assumption::ExtValidateVariableControlAfterPropertyReads),
    )
}

fn refused(routine: &str) {
    match run(routine) {
        (Err(Signal::Unsupported(why)), false, _) => {
            assert!(
                why.contains("on a control bound to a variable (not pinned)"),
                "{routine}: {why}"
            )
        }
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

/// ModifyVariableControlPartReads.al ModifyVariableControl_AfterPartReads_ListPlus_OpenEdit_VisibleOfPartColumn,
/// _VisibleOfHiddenExtensionPart and _ReadsBetweenTwoSets (corpus PR 2006): `Visible()` of a column of the page's own
/// ListPart, `Visible()` of an extension's CardPart whose Visible is an extension variable (false), and `Editable()` of the
/// ListPart and of its column between two SetValues run no trigger; the SetValue runs the page's OnValidate, then the
/// extension's OnAfterValidate. The pass carries the part-read mark.
#[test]
fn a_read_of_a_part_or_of_its_column_before_the_set_value_changes_nothing() {
    for (routine, out) in [
        (
            "ColumnVisibleThenSet",
            "true;page.ViewBy(Month);ext.after.ViewBy(Month);Month",
        ),
        (
            "HiddenExtensionPartVisibleThenSet",
            "false;page.ViewBy(Month);ext.after.ViewBy(Month);Month",
        ),
        (
            "PartReadsBetweenSets",
            "true;true;page.ViewBy(Month);ext.after.ViewBy(Month);Month",
        ),
    ] {
        match run(routine) {
            (Ok(got), true, false) => assert_eq!(got, out, "{routine}"),
            other => panic!("{routine}: expected a result flagged by the part-read assumption, got {other:?}"),
        }
    }
}

/// A read of the page's own variable-bound control is a cell of corpus PR 1917: it does not mark the part-read assumption.
#[test]
fn a_read_of_the_pages_own_control_does_not_mark_the_part_read_assumption() {
    assert!(matches!(run("ControlReadThenSet"), (Ok(_), false, true)));
}

/// The probe reads only `Visible()` and `Editable()`, of its parts and of the own ListPart's column, on a ListPlus page:
/// `Enabled()` and the value of a column, a column of a ListPart with code or of a column that declares Visible, a part with a
/// SubPageLink, a column of an extension's part, a part or column over a table declared `TableType = Temporary` (the probe's
/// tables are normal ones; its CardPart is temporary through the page's SourceTableTemporary only), and a part read on a List
/// stay refused, as on main.
#[test]
fn part_reads_the_probe_does_not_measure_are_still_refused() {
    refused("ColumnEnabledThenSet");
    refused("ColumnValueThenSet");
    refused("CodedPartColumnVisibleThenSet");
    refused("ShownColumnVisibleThenSet");
    refused("LinkedPartVisibleThenSet");
    refused("ExtensionPartColumnVisibleThenSet");
    refused("TemporaryTablePartColumnVisibleThenSet");
    refused("TemporaryTablePartVisibleThenSet");
    refused("TemporaryTableExtensionPartVisibleThenSet");
    refused("ListColumnVisibleThenSet");
}

/// On OpenNew a single part read inserts the new host on BC (ModifyVariableControl_AfterPartReads_ListPlus_OpenNew_VisibleOfPart
/// `rows after read = 2`). The test client inserts it only for the pages corpus PR 2042 measures (`new_host_part_access.rs`); this
/// page, with page variable controls, is not one of them, so the read itself is refused, before the SetValue.
#[test]
fn a_part_read_on_a_page_opened_with_open_new_is_still_refused() {
    match run("OpenNewPartVisibleThenSet") {
        (Err(Signal::Unsupported(why)), false, _) => assert!(
            why.contains("of a part without a link or of one of its columns, the first call on it, while its host is a new, unsaved record"),
            "{why}"
        ),
        other => panic!("expected a refusal, got {other:?}"),
    }
}
