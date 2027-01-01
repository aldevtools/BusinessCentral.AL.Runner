//! Which runs of a report over a data item with a DataItemTableView carry `report-recordref-view-over-parameters`: only
//! those where the item's view changes what the RecordRef's view alone gives (al-vm reports/execute_args.rs
//! `item_view_over_record_ref`). The rows are measured on a local server of the 28 series (the assumption's entry).

use crate::record_copy_reports::{PASS, check, run};

const SRC: &str = r##"
table 50190 "IV Row"
{
    fields { field(1; Id; Integer) { } field(2; Grp; Code[10]) { } }
    keys { key(PK; Id) { } key(K2; Grp, Id) { } }
}

codeunit 50191 "IV Log"
{
    SingleInstance = true;
    var
        Rows: Text;

    procedure Add(Id: Integer) begin Rows += Format(Id) + ';'; end;
    procedure Take() Result: Text begin Result := Rows; Rows := ''; end;
}

report 50192 "IV Where"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "IV Row")
        {
            DataItemTableView = where(Grp = const('X'));
            trigger OnAfterGetRecord()
            var
                L: Codeunit "IV Log";
            begin
                L.Add(Row.Id);
            end;
        }
    }
    requestpage
    {
        layout { area(Content) { field(OptCtl; Opt) { ApplicationArea = All; } } }
    }
    var
        Opt: Integer;
}

report 50193 "IV Key"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "IV Row")
        {
            DataItemTableView = sorting(Id);
            trigger OnAfterGetRecord()
            var
                L: Codeunit "IV Log";
            begin
                L.Add(Row.Id);
            end;
        }
    }
    requestpage
    {
        layout { area(Content) { field(OptCtl; Opt) { ApplicationArea = All; } } }
    }
    var
        Opt: Integer;
}

codeunit 50194 "IV Test"
{
    Subtype = Test;

    var
        L: Codeunit "IV Log";

    local procedure Open(var RecRef: RecordRef; GrpFilter: Text)
    var
        Row: Record "IV Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 4 do begin
            Row.Id := I;
            if I in [1, 3] then
                Row.Grp := 'X'
            else
                Row.Grp := 'Y';
            Row.Insert();
        end;
        if GrpFilter <> '' then
            Row.SetRange(Grp, GrpFilter);
        RecRef.GetTable(Row);
    end;

    local procedure Expect(Want: Text)
    var
        Got: Text;
    begin
        Got := L.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure Params(Name: Text; Id: Integer): Text
    begin
        exit('<?xml version="1.0" standalone="yes"?><ReportParameters name="' + Name + '" id="' + Format(Id) +
            '"><Options><Field name="Opt">3</Field></Options></ReportParameters>');
    end;

    [Test]
    procedure WhereThatNarrows_Flagged()
    var
        RecRef: RecordRef;
    begin
        Open(RecRef, '');
        Report.Execute(Report::"IV Where", Params('IV Where', 50192), RecRef);
        Expect('1;3;');
    end;

    [Test]
    procedure WhereTheRecordRefAlreadyHas_NotFlagged()
    var
        RecRef: RecordRef;
    begin
        Open(RecRef, 'X');
        Report.Execute(Report::"IV Where", Params('IV Where', 50192), RecRef);
        Expect('1;3;');
    end;

    [Test]
    procedure SortingTheRecordRefAlreadyHas_NotFlagged()
    var
        RecRef: RecordRef;
    begin
        Open(RecRef, '');
        Report.Execute(Report::"IV Key", Params('IV Key', 50193), RecRef);
        Expect('1;2;3;4;');
    end;
}
"##;

#[test]
fn an_item_view_flags_a_run_only_where_it_changes_the_recordrefs_view() {
    let o = run(SRC, "IV Test");
    let want = [
        ("WhereThatNarrows_Flagged", PASS, true),
        ("WhereTheRecordRefAlreadyHas_NotFlagged", PASS, false),
        ("SortingTheRecordRefAlreadyHas_NotFlagged", PASS, false),
    ];
    check(&o, &want);
}
