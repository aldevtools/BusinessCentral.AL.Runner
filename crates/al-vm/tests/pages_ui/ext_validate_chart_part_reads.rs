//! `Visible()` and `Editable()` of a chart CardPart another app's page extension adds, and of lines columns that declare
//! AutoFormatType, before a TestPage sets a control bound to a page variable (al-runner issue 10470). Corpus PR 2661
//! (pages/extensions/ModifyVariableControlLoadPartReads.al, the tests ModifyVariableControl_AfterChartPartReads_*) measures
//! that the read runs no trigger and the SetValue after it runs what it runs without it; the pass runs through assumption
//! `ext-validate-variable-control-after-chart-part-reads`. The refused routes a handler test needs are in
//! tests/neighbors/10470-widen-part-reads.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::{AppSource, Built, text};

const PAGES: &str = r#"
table 50900 "CPR Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50901 "CPR Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Capacity; Decimal) { }
        field(3; Load; Decimal) { }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }

    procedure FillLines()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec."Line No." := 1; Rec.Capacity := 8; Rec.Insert();
        Rec.FindFirst();
    end;
}

enum 50902 "CPR Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Month) { Caption = 'Month'; }
}

codeunit 50903 "CPR Log"
{
    SingleInstance = true;
    var Entries: Text; PartEntries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
    procedure AddPart(Entry: Text) begin PartEntries += Entry + ';'; end;
    procedure TakePart(): Text var R: Text; begin R := PartEntries; PartEntries := ''; exit(R); end;
}

page 50904 "CPR Lines"
{
    Caption = 'Lines'; DeleteAllowed = false; Editable = false; InsertAllowed = false; LinksAllowed = false;
    PageType = ListPart; SaveValues = true; SourceTable = "CPR Line"; SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage() begin Log.AddPart('lines.OnOpenPage'); Rec.FillLines(); end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.AddPart('lines.OnFindRecord'); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin Log.AddPart('lines.OnNextRecord'); exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin Log.AddPart('lines.OnAfterGetRecord'); end;
    var Log: Codeunit "CPR Log";
}

page 50905 "CPR ListPlus"
{
    PageType = ListPlus; SourceTable = "CPR Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy'); end; }
            }
            part(Lines; "CPR Lines") { ApplicationArea = All; }
        }
    }
    var Log: Codeunit "CPR Log";
    protected var ViewBy: Enum "CPR Period";
}
"#;

const EXTENSIONS: &str = r#"
controladdin "CPR AddIn"
{
    Scripts = 'script.js';
    event Ready();
}

table 50910 "CPR Buffer"
{
    TableType = Temporary;
    fields { field(1; "Line No."; Integer) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

page 50911 "CPR Card"
{
    ApplicationArea = All; Editable = false; Extensible = true; PageType = CardPart; SourceTable = "CPR Buffer"; UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart; "CPR AddIn") { ApplicationArea = All; trigger Ready() begin Log.AddPart('card.Ready'); end; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Refresh) { ApplicationArea = All; trigger OnAction() begin Log.AddPart('card.Refresh'); end; }
        }
    }
    var
        Log: Codeunit "CPR Log";
        StatusText: Text[250];
}

page 50912 "CPR Editable Card"
{
    ApplicationArea = All; Extensible = true; PageType = CardPart; SourceTable = "CPR Buffer"; UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart; "CPR AddIn") { ApplicationArea = All; trigger Ready() begin Log.AddPart('card.Ready'); end; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Refresh) { ApplicationArea = All; trigger OnAction() begin Log.AddPart('card.Refresh'); end; }
        }
    }
    var
        Log: Codeunit "CPR Log";
        StatusText: Text[250];
}

page 50913 "CPR NoActions Card"
{
    ApplicationArea = All; Editable = false; Extensible = true; PageType = CardPart; SourceTable = "CPR Buffer"; UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart; "CPR AddIn") { ApplicationArea = All; trigger Ready() begin Log.AddPart('card.Ready'); end; }
        }
    }
    var
        Log: Codeunit "CPR Log";
        StatusText: Text[250];
}

page 50914 "CPR Normal Card"
{
    ApplicationArea = All; Editable = false; Extensible = true; PageType = CardPart; SourceTable = "CPR Line"; UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart; "CPR AddIn") { ApplicationArea = All; trigger Ready() begin Log.AddPart('card.Ready'); end; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Refresh) { ApplicationArea = All; trigger OnAction() begin Log.AddPart('card.Refresh'); end; }
        }
    }
    var
        Log: Codeunit "CPR Log";
        StatusText: Text[250];
}

pageextension 50920 "CPR ListPlus Ext" extends "CPR ListPlus"
{
    layout
    {
        modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy'); end; }
        addlast(Content)
        {
            part(Card; "CPR Card") { ApplicationArea = All; Visible = Flag; }
            part(EditableCard; "CPR Editable Card") { ApplicationArea = All; Visible = Flag; }
            part(NoActionsCard; "CPR NoActions Card") { ApplicationArea = All; Visible = Flag; }
            part(NormalCard; "CPR Normal Card") { ApplicationArea = All; Visible = Flag; }
        }
    }
    trigger OnOpenPage() begin Flag := Way.ExtensionsWay(); end;
    var Log: Codeunit "CPR Log"; Way: Codeunit "CPR Way"; Flag: Boolean;
}

pageextension 50921 "CPR Lines Ext" extends "CPR Lines"
{
    layout
    {
        addafter(Capacity)
        {
            field(ExtQty; ExtQty) { ApplicationArea = All; AutoFormatType = 0; Visible = Flag; }
            field(ExtMoney; ExtQty) { ApplicationArea = All; AutoFormatType = 2; Visible = Flag; }
        }
    }
    trigger OnOpenPage() begin Log.AddPart('linesext.OnOpenPage'); Flag := Way.ExtensionsWay(); end;
    trigger OnAfterGetRecord() begin Log.AddPart('linesext.OnAfterGetRecord'); end;
    var Log: Codeunit "CPR Log"; Way: Codeunit "CPR Way"; Flag: Boolean; ExtQty: Decimal;
}

codeunit 50922 "CPR Way"
{
    SingleInstance = true;
    var Way: Boolean;
    procedure SetExtensionsWay(NewWay: Boolean) begin Way := NewWay; end;
    procedure ExtensionsWay(): Boolean begin exit(Way); end;
}

codeunit 50923 C
{
    var Log: Codeunit "CPR Log"; Way: Codeunit "CPR Way";

    local procedure Answer(Value: Boolean): Text
    begin
        if Value then exit('true;');
        exit('false;');
    end;

    local procedure Row()
    var R: Record "CPR Row";
    begin
        R."No." := 'ROW';
        if R.Insert() then;
    end;

    // The read's answer, the part triggers the read ran, the validate triggers of the SetValue, then the part triggers it ran.
    local procedure Finish(var P: TestPage "CPR ListPlus"; Read: Text): Text
    var AtRead: Text; Set: Text;
    begin
        AtRead := Log.TakePart();
        P.ViewBy.SetValue(Enum::"CPR Period"::Month);
        Set := Log.Take() + P.ViewBy.Value();
        exit(Read + '[' + AtRead + ']' + Set + '[' + Log.TakePart() + ']');
    end;

    local procedure Columns(Flag: Boolean): Text
    var P: TestPage "CPR ListPlus";
    begin
        Way.SetExtensionsWay(Flag); Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Lines.ExtQty.Visible()) + Answer(P.Lines.ExtMoney.Visible())));
    end;

    procedure ColumnsHidden(): Text begin exit(Columns(false)); end;
    procedure ColumnsShown(): Text begin exit(Columns(true)); end;

    local procedure Chart(Flag: Boolean): Text
    var P: TestPage "CPR ListPlus";
    begin
        Way.SetExtensionsWay(Flag); Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Card.Visible())));
    end;

    procedure ChartHidden(): Text begin exit(Chart(false)); end;
    procedure ChartShown(): Text begin exit(Chart(true)); end;

    procedure EditableCardOpenEdit(): Text
    var P: TestPage "CPR ListPlus";
    begin
        Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.EditableCard.Editable())));
    end;

    procedure EditableCardOpenView(): Text
    var P: TestPage "CPR ListPlus";
    begin
        Row(); P.OpenView(); Log.TakePart();
        exit(Finish(P, Answer(P.EditableCard.Editable())));
    end;

    procedure EmptyTable(): Text
    var P: TestPage "CPR ListPlus"; R: Record "CPR Row";
    begin
        R.DeleteAll(); P.OpenEdit();
        exit(Finish(P, Answer(P.Card.Visible())));
    end;

    procedure NoActionsEditable(): Text
    var P: TestPage "CPR ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(Finish(P, Answer(P.NoActionsCard.Editable())));
    end;

    procedure NormalEditable(): Text
    var P: TestPage "CPR ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(Finish(P, Answer(P.NormalCard.Editable())));
    end;
}
"#;

fn run(routine: &str) -> (Result<String, Signal>, bool) {
    let pages = AppSource {
        id: "pages".into(),
        name: "pages".into(),
        dependencies: vec![],
        files: vec![("pages.al".into(), PAGES.into())],
    };
    let extensions = AppSource {
        id: "extensions".into(),
        name: "extensions".into(),
        dependencies: vec!["pages".into()],
        files: vec![("extensions.al".into(), EXTENSIONS.into())],
    };
    let built = Built::new(al_testkit::compile_apps(vec![pages, extensions]));
    assumptions::clear_hits();
    let mut built = built;
    let out = built.run_in("C", routine).map(|v| text(Ok(v)));
    let hit = assumptions::take_hits().contains(&Assumption::ExtValidateVariableControlAfterChartPartReads);
    (out, hit)
}

/// ModifyVariableControlLoadPartReads.al, ModifyVariableControl_AfterChartPartReads_OpenEdit_VisibleOfAddedVariableColumn,
/// _OpenEdit_VisibleOfChart, _OpenEdit_EditableOfCardEditable, _OpenView_AllReads and their _FlagTrue_ cells: the read answers
/// what the column or card declares, runs no trigger, and the SetValue runs the page's OnValidate, the extension's
/// OnAfterValidate and no part trigger.
#[test]
fn a_read_of_a_chart_card_or_a_formatted_column_before_the_set_value_changes_nothing() {
    let set = "page.ViewBy;ext.after.ViewBy;Month[]";
    for (routine, read) in [
        ("ColumnsHidden", "false;false;"),
        ("ColumnsShown", "true;true;"),
        ("ChartHidden", "false;"),
        ("ChartShown", "true;"),
        ("EditableCardOpenEdit", "true;"),
        ("EditableCardOpenView", "false;"),
    ] {
        match run(routine) {
            (Ok(got), true) => assert_eq!(got, format!("{read}[]{set}"), "{routine}"),
            other => panic!("{routine}: expected a flagged result, got {other:?}"),
        }
    }
}

/// Not measured, so refused as on main: a host with no row, and `Editable()` of a card without actions or over a normal table.
#[test]
fn chart_card_reads_the_probe_does_not_measure_are_still_refused() {
    for routine in ["EmptyTable", "NoActionsEditable", "NormalEditable"] {
        match run(routine) {
            (Err(Signal::Unsupported(why)), false) => assert!(
                why.contains("on a control bound to a variable (not pinned)"),
                "{routine}: {why}"
            ),
            other => panic!("{routine}: expected a refusal, got {other:?}"),
        }
    }
}
