//! `Clear` of an element of an array of codeunits empties the instance the element shares, for every holder; `Clear` of a
//! variable, a `var` parameter or a `Variant` element gives only that one up (al-runner issue 9891). Measured on the 28 series,
//! minor 5, with a standalone app: each expectation is the cell of the same name. `ClearAll` of the global arrays in
//! `CuClearAllDst` empties both on BC too; the runner still refuses it.

use al_testkit::{run_in, text};

const CELLS: &[(&str, &str, &str)] = &[
    (
        "ClrB_ThenSetB",
        "Use(); CopyArray(B, A, 1); Clear(B[1]); R(A[1]); R(B[1]); B[1].SetVal('n'); R(A[1]); R(B[1]); R(A[2]);",
        "//n/n/b/",
    ),
    (
        "ClrB_HolderBefore",
        "Use(); C := A[1]; CopyArray(B, A, 1); Clear(B[1]); R(A[1]); R(B[1]); R(C); B[1].SetVal('n'); R(A[1]); R(C);",
        "///n/n/",
    ),
    (
        "ClrHolder",
        "Use(); CopyArray(B, A, 1); C := B[1]; Clear(C); R(A[1]); R(B[1]); R(C);",
        "a/a//",
    ),
    (
        "AssignedElem_Clr",
        "Use(); B[1] := A[1]; Clear(B[1]); R(A[1]); R(B[1]);",
        "//",
    ),
    (
        "AssignIntoB_Clr",
        "Use(); CopyArray(B, A, 1); C.SetVal('c'); B[1] := C; Clear(B[1]); R(A[1]); R(B[1]); R(C);",
        "a///",
    ),
    (
        "Unused_ClrB_Set",
        "CopyArray(B, A, 1); Clear(B[1]); B[1].SetVal('n'); R(A[1]); R(B[1]);",
        "n/n/",
    ),
    (
        "Whole_ClrB_Set",
        "Use(); CopyArray(B, A, 1); Clear(B); R(A[1]); R(A[2]); B[1].SetVal('n'); R(A[1]); R(B[1]);",
        "//n/n/",
    ),
    (
        "Whole_Unused_ClrB",
        "CopyArray(B, A, 1); Clear(B); B[1].SetVal('n'); R(A[1]); R(B[1]);",
        "n/n/",
    ),
    (
        "Recopied_ClrB",
        "Use(); E[1].SetVal('e'); CopyArray(B, A, 1); CopyArray(B, E, 1); Clear(B[1]); R(A[1]); R(B[1]); R(E[1]);",
        "a///",
    ),
    (
        "Offset_ClrB",
        "Use(); CopyArray(P, A, 2, 2); Clear(P[1]); R(A[1]); R(A[2]); R(A[3]); R(P[1]); R(P[2]);",
        "a//d//d/",
    ),
    (
        "VarParam_Clr",
        "Use(); CopyArray(B, A, 1); ClearVar(B[1]); R(A[1]); R(B[1]);",
        "a//",
    ),
    ("ByVal_ClrElem", "Use(); ByValClear(A); R(A[1]); R(A[2]);", "//b/"),
    ("ByVal_ClrWhole", "Use(); ByValClearAll(A); R(A[1]); R(A[2]);", "///"),
    (
        "Row_Dst_Clr",
        "Use(); CopyArray(M[2], A, 1); Clear(M[2, 1]); R(A[1]); R(M[2, 1]); R(A[2]); R(M[2, 2]);",
        "//b/b/",
    ),
    (
        "Row_Src_Clr",
        "M[2, 1].SetVal('m'); CopyArray(B, M[2], 1); Clear(B[1]); R(M[2, 1]); R(B[1]);",
        "//",
    ),
    (
        "Var_Clr",
        "Use(); VA[1] := A[1]; CopyArray(VB, VA, 1); Clear(VB[1]); C := VA[1]; R(C); R(A[1]);",
        "a/a/",
    ),
    (
        "CuClearAllDst",
        "A[1].SetVal('a'); CopyArray(B, A, 1); ClearAll(); Clear(B); S := ''; R(A[1]); R(B[1]);",
        "//",
    ),
];

const VARS: &str = r#"A: array[3] of Codeunit "X Box"; B: array[3] of Codeunit "X Box"; E: array[3] of Codeunit "X Box";
    P: array[2] of Codeunit "X Box"; M: array[2, 3] of Codeunit "X Box"; C: Codeunit "X Box";
    VA: array[3] of Variant; VB: array[3] of Variant;"#;

fn source(body: &str, global: bool) -> String {
    let body = body.replace("Use();", "A[1].SetVal('a'); A[2].SetVal('b'); A[3].SetVal('d');");
    let (globals, locals) = if global { (VARS, "") } else { ("", VARS) };
    format!(
        r#"
codeunit 50100 "X Box" {{ var V: Text; procedure SetVal(N: Text) begin V := N; end; procedure GetVal(): Text begin exit(V); end; }}
codeunit 50101 Cells {{
    var S: Text; {globals}
    procedure Cell(): Text var {locals} Dummy: Integer; begin {body} exit(S); end;
    local procedure R(var X: Codeunit "X Box") begin S += X.GetVal() + '/'; end;
    local procedure ClearVar(var X: Codeunit "X Box") begin Clear(X); end;
    local procedure ByValClear(X: array[3] of Codeunit "X Box") begin Clear(X[1]); R(X[1]); end;
    local procedure ByValClearAll(X: array[3] of Codeunit "X Box") begin Clear(X); R(X[1]); end;
}}
"#
    )
}

#[test]
fn clear_of_a_codeunit_element_gives_the_measured_values() {
    let mut wrong = Vec::new();
    for (name, body, want) in CELLS {
        let global = [
            "ClrB_ThenSetB",
            "ClrB_HolderBefore",
            "Unused_ClrB_Set",
            "Whole_ClrB_Set",
        ]
        .contains(name);
        for in_globals in [false, true].into_iter().take(1 + usize::from(global)) {
            let got = match run_in(&source(body, in_globals), "Cells", "Cell") {
                Err(e) => format!("{e:?}"),
                ok => text(ok),
            };
            if got != *want {
                wrong.push(format!("{name} (global {in_globals}): want {want}, got {got}"));
            }
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
