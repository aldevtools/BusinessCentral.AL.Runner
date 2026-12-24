//! An element of an array that holds the elements of a by-value array parameter, read after the parameter's procedure
//! returned (`P.ByValue()[2]` with `exit(Echo(G))`, `Echo(A: array[3] of T)`, `exit(A)`). BC ends the test with an
//! exception that asserterror and a TryFunction do not catch, for an array of Record, Codeunit, Interface or Variant; an
//! array of Integer reads normally. Measured on the 28 series, minor 5 (corpus pull request 2570,
//! `ReturnedArrayByValueParam.al`).

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50100 "X Rec" { fields { field(1; Code; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; Code) { } } }
codeunit 50102 "X Box" { var V: Text; procedure SetVal(T: Text) begin V := T; end; procedure GetVal(): Text begin exit(V); end; }
codeunit 50101 Prov {
    var G: array[3] of Record "X Rec" temporary; B: array[3] of Codeunit "X Box"; V: array[3] of Variant; N: array[3] of Integer;
    procedure Echo(A: array[3] of Record "X Rec" temporary): array[3] of Record "X Rec" temporary begin exit(A); end;
    procedure EchoNamed(A: array[3] of Record "X Rec" temporary) R: array[3] of Record "X Rec" temporary begin CopyArray(R, A, 1); end;
    procedure EchoBox(A: array[3] of Codeunit "X Box"): array[3] of Codeunit "X Box" begin exit(A); end;
    procedure EchoVar(A: array[3] of Variant): array[3] of Variant begin exit(A); end;
    procedure EchoInt(A: array[3] of Integer): array[3] of Integer begin exit(A); end;
    procedure ByValue(): array[3] of Record "X Rec" temporary begin exit(Echo(G)); end;
    procedure Direct(): Text begin exit(Echo(G)[2].Name); end;
    procedure Forwarded(): Text begin exit(ByValue()[2].Name); end;
    procedure Named(): Text begin G[2].Name := 'b'; exit(EchoNamed(G)[2].Name); end;
    procedure CopyOfEcho() R: array[3] of Record "X Rec" temporary begin CopyArray(R, Echo(G), 1); end;
    procedure CopyEcho(): Text begin exit(CopyOfEcho()[2].Name); end;
    procedure CopyLocal(): Text var L: array[3] of Record "X Rec" temporary; begin CopyArray(L, ByValue(), 1); exit(L[2].Name); end;
    procedure Box(): Text begin B[2].SetVal('b'); exit(EchoBox(B)[2].GetVal()); end;
    procedure Variant(): Text begin V[2] := 2; exit(Format(EchoVar(V)[2])); end;
    procedure Int(): Text begin N[2] := 2; exit(Format(EchoInt(N)[2])); end;
    procedure InCallee(): Text begin exit(Inner(G)); end;
    local procedure Inner(A: array[3] of Record "X Rec" temporary): Text var L: array[3] of Record "X Rec" temporary; begin A[2].Name := 'in'; CopyArray(L, A, 1); exit(L[2].Name); end;
}
"#;

fn refused(routine: &str) -> String {
    match run_in(SRC, "Prov", routine) {
        Err(al_builtins::native::Signal::Unsupported(why)) => why.into_reason(),
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

#[test]
fn an_element_of_a_returned_by_value_parameter_is_refused() {
    for routine in [
        "Direct",
        "Forwarded",
        "Box",
        "Variant",
    ] {
        let why = refused(routine);
        assert!(
            why.contains("real BC raises an unexpected CLR exception no AL code catches"),
            "{routine}: {why}"
        );
    }
}

// A named return value that CopyArray fills from the parameter keeps its own elements, so the read gives the value: BC 28.5,
// probe cell `NamedVal` of table RecT (temporary, `G[2].Name` seeded 'b') reads `b`.
#[test]
fn an_element_of_a_named_return_filled_from_the_parameter_reads_its_value() {
    assert_eq!(text(run_in(SRC, "Prov", "Named")), "b");
}

// CopyArray of Record elements off the returned array: BC 28.5, probe cells `Plain_CopyEcho` and `Plain_CopyByValue` (temporary
// records, `X RecT`) raise this and no AL code catches it.
#[test]
fn a_copy_array_of_returned_record_elements_raises_as_bc() {
    for routine in ["CopyEcho", "CopyLocal"] {
        match run_in(SRC, "Prov", routine) {
            Err(al_builtins::native::Signal::Uncatchable(e)) => assert_eq!(
                e.message,
                "Unexpected CLR exception thrown.: System.ArgumentNullException: Value cannot be null. (Parameter 'fromRecord')",
                "{routine}"
            ),
            other => panic!("{routine}: expected BC's error, got {other:?}"),
        }
    }
}

#[test]
fn an_integer_element_and_a_copy_inside_the_procedure_read_normally() {
    assert_eq!(text(run_in(SRC, "Prov", "Int")), "2");
    assert_eq!(text(run_in(SRC, "Prov", "InCallee")), "in");
}
