//! `ClearAll()` resets a codeunit instance another variable shares in place (`clear_shared_codeunit/shared_instance.rs`,
//! assumption clear-all-shared-instance, al-runner issue 12493). The cells of the probe app are the corpus's; these tests
//! hold one served shape per owner kind and the refusals of the gate.

use crate::clear_shared_codeunit::{assert_refused, run_marked};
use al_builtins::assumptions::Assumption;

const SOURCE: &str = "
interface SiFace { procedure Name(): Text; }
table 50970 SiRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 50971 SiHandler implements SiFace { var V: Text; Tmp: Record SiRow temporary;
    procedure SetV(N: Text) begin V := N; Tmp.No += 1; Tmp.Insert(); end;
    procedure Share(var R: Record SiRow temporary) begin R.Copy(Tmp, true); end;
    procedure Name(): Text begin exit('h' + V + Format(Tmp.Count())); end; }
codeunit 50972 SiByte implements SiFace { var B: Byte;
    procedure Name(): Text begin exit('b' + Format(B)); end; }
codeunit 50973 SiPlain { var Def: Codeunit SiHandler; Cur: Interface SiFace; N: Integer;
    procedure Init() begin Use(Def); end;
    procedure Use(H: Interface SiFace) begin N += 1; ClearAll(); Cur := H; end;
    procedure Wipe() begin ClearAll(); end;
    procedure Name(): Text begin exit(Cur.Name() + Format(N)); end; }
page 50974 SiPage { var Def: Codeunit SiHandler; Cur: Interface SiFace;
    procedure Init() begin Use(Def); end;
    procedure Use(H: Interface SiFace) begin ClearAll(); Cur := H; end;
    procedure Name(): Text begin exit(Cur.Name()); end; }
table 50975 SiTable { fields { field(1; No; Integer) { } } var Def: Codeunit SiHandler; Cur: Interface SiFace;
    procedure Init() begin Use(Def); end;
    procedure Use(H: Interface SiFace) begin ClearAll(); Cur := H; end;
    procedure Name(): Text begin exit(Cur.Name()); end; }
page 50976 SiExtended { var Def: Codeunit SiHandler; Cur: Interface SiFace;
    procedure Init() begin Use(Def); end;
    procedure Use(H: Interface SiFace) begin ClearAll(); Cur := H; end; }
pageextension 50977 SiExt extends SiExtended { var Other: Codeunit SiHandler; }
codeunit 50920 T {
    procedure NeverCalled(): Text var H: Codeunit SiPlain; begin H.Init(); exit(H.Name()); end;
    procedure OnPage(): Text var H: Page SiPage; begin H.Init(); exit(H.Name()); end;
    procedure OnTable(): Text var H: Record SiTable; begin H.Init(); exit(H.Name()); end;
    procedure CallerShares(): Text var H: Codeunit SiPlain; V: Codeunit SiHandler;
    begin V.SetV('x'); H.Use(V); H.Wipe(); exit(V.Name() + '/' + H.Name()); end;
    procedure OtherGlobalKind(): Text var H: Codeunit SiPlain; V: Codeunit SiByte;
    begin V.Name(); H.Use(V); H.Wipe(); exit(H.Name()); end;
    procedure TableShared(): Text var H: Codeunit SiPlain; V: Codeunit SiHandler; R: Record SiRow temporary;
    begin V.SetV('x'); V.Share(R); H.Use(V); H.Wipe(); exit(V.Name()); end;
    procedure ExtensionGlobal(): Text var H: Page SiExtended; begin H.Init(); exit('ran'); end;
}";

fn cell(name: &str) -> (String, bool) {
    run_marked(SOURCE, name, vec![], Assumption::ClearAllSharedInstance)
}

/// C01, C03 and C05: a never called global handed to the owner's own procedure as an interface.
#[test]
fn a_never_called_global_stays_usable_in_every_owner() {
    assert_eq!(cell("NeverCalled"), ("h00".into(), true));
    assert_eq!(cell("OnPage"), ("h0".into(), true));
    assert_eq!(cell("OnTable"), ("h0".into(), true));
}

/// C13: the caller's variable reads the reset, the row stays, and the interface global is still assigned.
#[test]
fn an_interface_global_shared_with_the_caller_is_reset_and_stays_assigned() {
    assert_eq!(cell("CallerShares"), ("h1/h10".into(), true));
}

const TABLES: &str = "
codeunit 50960 SxStore { var V: Integer; F: DateFormula;
    procedure Put(N: Integer) begin V := N; Evaluate(F, '2D'); end;
    procedure Get(): Text begin exit(Format(V) + Format(F)); end; }
table 50961 SxRow { fields { field(1; No; Integer) { } } var S: Codeunit SxStore;
    procedure Share(var X: Codeunit SxStore) begin S := X; end;
    procedure Wipe() begin ClearAll(); end;
    procedure Read(): Text begin exit(S.Get()); end; }
tableextension 50962 SxRowExt extends SxRow { var E: Codeunit SxStore;
    procedure ShareExt(var X: Codeunit SxStore) begin E := X; end;
    procedure WipeExt() begin ClearAll(); end;
    procedure PutExt(N: Integer) begin E.Put(N); end; }
codeunit 50963 T {
    local procedure Cell(InExt: Boolean): Text var R: Record SxRow; X: Codeunit SxStore; Y: Codeunit SxStore;
    begin X.Put(1); Y.Put(2); R.Share(X); R.ShareExt(Y);
        if InExt then R.WipeExt() else R.Wipe();
        exit(X.Get() + '/' + Y.Get() + '/' + Link(R, X, Y)); end;
    local procedure Link(var R: Record SxRow; var X: Codeunit SxStore; var Y: Codeunit SxStore): Text
    begin X.Put(5); R.PutExt(6); exit(R.Read() + '/' + Y.Get()); end;
    procedure InTable(): Text begin exit(Cell(false)); end;
    procedure InExtension(): Text begin exit(Cell(true)); end; }";

/// E01 and E02: `ClearAll()` in a table or its extension resets the instances the globals of both share, and keeps the links.
#[test]
fn a_table_and_its_extension_reset_the_instances_both_share() {
    for name in ["InTable", "InExtension"] {
        let got = run_marked(TABLES, name, vec![], Assumption::ClearAllSharedInstance);
        assert_eq!(got, ("0/0/52D/62D".into(), true), "{name}");
    }
}

const REPORT: &str = "
table 50964 SrRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 50965 SrLog { SingleInstance = true; var Log: Text; Times: Integer;
    procedure Start(N: Integer) begin Log := ''; Times := N; end;
    procedure Row(N: Integer; F: Text): Boolean
    begin Log += Format(N) + F + ' '; Times -= 1; exit(Times >= 0); end;
    procedure Get(): Text begin exit(Log); end; }
report 50966 SrReport { ProcessingOnly = true; UseRequestPage = false;
    dataset { dataitem(Item; SrRow) {
        trigger OnAfterGetRecord() var L: Codeunit SrLog;
        begin if L.Row(Item.No, Item.GetFilters()) then ClearAll(); end; } } }
report 50967 SrPre { ProcessingOnly = true; UseRequestPage = false;
    dataset { dataitem(Item; SrRow) {
        trigger OnAfterGetRecord() var L: Codeunit SrLog; begin L.Row(Item.No, ''); end; } }
    trigger OnPreReport() begin ClearAll(); end; }
codeunit 50968 T {
    local procedure Rows(var R: Record SrRow; Times: Integer) var L: Codeunit SrLog; I: Integer;
    begin for I := 1 to 3 do begin R.No := I; R.Insert(); end; L.Start(Times); end;
    local procedure Cell(Times: Integer): Text var R: Record SrRow; L: Codeunit SrLog;
    begin Rows(R, Times); R.SetFilter(No, '2..3'); Report.Run(Report::SrReport, false, false, R); exit(L.Get()); end;
    local procedure Pre(Filter: Text): Text var R: Record SrRow; L: Codeunit SrLog;
    begin Rows(R, 0); R.SetFilter(No, Filter); Report.Run(Report::SrPre, false, false, R); exit(L.Get()); end;
    procedure Never(): Text begin exit(Cell(0)); end;
    procedure Once(): Text begin exit(Cell(1)); end;
    procedure Twice(): Text begin exit(Cell(2)); end;
    procedure PreFiltered(): Text begin exit(Pre('2..3')); end;
    procedure PreUnfiltered(): Text begin exit(Pre('')); end; }";

fn report(name: &str) -> (String, bool) {
    run_marked(REPORT, name, vec![], Assumption::ClearAllSharedInstance)
}

/// B02, B04 and B05: `ClearAll()` in OnAfterGetRecord starts the item at the first row of the whole table again. B01 and
/// B03: Business Central never ends when it runs again on a row it brought back.
#[test]
fn clear_all_on_a_report_row_starts_the_table_again_once() {
    assert_eq!(report("Never"), ("2No: 2..3 3No: 2..3 ".into(), false));
    assert_eq!(report("Once"), ("2No: 2..3 1 2 3 ".into(), true));
    assert_refused("Twice", &report("Twice").0, "on a row an earlier ClearAll brought back");
}

/// B10: the item has its view back after a `ClearAll()` in OnPreReport. With no view to give back the pass stays clean.
#[test]
fn clear_all_in_on_pre_report_keeps_the_view_of_the_item() {
    assert_eq!(report("PreFiltered"), ("2 3 ".into(), true));
    assert_eq!(report("PreUnfiltered"), ("1 2 3 ".into(), false));
}

#[test]
fn a_shape_the_rule_is_not_measured_for_refuses() {
    for name in ["OtherGlobalKind", "TableShared", "ExtensionGlobal"] {
        assert_refused(
            name,
            &cell(name).0,
            "another variable shares, in a shape the corpus does not pin",
        );
    }
}
