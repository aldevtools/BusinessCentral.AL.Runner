//! The elements of an array of Record, Codeunit, Interface or Variant die when the procedure that owns the array returns
//! (al-vm `returned_array.rs`). Each test is one row of the measured table: 28 series, minor 5, 17 sources in 8 read forms.

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50100 "X Rec" { fields { field(1; Code; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; Code) { } } }
codeunit 50102 "X Box" { var V: Text; procedure SetVal(T: Text) begin V := T; end; procedure GetVal(): Text begin exit(V); end; }
codeunit 50101 Prov {
    var G: array[3] of Record "X Rec"; B: array[3] of Codeunit "X Box"; V: array[3] of Variant; N: array[3] of Integer;
    procedure Seed() begin G[2].Name := 'b'; B[2].SetVal('b'); V[2] := 'b'; N[2] := 2; end;
    procedure NamedCopy() R: array[3] of Record "X Rec" begin CopyArray(R, G, 1); end;
    procedure NamedExitR() R: array[3] of Record "X Rec" begin CopyArray(R, G, 1); exit(R); end;
    procedure NamedExitL() R: array[3] of Record "X Rec" var L: array[3] of Record "X Rec"; begin CopyArray(L, G, 1); exit(L); end;
    procedure ExitL(): array[3] of Record "X Rec" var L: array[3] of Record "X Rec"; begin CopyArray(L, G, 1); exit(L); end;
    procedure ExitG(): array[3] of Record "X Rec" begin exit(G); end;
    procedure ExitVal(A: array[3] of Record "X Rec"): array[3] of Record "X Rec" begin exit(A); end;
    procedure NamedVal(A: array[3] of Record "X Rec") R: array[3] of Record "X Rec" begin CopyArray(R, A, 1); end;
    procedure ExitVar(var A: array[3] of Record "X Rec"): array[3] of Record "X Rec" begin exit(A); end;
    procedure FwdNamed(): array[3] of Record "X Rec" begin exit(NamedCopy()); end;
    procedure FwdG() Z: array[3] of Record "X Rec" begin exit(ExitG()); end;
    procedure FwdVarG(): array[3] of Record "X Rec" begin exit(ExitVar(G)); end;
    procedure FwdVarL(): array[3] of Record "X Rec" var L: array[3] of Record "X Rec"; begin CopyArray(L, G, 1); exit(ExitVar(L)); end;
    procedure NamedBox() R: array[3] of Codeunit "X Box" begin CopyArray(R, B, 1); end;
    procedure FwdBox(): array[3] of Codeunit "X Box" begin exit(NamedBox()); end;
    procedure NamedVariant() R: array[3] of Variant begin CopyArray(R, V, 1); end;
    procedure FwdVariant(): array[3] of Variant begin exit(NamedVariant()); end;
    procedure NamedInt() R: array[3] of Integer begin CopyArray(R, N, 1); end;
    procedure FwdInt(): array[3] of Integer begin exit(NamedInt()); end;
    procedure UseVal(A: array[3] of Record "X Rec"): Text begin exit(A[2].Name); end;

    procedure LiveNamed(): Text begin Seed(); exit(NamedCopy()[2].Name); end;
    procedure LiveNamedExitR(): Text begin Seed(); exit(NamedExitR()[2].Name); end;
    procedure LiveNamedVal(): Text begin Seed(); exit(NamedVal(G)[2].Name); end;
    procedure LiveExitG(): Text begin Seed(); exit(ExitG()[2].Name); end;
    procedure LiveFwdG(): Text begin Seed(); exit(FwdG()[2].Name); end;
    procedure LiveFwdVarG(): Text begin Seed(); exit(FwdVarG()[2].Name); end;
    procedure LiveVarLocal(): Text var L: array[3] of Record "X Rec"; begin L[2].Name := 'b'; exit(ExitVar(L)[2].Name); end;
    procedure LiveCopy(): Text var L: array[3] of Record "X Rec"; begin Seed(); CopyArray(L, NamedCopy(), 1); exit(L[2].Name); end;
    procedure LiveArgument(): Text begin Seed(); exit(UseVal(NamedCopy())); end;
    procedure LiveBox(): Text begin Seed(); exit(NamedBox()[2].GetVal()); end;
    procedure LiveVariant(): Text begin Seed(); exit(Format(NamedVariant()[2])); end;
    procedure LiveFwdInt(): Text begin Seed(); if FwdInt()[2] = 2 then exit('b'); end;

    procedure DeadExitL(): Text begin Seed(); exit(ExitL()[2].Name); end;
    procedure DeadNamedExitL(): Text begin Seed(); exit(NamedExitL()[2].Name); end;
    procedure DeadExitVal(): Text begin Seed(); exit(ExitVal(G)[2].Name); end;
    procedure DeadFwdNamed(): Text begin Seed(); exit(FwdNamed()[2].Name); end;
    procedure DeadFwdVarL(): Text begin Seed(); exit(FwdVarL()[2].Name); end;
    procedure DeadArgument(): Text begin Seed(); exit(UseVal(FwdNamed())); end;
    procedure DeadBox(): Text begin Seed(); exit(FwdBox()[2].GetVal()); end;
    procedure DeadVariant(): Text begin Seed(); exit(Format(FwdVariant()[2])); end;
}
"#;

fn failures(routines: &[&str], ok: impl Fn(&str) -> bool) -> Vec<String> {
    let outcome = |r: &str| match run_in(SRC, "Prov", r) {
        Err(al_builtins::native::Signal::Unsupported(why)) => why.into_reason(),
        other => text(other),
    };
    let all = routines.iter().map(|r| (r, outcome(r)));
    all.filter(|(_, o)| !ok(o)).map(|(r, o)| format!("{r}: {o}")).collect()
}

#[test]
fn an_array_the_returning_procedure_does_not_own_stays_usable() {
    let live = [
        "LiveNamed",
        "LiveNamedExitR",
        "LiveNamedVal",
        "LiveExitG",
        "LiveFwdG",
        "LiveFwdVarG",
        "LiveVarLocal",
        "LiveCopy",
        "LiveArgument",
        "LiveBox",
        "LiveVariant",
        "LiveFwdInt",
    ];
    assert_eq!(failures(&live, |o| o == "b"), Vec::<String>::new());
}

#[test]
fn an_array_the_returning_procedure_owns_is_dead() {
    let dead = [
        "DeadExitL",
        "DeadNamedExitL",
        "DeadExitVal",
        "DeadFwdNamed",
        "DeadFwdVarL",
        "DeadArgument",
        "DeadBox",
        "DeadVariant",
    ];
    assert_eq!(
        failures(&dead, |o| o
            .contains("real BC raises an unexpected CLR exception no AL code catches")),
        Vec::<String>::new()
    );
}

/// Holders of an array that only the returning frame has. The cells of assumption `returned-array-element` measure a codeunit
/// variable, a record variable, a List and a Dictionary. Any other holder refuses the element read, as main refuses it, and
/// `CopyArray` keeps main's values.
const HOLDERS: &str = r#"
interface "X IHold" { procedure Seed(); procedure Boxes(): array[3] of Codeunit "X Box"; }
codeunit 50102 "X Box" { var V: Text; procedure SetVal(T: Text) begin V := T; end; procedure GetVal(): Text begin exit(V); end; }
codeunit 50103 "X Hold" implements "X IHold" {
    var B: array[3] of Codeunit "X Box"; M: array[2, 3] of Codeunit "X Box"; Nxt: Codeunit "X Hold";
    procedure Tie(H: Codeunit "X Hold") begin Nxt := H; end;
    procedure Seed() begin B[2].SetVal('b'); M[1, 2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
    procedure Row(): array[3] of Codeunit "X Box" begin exit(Echo(M[1])); end;
    local procedure Echo(var A: array[3] of Codeunit "X Box"): array[3] of Codeunit "X Box" begin exit(A); end;
}
codeunit 50104 "X Rec Hold" { var R: Record "X Rec"; procedure Boxes(): array[3] of Codeunit "X Box" begin R.Seed(); exit(R.Boxes()); end; }
table 50100 "X Rec" {
    fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } }
    var B: array[3] of Codeunit "X Box";
    procedure Seed() begin B[2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
}
tableextension 50100 "X Ext" extends "X Rec" {
    var E: array[3] of Codeunit "X Box";
    procedure SeedE() begin E[2].SetVal('b'); end;
    procedure BoxesE(): array[3] of Codeunit "X Box" begin exit(E); end;
}
page 50100 "X Page" {
    var B: array[3] of Codeunit "X Box"; N: array[3] of Text;
    procedure Seed() begin B[2].SetVal('b'); N[2] := 'b'; end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
    procedure Texts(): array[3] of Text begin exit(N); end;
}
page 50101 "X Page Two" {
    var B: array[3] of Codeunit "X Box"; H: Codeunit "X Hold"; S: Codeunit "X Single";
    procedure Seed() begin B[2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
    procedure GetHold(): Codeunit "X Hold" begin H.Seed(); exit(H); end;
    procedure UseSingle() begin S.Seed(); end;
}
pageextension 50101 "X Page Ext" extends "X Page Two" {
    var E: array[3] of Codeunit "X Box";
    procedure SeedE() begin E[2].SetVal('b'); end;
    procedure BoxesE(): array[3] of Codeunit "X Box" begin exit(E); end;
}
codeunit 50105 "X Single" {
    SingleInstance = true;
    var B: array[3] of Codeunit "X Box";
    procedure Seed() begin B[2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
}
report 50100 "X Report" {
    ProcessingOnly = true;
    var B: array[3] of Codeunit "X Box"; N: array[3] of Text;
    procedure Seed() begin B[2].SetVal('b'); N[2] := 'b'; end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
    procedure Texts(): array[3] of Text begin exit(N); end;
}
codeunit 50101 Prov {
    var GR: Record "X Rec"; GP: Page "X Page Two"; GRep: Report "X Report";
    procedure OfPageTwo(): array[3] of Codeunit "X Box" var P: Page "X Page Two"; begin P.Seed(); exit(P.Boxes()); end;
    procedure OfPageExtension(): array[3] of Codeunit "X Box" var P: Page "X Page Two"; begin P.SeedE(); exit(P.BoxesE()); end;
    procedure OfPageHold(): array[3] of Codeunit "X Box" var P: Page "X Page Two"; H: Codeunit "X Hold"; begin H := P.GetHold(); exit(H.Boxes()); end;
    procedure OfPageForwarded(): array[3] of Codeunit "X Box" begin exit(OfPage()); end;
    procedure OfGlobalPage(): array[3] of Codeunit "X Box" begin GP.Seed(); exit(GP.Boxes()); end;
    procedure OfGlobalReport(): array[3] of Codeunit "X Box" begin GRep.Seed(); exit(GRep.Boxes()); end;
    procedure OfSingle(): array[3] of Codeunit "X Box" var S: Codeunit "X Single"; begin GP.UseSingle(); exit(S.Boxes()); end;
    procedure OfGlobalExtension(): array[3] of Codeunit "X Box" begin GR.SeedE(); exit(GR.BoxesE()); end;
    procedure OfRecord(): array[3] of Codeunit "X Box" var R: Record "X Rec"; begin R.Seed(); exit(R.Boxes()); end;
    procedure OfTemporary(): array[3] of Codeunit "X Box" var R: Record "X Rec" temporary; begin R.Seed(); exit(R.Boxes()); end;
    procedure OfRecords(): array[3] of Codeunit "X Box" var R: array[2] of Record "X Rec"; begin R[1].Seed(); exit(R[1].Boxes()); end;
    procedure OfExtension(): array[3] of Codeunit "X Box" var R: Record "X Rec"; begin R.SeedE(); exit(R.BoxesE()); end;
    procedure OfPage(): array[3] of Codeunit "X Box" var P: Page "X Page"; begin P.Seed(); exit(P.Boxes()); end;
    procedure OfReport(): array[3] of Codeunit "X Box" var P: Report "X Report"; begin P.Seed(); exit(P.Boxes()); end;
    procedure TextsOfPage(): array[3] of Text var P: Page "X Page"; begin P.Seed(); exit(P.Texts()); end;
    procedure TextsOfReport(): array[3] of Text var P: Report "X Report"; begin P.Seed(); exit(P.Texts()); end;
    procedure OfNested(): array[3] of Codeunit "X Box" var H: Codeunit "X Rec Hold"; begin exit(H.Boxes()); end;
    procedure OfInterface(): array[3] of Codeunit "X Box" var I: Interface "X IHold"; begin I := Make(); exit(I.Boxes()); end;
    procedure OfVariant(): array[3] of Codeunit "X Box" var H: Codeunit "X Hold"; V: Variant; begin H.Seed(); V := H; exit(H.Boxes()); end;
    procedure OfCodeunits(): array[3] of Codeunit "X Box" var H: array[2] of Codeunit "X Hold"; begin H[1].Seed(); exit(H[1].Boxes()); end;
    procedure OfCall(): array[3] of Codeunit "X Box" begin exit(Make().Boxes()); end;
    procedure OfRow(): array[3] of Codeunit "X Box" var H: array[2] of Codeunit "X Hold"; begin H[1].Seed(); exit(H[1].Row()); end;
    procedure Forwarded(): array[3] of Codeunit "X Box" begin exit(OfRecord()); end;
    procedure OfCodeunit(): array[3] of Codeunit "X Box" var H: Codeunit "X Hold"; begin H.Seed(); exit(H.Boxes()); end;
    procedure OfVarRecord(var R: Record "X Rec"): array[3] of Codeunit "X Box" begin R.Seed(); exit(R.Boxes()); end;
    procedure OfByValue(R: Record "X Rec"): array[3] of Codeunit "X Box" begin R.Seed(); exit(R.Boxes()); end;
    procedure OfGlobal(): array[3] of Codeunit "X Box" begin GR.Seed(); exit(GR.Boxes()); end;
    procedure Ring1(): Text begin exit(Ringed1()[2].GetVal()); end;
    procedure Ring2(): Text begin exit(Ringed2()[2].GetVal()); end;
    procedure Ring3(): Text begin exit(Ringed3()[2].GetVal()); end;
    local procedure Ringed1(): array[3] of Codeunit "X Box" var H: Codeunit "X Hold";
    begin H.Seed(); H.Tie(H); exit(H.Boxes()); end;
    local procedure Ringed2(): array[3] of Codeunit "X Box" var H, I: Codeunit "X Hold";
    begin H.Seed(); H.Tie(I); I.Tie(H); exit(H.Boxes()); end;
    local procedure Ringed3(): array[3] of Codeunit "X Box" var H, I, J: Codeunit "X Hold";
    begin H.Seed(); H.Tie(I); I.Tie(J); J.Tie(H); exit(H.Boxes()); end;
    local procedure Make(): Codeunit "X Hold" var H: Codeunit "X Hold"; begin H.Seed(); exit(H); end;
    local procedure Echo(var A: array[3] of Codeunit "X Box"): array[3] of Codeunit "X Box" begin exit(A); end;

    procedure Read(): Text begin exit(@CALL@[2].GetVal()); end;
    procedure Copied(): Text var L: array[3] of Codeunit "X Box"; begin CopyArray(L, @CALL@, 1); exit(L[2].GetVal()); end;
    procedure ReadVar(): Text var R: Record "X Rec"; begin exit(OfVarRecord(R)[2].GetVal()); end;
    procedure ReadDirect(): Text var R: Record "X Rec"; begin R.Seed(); exit(R.Boxes()[2].GetVal()); end;
    procedure ReadNamed() A: array[3] of Codeunit "X Box" begin A[2].SetVal('b'); exit(Echo(A)); end;
}
"#;

fn holder(call: &str, routine: &str) -> String {
    match run_in(&HOLDERS.replace("@CALL@", call), "Prov", routine) {
        Err(al_builtins::native::Signal::Unsupported(why)) => format!("refused: {}", why.into_reason()),
        other => text(other),
    }
}

#[test]
fn an_array_whose_holder_is_not_measured_and_gone_refuses_the_element_read_only() {
    let calls = [
        "OfRecords()",
        "OfInterface()",
        "OfVariant()",
        "OfCodeunits()",
        "OfCall()",
        "OfRow()",
    ];
    let mut wrong = Vec::new();
    for call in calls {
        let (read, copied) = (holder(call, "Read"), holder(call, "Copied"));
        if !(read.starts_with("refused: ") && read.contains("whose holder is gone")) || copied != "b" {
            wrong.push(format!("{call}: read {read}, copied {copied}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// A page and a report keep main's refusal, and the refusal names the kind: the runner's own references keep such an instance
/// alive, with a page extension or after `RunRequestPage` (al-test-cli suite `returned_array_report.rs`) also past the frame that BC
/// ends it with. An array a codeunit holds refuses too when a page holds the codeunit.
#[test]
fn an_array_of_a_page_or_report_refuses_the_element_read_only() {
    let calls = [
        ("OfPage()", "page"),
        ("OfPageTwo()", "page"),
        ("OfPageExtension()", "pageextension"),
        ("OfPageHold()", "page"),
        ("OfPageForwarded()", "page"),
        ("OfGlobalPage()", "page"),
        ("OfReport()", "report"),
        ("OfGlobalReport()", "report"),
    ];
    let mut wrong = Vec::new();
    for (call, kind) in calls {
        let (read, copied) = (holder(call, "Read"), holder(call, "Copied"));
        if !read.ends_with(&format!("whose holder is not served: {kind}")) || copied != "b" {
            wrong.push(format!("{call}: read {read}, copied {copied}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// The refusal goes by the object that returned the array, for every element type.
#[test]
fn a_page_or_report_array_of_any_element_type_refuses_the_element_read_only() {
    let src = HOLDERS.replace("@CALL@", "OfGlobal()")
        + r#"
codeunit 50109 "X Texts" {
    var P: Codeunit Prov;
    procedure OfPage(): Text begin exit(P.TextsOfPage()[2]); end;
    procedure OfReport(): Text begin exit(P.TextsOfReport()[2]); end;
    procedure CopyOfPage(): Text var L: array[3] of Text; begin CopyArray(L, P.TextsOfPage(), 1); exit(L[2]); end;
}
"#;
    let read = |object: &str, routine: &str| match run_in(&src, object, routine) {
        Err(al_builtins::native::Signal::Unsupported(why)) => format!("refused: {}", why.into_reason()),
        other => text(other),
    };
    for (object, routine, kind) in [("X Texts", "OfPage", "page"), ("X Texts", "OfReport", "report")] {
        let got = read(object, routine);
        assert!(
            got.ends_with(&format!("whose holder is not served: {kind}")),
            "{routine}: {got}"
        );
    }
    assert_eq!(read("X Texts", "CopyOfPage"), "b");
}

/// The controls: the caller, a global or the named result holds the array, or codeunits that hold each other in a circle
/// (BC keeps their elements); and the measured holders of the frame that die.
#[test]
fn an_array_a_live_record_holds_reads() {
    for (call, routine) in [
        ("OfGlobal()", "Read"),
        ("OfGlobal()", "Copied"),
        ("OfGlobal()", "ReadVar"),
        ("OfGlobal()", "ReadDirect"),
        ("OfGlobalExtension()", "Read"),
        ("OfGlobalExtension()", "Copied"),
        ("OfSingle()", "Read"),
        ("ReadNamed()", "Read"),
    ] {
        assert_eq!(holder(call, routine), "b", "{call} {routine}");
    }
    let dead = [
        "OfCodeunit()",
        "OfRecord()",
        "OfTemporary()",
        "OfByValue(GR)",
        "OfExtension()",
        "OfNested()",
        "Forwarded()",
    ];
    for call in dead {
        let dead = holder(call, "Read");
        assert!(
            dead.contains("real BC raises an unexpected CLR exception"),
            "{call}: {dead}"
        );
    }
    for ring in ["Ring1", "Ring2", "Ring3"] {
        assert_eq!(holder("OfGlobal()", ring), "b", "{ring}");
    }
}

/// `Clear` of a JsonObject element changes nothing, in one dimension and in two (assumption `json-variable-object-and-node`;
/// cell `JObj_Clear2` of the neighbor app 9890-element-of-returned-array-review-r10 reads the element off a returned array).
#[test]
fn a_cleared_json_object_element_read_off_the_array() {
    let src = r#"
codeunit 50101 Prov {
    var Saved: array[2] of JsonObject; Grid: array[2, 2] of JsonObject;
    procedure Get(): array[2] of JsonObject begin exit(Saved); end;
    procedure GetGrid(): array[2, 2] of JsonObject begin exit(Grid); end;
    procedure Fill() begin Saved[2].Add('k', 'b'); Clear(Saved[2]); Grid[1, 1].Add('k', 'a'); Grid[1, 2].Add('k', 'b'); Clear(Grid[1, 2]); end;
    procedure Kept() S: Text begin Fill(); Get()[2].WriteTo(S); end;
    procedure Cleared() S: Text begin Fill(); GetGrid()[1, 2].WriteTo(S); end;
    procedure Other() S: Text begin Fill(); GetGrid()[1, 1].WriteTo(S); end;
    procedure Replaced() S: Text var J: JsonObject; begin Fill(); J.Add('k', 'n'); Grid[1, 2] := J; GetGrid()[1, 2].WriteTo(S); end;
}
"#;
    let text = |r: &str| al_testkit::text(al_testkit::run_in(src, "Prov", r));
    assert_eq!(text("Kept"), r#"{"k":"b"}"#);
    assert_eq!(text("Cleared"), r#"{"k":"b"}"#);
    assert_eq!(text("Other"), r#"{"k":"a"}"#);
    assert_eq!(text("Replaced"), r#"{"k":"n"}"#);
}
