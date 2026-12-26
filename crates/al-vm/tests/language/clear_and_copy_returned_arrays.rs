//! What the corpus cannot hold of al-runner issues 9891 and 11508: `CopyArray` of the dead records of a returned array ends the
//! test with BC's exception (no AL code catches it), and `Clear` of a whole array of Variant leaves every element empty.
//! Measured on the 28 series, minor 5, with a standalone app.

use al_builtins::native::Signal;
use al_testkit::{run_in, text};

const SOURCE: &str = r#"
table 50100 "X Row" { fields { field(1; "No."; Integer) { } } }
codeunit 50101 Cells {
    procedure DeadRecords()
    var L: array[2] of Record "X Row" temporary;
    begin
        CopyArray(L, Echo(L), 1);
    end;

    procedure VariantClear(): Text
    var V: array[3] of Variant;
    begin
        V[1] := 5;
        V[2] := 'x';
        Clear(V);
        exit(Format(V[1].IsInteger()) + '/' + Format(V[2].IsText()) + '/' + Format(V[1]));
    end;

    local procedure Echo(A: array[2] of Record "X Row" temporary): array[2] of Record "X Row" temporary
    begin
        exit(A);
    end;
}
"#;

#[test]
fn copy_array_of_dead_records_raises_what_bc_raises() {
    let Err(Signal::Uncatchable(e)) = run_in(SOURCE, "Cells", "DeadRecords") else {
        panic!("expected an error no AL code catches");
    };
    assert_eq!(
        e.message,
        "Unexpected CLR exception thrown.: System.ArgumentNullException: Value cannot be null. (Parameter 'fromRecord')"
    );
}

#[test]
fn clear_of_a_variant_array_empties_every_element() {
    assert_eq!(text(run_in(SOURCE, "Cells", "VariantClear")), "No/No/");
}
