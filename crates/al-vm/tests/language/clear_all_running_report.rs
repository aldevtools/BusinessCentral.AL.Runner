//! `ClearAll()` or `Clear` of the store while its report variable runs (`clear_shared_codeunit/report_variable.rs`).
//! The report goes on with its instance until the running call ends (corpus PR 2845, ClearAllReportVarTests.al
//! "CTRVRunning Method Tests"). A report that touches its temporary record after the reset keeps main's answer: Business
//! Central on Linux crashes there, which is not assertable in AL.

use crate::clear_shared_codeunit::run_cell;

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
report 51994 RrItem { ProcessingOnly = true; UseRequestPage = false;
    dataset { dataitem(Row; RrRow) { trigger OnAfterGetRecord() begin Clearer.DoClear(); end; } }
    var TempRow: Record RrRow temporary; Clearer: Interface RrClearer;
    trigger OnPreReport() begin TempRow.Insert(); end;
    procedure SetClearer(C: Interface RrClearer) begin Clearer := C; end; }
codeunit 51992 RrStore { var TempRow: Record RrRow temporary; Rp: Report RrReport; Items: Report RrItem;
    local procedure Keep() begin TempRow.Insert(); end;
    procedure Unused(C: Interface RrClearer): Integer begin Keep(); exit(Rp.Unused(C)); end;
    procedure Used(C: Interface RrClearer): Integer begin Keep(); exit(Rp.Used(C)); end;
    procedure CopiedFrom(C: Interface RrClearer): Integer begin Keep(); exit(Rp.CopiedFrom(C)); end;
    procedure UsedByCallee(C: Interface RrClearer): Integer begin Keep(); exit(Rp.UsedByCallee(C)); end;
    procedure Later(C: Interface RrClearer): Integer begin Keep(); Rp.Unused(C); exit(Rp.Rows()); end;
    procedure Trigger(C: Interface RrClearer) begin Keep(); Rp.SetClearer(C); Rp.Run(); end;
    procedure RunItems(C: Interface RrClearer) begin Keep(); Items.SetClearer(C); Items.Run(); end; }
codeunit 51993 T implements RrClearer { var Store: Codeunit RrStore; ClearTheStore: Boolean;
    procedure DoClear() begin if ClearTheStore then Clear(Store) else ClearAll(); end;
    procedure Unused(): Text begin exit(Format(Store.Unused(this))); end;
    procedure Used(): Text begin exit(Format(Store.Used(this))); end;
    procedure CopiedFrom(): Text begin exit(Format(Store.CopiedFrom(this))); end;
    procedure UsedByCallee(): Text begin exit(Format(Store.UsedByCallee(this))); end;
    procedure Later(): Text begin exit(Format(Store.Later(this))); end;
    procedure InTrigger(): Text begin Store.Trigger(this); exit('ran'); end;
    local procedure AddRow() var Row: Record RrRow; begin Row.No := 1; Row.Insert(); end;
    procedure ItemClearAll(): Text begin AddRow(); Store.RunItems(this); exit('ran'); end;
    procedure ItemClearStore(): Text begin AddRow(); ClearTheStore := true; Store.RunItems(this); exit('ran'); end; }
";

fn cell(name: &str) -> String {
    run_cell(SOURCE, name, vec![]).0
}

#[test]
fn a_running_method_that_leaves_its_temporary_record_alone_runs() {
    assert_eq!(cell("Unused"), "8");
}

// Main's answer: the report keeps its instance and its row.
#[test]
fn a_use_of_the_temporary_record_after_the_clear_all_keeps_mains_answer() {
    for name in ["Used", "CopiedFrom", "UsedByCallee"] {
        assert_eq!(cell(name), "1", "{name}");
    }
}

// The variable has a new instance when the running method returned.
#[test]
fn a_use_after_the_running_method_returned_reads_the_new_instance() {
    assert_eq!(cell("Later"), "0");
}

// OnPreReport is a place without a measured change: main's answer.
#[test]
fn a_clear_all_in_on_pre_report_runs() {
    assert_eq!(cell("InTrigger"), "ran");
}

#[test]
fn a_clear_all_in_on_after_get_record_fails_the_run() {
    match al_testkit::run_with(SOURCE, "T", "ItemClearAll", vec![]) {
        Err(al_builtins::native::Signal::Error(e)) => assert_eq!(e.message, "The record is not open."),
        other => panic!("{:?}", other.map(|_| "ran")),
    }
}

#[test]
fn a_clear_of_the_store_in_on_after_get_record_keeps_mains_answer() {
    assert_eq!(cell("ItemClearStore"), "ran");
}
