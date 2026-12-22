//! A parameters string with the XML declaration whose `<ReportParameters>` root has no `name` and `id`: what BC does with it
//! under Report.SaveAs, Execute and RunRequestPage, and with a string without the declaration, is pinned by
//! corpus:"LT RPB Bare Root" (al-runner issue 7590). Here: the reporter's repro, and the refusals the
//! corpus cannot reach (Options the parser cannot read, an unknown data item under SaveAs, a string without the declaration
//! in a form the corpus does not show).

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::Built;

// The reporter's repro (al-runner issue 7590) with two changes: the test codeunit runs here as a plain one, and the data
// item reads a table of its own (the virtual table Integer needs the System app); and the shapes of the reporter's table
// with the second option NoteText. The repro itself, unchanged, was run with al-runner against BC 29's apps.
const SRC: &str = r#"
table 50260 "PX Blob"
{
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50267 "PX Row"
{
    fields { field(1; Number; Integer) { } }
    keys { key(PK; Number) { } }
}

report 50261 "PX Param Report"
{
    UsageCategory = None;

    dataset
    {
        dataitem(R; "PX Row")
        {
            column(Num; Number) { }
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(StartCtl; StartDate) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    begin
        if StartDate <> 20260115D then
            Error('StartDate is %1', StartDate);
    end;

    var
        StartDate: Date;
}

codeunit 50263 "PX Param Tests 2"
{
    procedure NoNameNoId()
    var
        B: Record "PX Blob";
        Out: OutStream;
    begin
        B.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"PX Param Report", '<?xml version="1.0" standalone="yes"?><ReportParameters><Options><Field name="StartDate">2026-01-15</Field></Options></ReportParameters>', ReportFormat::Xml, Out);
    end;
}

codeunit 50264 "PX Log"
{
    SingleInstance = true;
    var
        Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}

report 50265 "PX Two Options"
{
    UsageCategory = None;

    dataset
    {
        dataitem(R; "PX Row")
        {
            column(Num; Number) { }
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(StartCtl; StartDate) { ApplicationArea = All; }
                field(NoteCtl; NoteText) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInitReport()
    begin
        NoteText := 'init';
    end;

    trigger OnPreReport()
    begin
        L.Add(Format(StartDate, 0, 9) + '|' + NoteText);
    end;

    var
        StartDate: Date;
        NoteText: Text[30];
        Hidden: Text[30];
        L: Codeunit "PX Log";
}

report 50268 "PX Exec Options"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(StartCtl; StartDate) { ApplicationArea = All; }
                field(NoteCtl; NoteText) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInitReport()
    begin
        NoteText := 'init';
    end;

    trigger OnPreReport()
    begin
        L.Add(Format(StartDate, 0, 9) + '|' + NoteText);
    end;

    var
        StartDate: Date;
        NoteText: Text[30];
        L: Codeunit "PX Log";
}

codeunit 50266 "PX Shapes"
{
    var
        L: Codeunit "PX Log";

    local procedure SaveAs(Parameters: Text): Text
    var
        B: Record "PX Blob";
        Out: OutStream;
    begin
        B.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"PX Two Options", Parameters, ReportFormat::Xml, Out);
        exit(L.Take());
    end;

    local procedure Bare(Body: Text): Text
    begin
        exit(SaveAs('<?xml version="1.0" standalone="yes"?><ReportParameters>' + Body + '</ReportParameters>'));
    end;

    procedure UnknownDataItem(): Text
    begin
        exit(SaveAs('<?xml version="1.0" standalone="yes"?><ReportParameters name="PX Two Options" id="50265"><Options><Field name="StartDate">2026-01-15</Field></Options><DataItems><DataItem name="NoSuchItem">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>'));
    end;

    procedure SingleQuotes(): Text
    begin
        exit(Bare('<Options><Field name=''StartDate''>2026-01-15</Field><Field name="NoteText">n</Field></Options>'));
    end;

    procedure ExtraAttribute(): Text
    begin
        exit(Bare('<Options><Field name="StartDate" x="1">2026-01-15</Field></Options>'));
    end;

    procedure FieldOutsideOptions(): Text
    begin
        exit(Bare('<Field name="StartDate">2026-01-15</Field>'));
    end;

    procedure EmptyRoot(): Text
    begin
        exit(Bare(''));
    end;

    procedure OtherNoDeclaration(): Text
    begin
        exit(SaveAs('<Parameters><Options><Field name="StartDate">2026-01-15</Field></Options></Parameters>'));
    end;

    procedure ExecuteNamedNoDeclaration(): Text
    begin
        Report.Execute(Report::"PX Exec Options", '<ReportParameters name="PX Exec Options" id="50268"><Options><Field name="StartDate">2026-01-15</Field></Options></ReportParameters>');
        exit(L.Take());
    end;
}
"#;

fn run(object: &str, routine: &str) -> (Result<Value, Signal>, Vec<Assumption>) {
    let mut b = Built::from_source(SRC);
    clear_hits();
    let r = b.run_in(object, routine);
    (r, take_hits())
}

#[test]
fn the_reporters_repro_applies_the_field_of_a_root_without_name_and_id() {
    let (r, hits) = run("PX Param Tests 2", "NoNameNoId");
    assert!(r.is_ok(), "{r:?}");
    assert!(hits.is_empty(), "{hits:?}");
}

fn refused(routine: &str, part: &str) {
    let (r, hits) = run("PX Shapes", routine);
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains(part)),
        "{routine}: {r:?}"
    );
    assert!(hits.is_empty(), "{routine}: {hits:?}");
}

// Only an Execute skips an unknown data item name (corpus:"LT Y7 Exec Params Twice Views"/Y7_Execute_DataItemView_Forms).
#[test]
fn an_unknown_data_item_under_saveas_stays_refused() {
    refused("UnknownDataItem", "NoSuchItem");
}

// A part of the Options the parser cannot read is refused, not dropped.
#[test]
fn options_in_a_form_this_runtime_cannot_read_are_refused() {
    refused("SingleQuotes", "cannot read");
    refused("ExtraAttribute", "cannot read");
    refused("FieldOutsideOptions", "exactly one Options");
    refused("EmptyRoot", "exactly one Options");
}

// A string without the declaration fails with BC's filter error only in the forms corpus:"LT RPB Bare Root" shows:
// another root, or a named root given to Execute, is refused (which character the error names is not pinned).
#[test]
fn a_string_without_the_declaration_in_another_form_is_refused() {
    refused("OtherNoDeclaration", "which character");
    refused("ExecuteNamedNoDeclaration", "which character");
}
