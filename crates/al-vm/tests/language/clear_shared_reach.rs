//! Which instances a `ClearAll()` reaches (`clear_shared_codeunit/shared_instance.rs`, assumption
//! clear-all-shared-instance, al-runner issue 12493): an array counts like a scalar, a bound instance is found at any
//! depth, and the other part of a table refuses what the running part refuses.

use crate::clear_shared_codeunit::{assert_refused, run_marked};
use al_builtins::assumptions::Assumption;

const SOURCE: &str = "
codeunit 50900 SrStore { var V: Integer;
    procedure Put(N: Integer) begin V := N; end;
    procedure Get(): Text begin exit(Format(V)); end; }
codeunit 50901 SrChild { var Inner: Codeunit SrStore;
    procedure Set(var X: Codeunit SrStore) begin Inner := X; end; }
codeunit 50902 SrArray { var Inner: array[2] of Codeunit SrStore;
    procedure Set(var X: Codeunit SrStore) begin Inner[2] := X; end; }
codeunit 50903 SrOwner { var Arr: array[2] of Codeunit SrChild; Holder: Codeunit SrArray;
    procedure InArray(var X: Codeunit SrStore) begin Arr[1].Set(X); end;
    procedure InHeldArray(var X: Codeunit SrStore) begin Holder.Set(X); end;
    procedure Wipe() begin ClearAll(); end; }
codeunit 50904 SrPub { [IntegrationEvent(false, false)] procedure OnPing() begin end; }
codeunit 50905 SrBound { EventSubscriberInstance = Manual; var N: Integer;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::SrPub, 'OnPing', '', false, false)]
    local procedure Ping() begin N += 1; end;
    procedure Bind() begin N := 1; BindSubscription(this); end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50906 SrBoundChild { var Sub: Codeunit SrBound; N: Integer;
    procedure Bind() begin N := 1; Sub.Bind(); end;
    procedure St(): Text begin exit(StrSubstNo('%1/%2', N, Sub.Get())); end; }
codeunit 50907 SrBoundGrandchild { var Sub: Codeunit SrBoundChild; N: Integer;
    procedure Bind() begin N := 1; Sub.Bind(); end;
    procedure St(): Text begin exit(StrSubstNo('%1 %2', N, Sub.St())); end; }
codeunit 50908 SrBoundArray { var Sub: array[2] of Codeunit SrBound; N: Integer;
    procedure Bind() begin N := 1; Sub[2].Bind(); end;
    procedure St(): Text begin exit(StrSubstNo('%1/%2', N, Sub[2].Get())); end; }
page 50909 SrBoundOwner { var C: Codeunit SrBoundChild; G: Codeunit SrBoundGrandchild; A: Codeunit SrBoundArray;
    procedure SetC(var X: Codeunit SrBoundChild) begin C := X; end;
    procedure SetG(var X: Codeunit SrBoundGrandchild) begin G := X; end;
    procedure SetA(var X: Codeunit SrBoundArray) begin A := X; end;
    procedure Wipe() begin ClearAll(); end; }
codeunit 50910 SrByte { var B: Byte;
    procedure Put() begin B := 7; end;
    procedure Get(): Text begin exit(Format(B)); end; }
table 50911 SrTemp { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 50912 SrRows { var Tmp: Record SrTemp temporary;
    procedure Share(var R: Record SrTemp temporary) begin Tmp.No := 1; Tmp.Insert(); R.Copy(Tmp, true); end; }
table 50913 SrRow { fields { field(1; No; Integer) { } } var B: Codeunit SrByte;
    procedure SetB(var X: Codeunit SrByte) begin B := X; end;
    procedure Wipe() begin ClearAll(); end; }
tableextension 50914 SrRowExt extends SrRow {
    var E: Codeunit SrByte; T: Codeunit SrRows; S: Codeunit SrBound; Arr: array[2] of Codeunit SrStore;
        ByteArr: array[2] of Codeunit SrByte; Child: array[2] of Codeunit SrChild;
    procedure SetE(var X: Codeunit SrByte) begin E := X; end;
    procedure SetByteArr(var X: Codeunit SrByte) begin ByteArr[1] := X; end;
    procedure SetT(var X: Codeunit SrRows) begin T := X; end;
    procedure SetS(var X: Codeunit SrBound) begin S := X; end;
    procedure SetArr(var X: Codeunit SrStore) begin Arr[1] := X; end;
    procedure SetChild(var X: Codeunit SrStore) begin Child[1].Set(X); end;
    procedure WipeExt() begin ClearAll(); end; }
page 50915 SrPage { var S: Codeunit SrStore;
    procedure Set(var X: Codeunit SrStore) begin S := X; end;
    procedure Wipe() begin ClearAll(); end; }
pageextension 50916 SrPageExt extends SrPage { var Arr: array[2] of Codeunit SrStore; }
report 50917 SrPlainReport { ProcessingOnly = true; var S: Codeunit SrStore;
    procedure Set(var X: Codeunit SrStore) begin S := X; end;
    procedure Wipe() begin ClearAll(); end; }
report 50918 SrReport { ProcessingOnly = true; var S: Codeunit SrStore;
    procedure Set(var X: Codeunit SrStore) begin S := X; end;
    procedure Wipe() begin ClearAll(); end; }
reportextension 50919 SrReportExt extends SrReport { var Arr: array[2] of Codeunit SrStore; }
codeunit 50920 T {
    procedure ArrayWithSharedChild(): Text var O: Codeunit SrOwner; X: Codeunit SrStore;
    begin X.Put(5); O.InArray(X); O.Wipe(); exit(X.Get()); end;
    procedure HeldArray(): Text var O: Codeunit SrOwner; X: Codeunit SrStore;
    begin X.Put(5); O.InHeldArray(X); O.Wipe(); exit(X.Get()); end;
    procedure ExtensionArray(): Text var R: Record SrRow; X: Codeunit SrStore;
    begin X.Put(5); R.SetArr(X); R.Wipe(); exit(X.Get()); end;
    procedure ExtensionArrayChild(): Text var R: Record SrRow; X: Codeunit SrStore;
    begin X.Put(5); R.SetChild(X); R.Wipe(); exit(X.Get()); end;
    procedure BoundChild(): Text var O: Page SrBoundOwner; X: Codeunit SrBoundChild;
    begin X.Bind(); O.SetC(X); O.Wipe(); exit('ran ' + X.St()); end;
    procedure BoundGrandchild(): Text var O: Page SrBoundOwner; X: Codeunit SrBoundGrandchild;
    begin X.Bind(); O.SetG(X); O.Wipe(); exit('ran ' + X.St()); end;
    procedure BoundElement(): Text var O: Page SrBoundOwner; X: Codeunit SrBoundArray;
    begin X.Bind(); O.SetA(X); O.Wipe(); exit('ran ' + X.St()); end;
    procedure ByteInExtension(): Text var R: Record SrRow; X: Codeunit SrByte;
    begin X.Put(); R.SetE(X); R.Wipe(); exit(X.Get()); end;
    procedure ByteElementInExtension(): Text var R: Record SrRow; X: Codeunit SrByte;
    begin X.Put(); R.SetByteArr(X); R.Wipe(); exit(X.Get()); end;
    procedure ByteInBase(): Text var R: Record SrRow; X: Codeunit SrByte;
    begin X.Put(); R.SetB(X); R.WipeExt(); exit(X.Get()); end;
    procedure RowsInExtension(): Text var R: Record SrRow; X: Codeunit SrRows; Out: Record SrTemp temporary;
    begin X.Share(Out); R.SetT(X); R.Wipe(); exit('ran'); end;
    procedure BoundInExtension(): Text var R: Record SrRow; X: Codeunit SrBound;
    begin X.Bind(); R.SetS(X); R.Wipe(); exit(Format(X.Get())); end;
    procedure PageExtensionArray(): Text var P: Page SrPage; X: Codeunit SrStore;
    begin X.Put(5); P.Set(X); P.Wipe(); exit(X.Get()); end;
    procedure PlainReport(): Text var P: Report SrPlainReport; X: Codeunit SrStore;
    begin X.Put(5); P.Set(X); P.Wipe(); exit(X.Get()); end;
    procedure ReportExtensionArray(): Text var P: Report SrReport; X: Codeunit SrStore;
    begin X.Put(5); P.Set(X); P.Wipe(); exit(X.Get()); end;
    procedure RunningReport(): Text var P: Report SrItems; X: Codeunit SrStore;
    begin X.Put(5); P.Set(X); P.UseRequestPage(false); P.Run(); exit(X.Get()); end;
    procedure IdleReport(): Text var P: Report SrItems; X: Codeunit SrStore;
    begin X.Put(5); P.Set(X); P.Wipe(); exit(X.Get()); end;
    procedure OnlyItself(): Text var P: Page SrSelfPage;
    begin P.Start(); P.Wipe(); exit('ran'); end;
}
report 50921 SrItems { ProcessingOnly = true; dataset { dataitem(Item; SrTemp) { } } var S: Codeunit SrStore;
    trigger OnPreReport() begin ClearAll(); end;
    procedure Set(var X: Codeunit SrStore) begin S := X; end;
    procedure Wipe() begin ClearAll(); end; }
codeunit 50922 SrSelf { var Me: Codeunit SrSelf;
    procedure Start(var This: Codeunit SrSelf) begin Me := This; end; }
codeunit 50923 SrSelfHolder { var S: Codeunit SrSelf;
    procedure Start() begin S.Start(S); end; }
page 50924 SrSelfPage { var H: Codeunit SrSelfHolder;
    procedure Start() begin H.Start(); end;
    procedure Wipe() begin ClearAll(); end; }";

fn cell(name: &str) -> (String, bool) {
    run_marked(SOURCE, name, vec![], Assumption::ClearAllSharedInstance)
}

/// An array nothing shares, whose element or whose holder reaches an instance the caller holds, is no fresh array.
#[test]
fn an_array_is_reset_in_place_like_a_scalar() {
    for name in [
        "ArrayWithSharedChild",
        "HeldArray",
        "ExtensionArray",
        "ExtensionArrayChild",
    ] {
        assert_eq!(cell(name), ("0".into(), true), "{name}");
    }
}

/// A link no variable outside the global sees keeps main's fresh instance: no cell reads it.
#[test]
fn a_link_only_the_global_sees_keeps_mains_answer() {
    assert_eq!(cell("OnlyItself"), ("ran".into(), false));
}

/// A bound instance below the one the global holds is reset in place with it. A standalone probe on a local BC measured
/// these routines. The owner is a page: in a codeunit an older assumption serves these stores.
#[test]
fn a_bound_instance_at_any_depth_is_served() {
    for (name, want) in [
        ("BoundChild", "ran 0/0"),
        ("BoundGrandchild", "ran 0 0/0"),
        ("BoundElement", "ran 0/0"),
    ] {
        assert_eq!(cell(name), (want.into(), true), "{name}");
    }
}

/// The part of a table that does not run `ClearAll()` answers like the running part: it resets a bound instance (same
/// probe) and refuses an unmeasured kind.
#[test]
fn the_other_part_of_a_table_answers_like_the_running_part() {
    for name in ["ByteInExtension", "ByteElementInExtension", "ByteInBase"] {
        assert_refused(name, &cell(name).0, "another variable shares");
    }
    assert_refused("RowsInExtension", &cell("RowsInExtension").0, "temporary");
    assert_eq!(cell("BoundInExtension"), ("0".into(), true));
}

/// The rows of a data item after a `ClearAll()` in the run are not Business Central's (cells B10 and B11): refused.
#[test]
fn a_running_report_with_data_items_is_not_served() {
    assert_eq!(cell("IdleReport"), ("0".into(), true));
    assert_refused("RunningReport", &cell("RunningReport").0, "another variable shares");
}

/// An instance an extension of a page or report may share is not measured, held by an array or not.
#[test]
fn an_extension_with_a_codeunit_array_is_not_served() {
    assert_eq!(cell("PlainReport"), ("0".into(), true));
    for name in ["PageExtensionArray", "ReportExtensionArray"] {
        assert_refused(name, &cell(name).0, "another variable shares");
    }
}
