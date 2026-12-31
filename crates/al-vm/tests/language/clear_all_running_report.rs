//! `ClearAll()` of the store while a method of its report variable runs (`clear_shared_codeunit/report_variable.rs`).
//! Business Central goes on until that report uses its temporary record again, and crashes there (corpus PR 2845,
//! ClearAllReportVarTests.al "CTRVRunning Method Tests"; the crash itself is not assertable in AL).

use crate::clear_shared_codeunit::{assert_refused, run_cell};

const SOURCE: &str = "
table 51990 RrRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
interface RrClearer { procedure DoClear(); }
report 51991 RrReport { ProcessingOnly = true; UseRequestPage = false;
    var TempRow: Record RrRow temporary; Clearer: Interface RrClearer; Num: Integer;
    trigger OnPreReport() begin Clearer.DoClear(); end;
    procedure SetClearer(C: Interface RrClearer) begin Clearer := C; end;
    procedure Unused(C: Interface RrClearer): Integer begin TempRow.Insert(); Num := 7; C.DoClear(); Num += 1; exit(Num); end;
    procedure Used(C: Interface RrClearer): Integer begin TempRow.Insert(); C.DoClear(); exit(TempRow.Count()); end;
    procedure CopiedFrom(C: Interface RrClearer): Integer var Other: Record RrRow temporary;
    begin TempRow.Insert(); C.DoClear(); Other.Copy(TempRow, true); exit(1); end;
    procedure UsedByCallee(C: Interface RrClearer): Integer begin TempRow.Insert(); C.DoClear(); exit(Rows()); end;
    procedure Rows(): Integer begin exit(TempRow.Count()); end; }
codeunit 51992 RrStore { var TempRow: Record RrRow temporary; Rp: Report RrReport;
    local procedure Keep() begin TempRow.Insert(); end;
    procedure Unused(C: Interface RrClearer): Integer begin Keep(); exit(Rp.Unused(C)); end;
    procedure Used(C: Interface RrClearer): Integer begin Keep(); exit(Rp.Used(C)); end;
    procedure CopiedFrom(C: Interface RrClearer): Integer begin Keep(); exit(Rp.CopiedFrom(C)); end;
    procedure UsedByCallee(C: Interface RrClearer): Integer begin Keep(); exit(Rp.UsedByCallee(C)); end;
    procedure Later(C: Interface RrClearer): Integer begin Keep(); Rp.Unused(C); exit(Rp.Rows()); end;
    procedure Trigger(C: Interface RrClearer) begin Keep(); Rp.SetClearer(C); Rp.Run(); end; }
codeunit 51993 T implements RrClearer { var Store: Codeunit RrStore;
    procedure DoClear() begin ClearAll(); end;
    procedure Unused(): Text begin exit(Format(Store.Unused(this))); end;
    procedure Used(): Text begin exit(Format(Store.Used(this))); end;
    procedure CopiedFrom(): Text begin exit(Format(Store.CopiedFrom(this))); end;
    procedure UsedByCallee(): Text begin exit(Format(Store.UsedByCallee(this))); end;
    procedure Later(): Text begin exit(Format(Store.Later(this))); end;
    procedure InTrigger(): Text begin Store.Trigger(this); exit('ran'); end; }
";

const FIRST_USE: &str = "a temporary record of a report that was running when ClearAll reset the store";

#[test]
fn a_running_method_that_leaves_its_temporary_record_alone_runs() {
    assert_eq!(run_cell(SOURCE, "Unused", vec![]).0, "8");
}

#[test]
fn the_first_use_of_the_temporary_record_after_the_clear_all_is_refused() {
    for cell in ["Used", "CopiedFrom", "UsedByCallee"] {
        assert_refused(cell, &run_cell(SOURCE, cell, vec![]).0, FIRST_USE);
    }
}

// The mark ends with the running method: a later call keeps main's answer (the old rows).
#[test]
fn a_use_after_the_running_method_returned_runs() {
    assert_eq!(run_cell(SOURCE, "Later", vec![]).0, "1");
}

// Business Central crashes in a report trigger without any use of the record: refused at the ClearAll.
#[test]
fn a_clear_all_in_a_report_trigger_is_refused() {
    let got = run_cell(SOURCE, "InTrigger", vec![]).0;
    assert_refused(
        "InTrigger",
        &got,
        "ClearAll while a trigger of a report with a temporary record runs",
    );
}
