//! `Visible()` and `Editable()` of the parts of Base Application's load pages, and of their columns, before a TestPage sets a
//! control bound to a page variable of the ListPlus host that another app's `modify()` gives an OnAfterValidate trigger
//! (al-runner issue 10470, a widening of issue 10400). The corpus probe (corpus PR 2039, pages/extensions/ModifyVariableControlLoadPartReads.al,
//! the tests ModifyVariableControl_AfterLoadPartReads_*) measures that the read runs no trigger, of the parts either, and the
//! SetValue runs what it runs without it; the pass runs through assumption `ext-validate-variable-control-after-load-part-reads`
//! (al-vm pages/ext_validate_part_reads.rs). The pages are in one app and the extensions in another, as Base Application and the
//! extending app are. Here are served cells, and neighbors the probe does not measure, which stay refused.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::{AppSource, Built, text};

/// The app of the pages: a ListPlus host with two enum page-variable controls and the load lines (the facts of page 99000888
/// "Work Center Load Lines": Editable = false, SourceTableTemporary, DeleteAllowed, InsertAllowed, LinksAllowed, SaveValues,
/// OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord, ShowCaption = false on the repeater, fields with Caption, ToolTip,
/// DecimalPlaces, AutoFormatType and OnDrillDown), extended by the other app; the same host with lines nobody extends; and
/// neighbors whose lines differ in one fact each.
const PAGES: &str = r#"
table 50860 "LPR Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50861 "LPR Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Capacity; Decimal) { }
        field(3; Available; Decimal) { }
        field(4; Load; Decimal) { }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }

    procedure FillLines()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec."Line No." := 1; Rec.Capacity := 8; Rec.Available := 5; Rec.Insert();
        Rec."Line No." := 2; Rec.Capacity := 16; Rec.Available := 12; Rec.Insert();
        Rec.FindFirst();
    end;
}

enum 50862 "LPR Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Week) { Caption = 'Week'; }
    value(2; Month) { Caption = 'Month'; }
}

codeunit 50863 "LPR Log"
{
    SingleInstance = true;
    var Entries: Text; PartEntries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
    procedure AddPart(Entry: Text) begin PartEntries += Entry + ';'; end;
    procedure TakePart(): Text var R: Text; begin R := PartEntries; PartEntries := ''; exit(R); end;
}

page 50864 "LPR Lines"
{
    Caption = 'Lines'; DeleteAllowed = false; Editable = false; InsertAllowed = false; LinksAllowed = false;
    PageType = ListPart; SaveValues = true; SourceTable = "LPR Line"; SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Caption = 'Line No.'; ToolTip = 'The line.'; }
                field(Capacity; Rec.Capacity)
                {
                    ApplicationArea = All; AutoFormatType = 0; Caption = 'Capacity'; DecimalPlaces = 0 : 5; ToolTip = 'Capacity.';
                    trigger OnDrillDown() begin Log.AddPart('lines.Capacity.OnDrillDown'); end;
                }
                field(Available; Rec.Available) { ApplicationArea = All; Caption = 'Available'; DecimalPlaces = 0 : 5; }
                field(Load; Rec.Load) { ApplicationArea = All; Caption = 'Load'; }
            }
        }
    }
    actions { }
    trigger OnOpenPage() begin Log.AddPart('lines.OnOpenPage'); Rec.FillLines(); end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.AddPart('lines.OnFindRecord'); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin Log.AddPart('lines.OnNextRecord'); exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin Log.AddPart('lines.OnAfterGetRecord'); end;
    var Log: Codeunit "LPR Log";
}

// The same facts, never extended.
page 50865 "LPR Bare Lines"
{
    Caption = 'Bare Lines'; DeleteAllowed = false; Editable = false; InsertAllowed = false; LinksAllowed = false;
    PageType = ListPart; SaveValues = true; SourceTable = "LPR Line"; SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field(Capacity; Rec.Capacity)
                {
                    ApplicationArea = All; AutoFormatType = 0; Caption = 'Capacity'; DecimalPlaces = 0 : 5; ToolTip = 'Capacity.';
                    trigger OnDrillDown() begin Log.AddPart('bare.Capacity.OnDrillDown'); end;
                }
            }
        }
    }
    trigger OnOpenPage() begin Log.AddPart('bare.OnOpenPage'); Rec.FillLines(); end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.AddPart('bare.OnFindRecord'); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin Log.AddPart('bare.OnNextRecord'); exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin Log.AddPart('bare.OnAfterGetRecord'); end;
    var Log: Codeunit "LPR Log";
}

// One trigger more than the load lines: OnAfterGetCurrRecord.
page 50866 "LPR CurrRec Lines"
{
    Caption = 'CurrRec Lines'; DeleteAllowed = false; Editable = false; InsertAllowed = false; LinksAllowed = false;
    PageType = ListPart; SaveValues = true; SourceTable = "LPR Line"; SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }
    trigger OnOpenPage() begin Rec.FillLines(); end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin end;
    trigger OnAfterGetCurrRecord() begin Log.AddPart('currrec.OnAfterGetCurrRecord'); end;
    var Log: Codeunit "LPR Log";
}

// One property less than the load lines: no Editable = false.
page 50867 "LPR Editable Lines"
{
    Caption = 'Editable Lines'; DeleteAllowed = false; InsertAllowed = false; LinksAllowed = false;
    PageType = ListPart; SaveValues = true; SourceTable = "LPR Line"; SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }
    trigger OnOpenPage() begin Rec.FillLines(); end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin end;
}

// The load lines with a page extension of their own app.
page 50868 "LPR Same App Lines"
{
    Caption = 'Same App Lines'; DeleteAllowed = false; Editable = false; InsertAllowed = false; LinksAllowed = false;
    PageType = ListPart; SaveValues = true; SourceTable = "LPR Line"; SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }
    trigger OnOpenPage() begin Rec.FillLines(); end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin end;
}

pageextension 50869 "LPR Same App Lines Ext" extends "LPR Same App Lines"
{
    layout { modify(Capacity) { Visible = not Flag; } }
    var Flag: Boolean;
}

page 50870 "LPR ListPlus"
{
    PageType = ListPlus; SourceTable = "LPR Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
                field(ViewAs; ViewAs) { trigger OnValidate() begin Log.Add('page.ViewAs(' + Format(ViewAs) + ')'); end; }
            }
            part(Lines; "LPR Lines") { ApplicationArea = All; }
        }
    }
    var Log: Codeunit "LPR Log";
    protected var ViewBy: Enum "LPR Period"; ViewAs: Enum "LPR Period";
}

page 50871 "LPR Bare ListPlus"
{
    PageType = ListPlus; SourceTable = "LPR Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('page.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
            part(Lines; "LPR Bare Lines") { ApplicationArea = All; }
            part(CurrRecLines; "LPR CurrRec Lines") { ApplicationArea = All; }
            part(EditableLines; "LPR Editable Lines") { ApplicationArea = All; }
            part(SameAppLines; "LPR Same App Lines") { ApplicationArea = All; }
        }
    }
    var Log: Codeunit "LPR Log";
    protected var ViewBy: Enum "LPR Period";
}
"#;

/// The other app: the extensions of the host (modify(ViewBy) with an OnAfterValidate, modify(ViewAs) with an Editable, a plain
/// ListPart and a ListPart with the lines' facts, each with `Visible = Flag`) and of the load lines (modify(Available) with
/// `Visible = not Flag`, two added columns with `Visible = Flag`, one bound to an extension variable and one to a field of
/// Rec), and the test routines.
const EXTENSIONS: &str = r#"
page 50880 "LPR Chart"
{
    PageType = ListPart; SourceTable = "LPR Line";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }
}

page 50881 "LPR Coded Chart"
{
    Caption = 'Coded Chart'; DeleteAllowed = false; Editable = false; InsertAllowed = false; LinksAllowed = false;
    PageType = ListPart; SaveValues = true; SourceTable = "LPR Line"; SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field(Capacity; Rec.Capacity) { ApplicationArea = All; Caption = 'Capacity'; ToolTip = 'Capacity.'; }
            }
        }
    }
    trigger OnOpenPage() begin Log.AddPart('chart.OnOpenPage'); Rec.FillLines(); end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.AddPart('chart.OnFindRecord'); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin Log.AddPart('chart.OnNextRecord'); exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin Log.AddPart('chart.OnAfterGetRecord'); end;
    var Log: Codeunit "LPR Log";
}

pageextension 50882 "LPR ListPlus Ext" extends "LPR ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')');
                if Flag and (ViewBy <> ViewBy::Day) then
                    Flag := true;
            end;
        }
        modify(ViewAs) { Editable = not Flag; }
        addlast(Content)
        {
            part(Chart; "LPR Chart") { ApplicationArea = All; Visible = Flag; }
            part(CodedChart; "LPR Coded Chart") { ApplicationArea = All; Caption = 'Coded chart'; Visible = Flag; }
        }
    }
    trigger OnOpenPage() begin Flag := Way.ExtensionsWay(); if not Flag then exit; end;
    var Log: Codeunit "LPR Log"; Way: Codeunit "LPR Way"; Flag: Boolean;
}

pageextension 50883 "LPR Lines Ext" extends "LPR Lines"
{
    layout
    {
        modify(Available) { Visible = not Flag; }
        addafter(Capacity)
        {
            field(ExtQty; ExtQty) { ApplicationArea = All; Caption = 'Ext Qty.'; DecimalPlaces = 0 : 5; ToolTip = 'Qty.'; Visible = Flag; }
            field(ExtLoad; Rec.Load) { ApplicationArea = All; Caption = 'Ext Load'; ToolTip = 'Load.'; Visible = Flag; }
        }
    }
    trigger OnOpenPage() begin Log.AddPart('linesext.OnOpenPage'); Flag := Way.ExtensionsWay(); end;
    trigger OnAfterGetRecord() begin Log.AddPart('linesext.OnAfterGetRecord'); if not Flag then exit; ExtQty := Rec.Capacity; end;
    var Log: Codeunit "LPR Log"; Way: Codeunit "LPR Way"; Flag: Boolean; ExtQty: Decimal;
}

// Whether the pages are opened the extensions' way (their Flag), as the probe's codeunit 78836 "PAG ModVarLP Way".
codeunit 50886 "LPR Way"
{
    SingleInstance = true;
    var Way: Boolean;
    procedure SetExtensionsWay(NewWay: Boolean) begin Way := NewWay; end;
    procedure ExtensionsWay(): Boolean begin exit(Way); end;
}

pageextension 50884 "LPR Bare ListPlus Ext" extends "LPR Bare ListPlus"
{
    layout
    {
        modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')'); end; }
    }
    var Log: Codeunit "LPR Log";
}

codeunit 50885 C
{
    var Log: Codeunit "LPR Log"; Way: Codeunit "LPR Way";

    local procedure Answer(Value: Boolean): Text
    begin
        if Value then exit('true;');
        exit('false;');
    end;

    local procedure Row()
    var R: Record "LPR Row";
    begin
        R."No." := 'ROW';
        if R.Insert() then;
    end;

    // The read's answer, the part triggers the read ran, the validate triggers of the SetValue and the value after it, then the
    // part triggers the SetValue ran and the triggers the close ran.
    local procedure Finish(var P: TestPage "LPR ListPlus"; Read: Text): Text
    var AtRead: Text; AtSet: Text; Set: Text;
    begin
        AtRead := Log.TakePart();
        P.ViewBy.SetValue(Enum::"LPR Period"::Month);
        Set := Log.Take() + P.ViewBy.Value();
        AtSet := Log.TakePart();
        P.Close();
        exit(Read + '[' + AtRead + ']' + Set + '[' + AtSet + '][' + Log.Take() + Log.TakePart() + ']');
    end;

    local procedure FinishBare(var P: TestPage "LPR Bare ListPlus"; Read: Text): Text
    var AtRead: Text; AtSet: Text; Set: Text;
    begin
        AtRead := Log.TakePart();
        P.ViewBy.SetValue(Enum::"LPR Period"::Month);
        Set := Log.Take() + P.ViewBy.Value();
        AtSet := Log.TakePart();
        P.Close();
        exit(Read + '[' + AtRead + ']' + Set + '[' + AtSet + '][' + Log.Take() + Log.TakePart() + ']');
    end;

    procedure LinesColumnVisible(): Text
    var P: TestPage "LPR ListPlus";
    begin
        Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Lines.Capacity.Visible())));
    end;

    procedure ModifiedColumnVisible(): Text
    var P: TestPage "LPR ListPlus";
    begin
        Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Lines.Available.Visible())));
    end;

    procedure AddedColumnsVisible(): Text
    var P: TestPage "LPR ListPlus";
    begin
        Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Lines.ExtQty.Visible()) + Answer(P.Lines.ExtLoad.Visible())));
    end;

    procedure LinesVisibleAndEditable(): Text
    var P: TestPage "LPR ListPlus";
    begin
        Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Lines.Visible()) + Answer(P.Lines.Editable())));
    end;

    procedure ExtensionListPartsVisible(): Text
    var P: TestPage "LPR ListPlus";
    begin
        Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Chart.Visible()) + Answer(P.CodedChart.Visible())));
    end;

    // The extensions' Flag true: ViewAs not editable, the modified column hidden, the added columns and the extension's
    // ListParts shown.
    procedure FlagTrueReads(): Text
    var P: TestPage "LPR ListPlus"; Reads: Text;
    begin
        Way.SetExtensionsWay(true);
        Row(); P.OpenEdit(); Log.TakePart();
        Reads := Answer(P.ViewAs.Editable()) + Answer(P.Lines.Capacity.Visible()) + Answer(P.Lines.Available.Visible()) +
          Answer(P.Lines.ExtQty.Visible()) + Answer(P.Lines.ExtLoad.Visible()) + Answer(P.Lines.Visible()) +
          Answer(P.Chart.Visible()) + Answer(P.CodedChart.Visible());
        Way.SetExtensionsWay(false);
        exit(Finish(P, Reads));
    end;

    procedure BareColumnVisible(): Text
    var P: TestPage "LPR Bare ListPlus";
    begin
        Row(); P.OpenEdit(); Log.TakePart();
        exit(FinishBare(P, Answer(P.Lines.Capacity.Visible())));
    end;

    procedure ColumnEnabled(): Text
    var P: TestPage "LPR ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(Finish(P, Answer(P.Lines.Capacity.Enabled())));
    end;

    procedure ExtensionPartColumnVisible(): Text
    var P: TestPage "LPR ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(Finish(P, Answer(P.CodedChart.Capacity.Visible())));
    end;

    procedure CurrRecLinesColumnVisible(): Text
    var P: TestPage "LPR Bare ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(FinishBare(P, Answer(P.CurrRecLines.Capacity.Visible())));
    end;

    procedure EditableLinesColumnVisible(): Text
    var P: TestPage "LPR Bare ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(FinishBare(P, Answer(P.EditableLines.Capacity.Visible())));
    end;

    procedure SameAppExtendedLinesColumnVisible(): Text
    var P: TestPage "LPR Bare ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(FinishBare(P, Answer(P.SameAppLines.Capacity.Visible())));
    end;

    procedure OpenNewLinesColumnVisible(): Text
    var P: TestPage "LPR ListPlus";
    begin
        Row(); P.OpenNew();
        exit(Finish(P, Answer(P.Lines.Capacity.Visible())));
    end;
}
"#;

fn built() -> Built {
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
    Built::new(al_testkit::compile_apps(vec![pages, extensions]))
}

/// The routine's result, and whether it marked the assumption of the load-page part reads (which never goes without the
/// page-type one) and the assumption of corpus PR 2006's part reads.
fn run(routine: &str) -> (Result<String, Signal>, bool, bool) {
    assumptions::clear_hits();
    let out = built().run_in("C", routine).map(|v| text(Ok(v)));
    let hits = assumptions::take_hits();
    let load = hits.contains(&Assumption::ExtValidateVariableControlAfterLoadPartReads);
    assert!(
        !load || hits.contains(&Assumption::ExtValidateVariableControlPageTypes),
        "{routine}: the load-part-read assumption marked without the page-type one"
    );
    (
        out,
        load,
        hits.contains(&Assumption::ExtValidateVariableControlAfterPartReads),
    )
}

fn refused(routine: &str) {
    refused_by(routine, "on a control bound to a variable (not pinned)")
}

fn refused_by(routine: &str, reason: &str) {
    match run(routine) {
        (Err(Signal::Unsupported(why)), false, false) => {
            assert!(why.contains(reason), "{routine}: {why}")
        }
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

/// ModifyVariableControlLoadPartReads.al, ModifyVariableControl_AfterLoadPartReads_OpenEdit_VisibleOfLinesColumn,
/// _VisibleOfModifiedColumn, _VisibleOfAddedVariableColumn, _VisibleOfAddedFieldColumn, _VisibleOfLines, _EditableOfLines,
/// _VisibleOfHiddenPlainListPart, _VisibleOfHiddenCodedListPart and _Bare_VisibleOfLinesColumn, and with the extensions' Flag
/// true _FlagTrue_OpenEdit_AllReads (`viewas editable = false`, then of its reads 1, 3, 5, 7, 9, 11 and 13 `true`, `false`,
/// `true`, `true`, `true`, `true`, `true`): the read answers what the control or the part declares (`Editable()` of the lines,
/// which say Editable = false: `read = false`), runs no trigger of the parts (`parts at read` is empty), the SetValue then runs
/// the page's OnValidate and the extension's OnAfterValidate and no trigger of the parts (`parts at set month` is empty), and
/// the close runs no trigger (`close` and `parts at close` are empty). The pass carries the load-part-read mark, not the mark
/// of corpus PR 2006's parts.
#[test]
fn a_read_of_a_load_part_or_of_its_column_before_the_set_value_changes_nothing() {
    let set = "page.ViewBy(Month);ext.after.ViewBy(Month);Month[][]";
    for (routine, read) in [
        ("LinesColumnVisible", "true;"),
        ("ModifiedColumnVisible", "true;"),
        ("AddedColumnsVisible", "false;false;"),
        ("LinesVisibleAndEditable", "true;false;"),
        ("ExtensionListPartsVisible", "false;false;"),
        ("FlagTrueReads", "false;true;false;true;true;true;true;true;"),
        ("BareColumnVisible", "true;"),
    ] {
        match run(routine) {
            (Ok(got), true, false) => assert_eq!(got, format!("{read}[]{set}"), "{routine}"),
            other => panic!("{routine}: expected a result flagged by the load-part-read assumption, got {other:?}"),
        }
    }
}

/// The probe reads only `Visible()` and `Editable()` of the load lines and of their columns, and of a ListPart a page extension
/// of the host adds: `Enabled()` of a column, a column of the extension's ListPart, lines with one more trigger
/// (OnAfterGetCurrRecord) or one property less (no `Editable = false`), lines whose extension is of their own app, and a read
/// on a page opened with OpenNew stay refused, as on main.
#[test]
fn load_part_reads_the_probe_does_not_measure_are_still_refused() {
    refused("ColumnEnabled");
    refused("ExtensionPartColumnVisible");
    refused("CurrRecLinesColumnVisible");
    refused("EditableLinesColumnVisible");
    refused("SameAppExtendedLinesColumnVisible");
    // The first read of a part without a link on OpenNew's new host refuses earlier, in its own owner
    // (`new_host_part_access.rs`): this host page's field triggers are not a shape the probes measure.
    refused_by(
        "OpenNewLinesColumnVisible",
        "of a part without a link or of one of its columns, the first call on it, while its host is a new, unsaved record",
    );
}
