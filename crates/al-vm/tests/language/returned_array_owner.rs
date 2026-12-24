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

/// `Clear(Saved[2])` of a JsonObject element of a one-dimensional array changes nothing (assumption
/// `json-variable-object-and-node`). In an array of two dimensions the runner empties the element, which BC is not measured
/// to do: the read off the returned array refuses for that element only, until the element takes another object.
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
    let cleared = format!("{:?}", al_testkit::run_in(src, "Prov", "Cleared"));
    assert!(cleared.contains("(not measured)"), "{cleared}");
    assert_eq!(text("Other"), r#"{"k":"a"}"#);
    assert_eq!(text("Replaced"), r#"{"k":"n"}"#);
}
