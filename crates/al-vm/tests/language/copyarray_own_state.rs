//! `CopyArray` of record elements gives the field values only: the destination keeps its own filter and its own temporary rows
//! (one table for the whole array) and takes none of the source's (al-runner issue 9891). A Variant element that holds a record takes a copy of it, one that
//! holds a codeunit shares it. Measured on the 28 series, minor 5, with a standalone app (table "CopyArray alone": local and
//! global arrays agree).

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50100 "X Rec" { fields { field(1; Code; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; Code) { } } }
codeunit 50102 Box { var N: Integer; procedure Put(V: Integer) begin N := V; end; procedure Read(): Integer begin exit(N); end; }
codeunit 50101 Consumer {
    var A: array[2] of Record "X Rec"; T: array[2] of Record "X Rec" temporary;
    local procedure Fill()
    var I: Integer;
    begin
        A[1].DeleteAll();
        for I := 1 to 2 do begin
            A[I].Code := 'A' + Format(I); A[I].Name := Format(I); A[I].Insert();
            T[I].Code := 'T' + Format(I); T[I].Insert();
        end;
    end;
    procedure OwnFilter(): Text
    var B: array[2] of Record "X Rec";
    begin
        Fill(); A[2].SetRange(Code, 'A2'); B[1].SetRange(Name, '1');
        CopyArray(B, A, 1);
        exit(B[1].Code + '|' + B[1].GetFilters() + '|' + B[2].Code + '|' + B[2].GetFilters());
    end;
    procedure OwnRows(): Text
    var B: array[2] of Record "X Rec" temporary;
    begin
        Fill(); B[1].Code := 'B1'; B[1].Insert(); B[1].Code := 'B2'; B[1].Insert();
        CopyArray(B, T, 1);
        exit(B[1].Code + '|' + Format(B[1].Count()) + '|' + Format(B[2].Count()) + '|' + Format(T[1].Count()));
    end;
    procedure OntoItself(): Text
    begin
        Fill(); A[1].Name := 'a'; A[2].Name := 'b'; A[2].SetRange(Name, 'b');
        CopyArray(A, A, 1);
        exit(A[1].Name + '|' + A[2].Name + '|' + A[2].GetFilters());
    end;
    procedure RowOfTwo(): Text
    var B: array[2, 2] of Record "X Rec";
    begin
        Fill(); CopyArray(B[2], A, 1); A[1].Name := 'late';
        B[2, 2].Name := 'own';
        exit(B[2, 1].Code + '|' + B[2, 1].Name + '|' + B[1, 1].Code + '|' + A[2].Name);
    end;
    procedure InVariant(): Text
    var V: array[2] of Variant; W: array[2] of Variant; R: Record "X Rec"; C: Codeunit Box; D: Codeunit Box;
    begin
        Fill(); C.Put(1); V[1] := A[1]; V[2] := C;
        CopyArray(W, V, 1);
        C.Put(2); R := W[1]; D := W[2];
        exit(R.Code + '|' + Format(D.Read()));
    end;
    procedure Shared(): Text
    var C: array[2] of Codeunit Box; D: array[2] of Codeunit Box;
    begin
        C[1].Put(1); CopyArray(D, C, 1); D[1].Put(5);
        exit(Format(C[1].Read()) + '|' + Format(D[2].Read()));
    end;
}
"#;

#[track_caller]
fn gives(procedure: &str, want: &str) {
    assert_eq!(text(run_in(SRC, "Consumer", procedure)), want);
}

#[test]
fn the_destination_keeps_its_own_filter_and_rows() {
    gives("OwnFilter", "A1|Name: 1|A2|");
    gives("OwnRows", "T1|2|2|2");
}

#[test]
fn a_row_of_a_two_dimensional_destination_takes_the_values() {
    gives("RowOfTwo", "A1|1||2");
}

#[test]
fn a_variant_element_copies_its_record_and_shares_its_codeunit() {
    gives("InVariant", "A1|2");
    gives("Shared", "5|0");
}

/// Main panicked here ("RefCell already borrowed"): the two arguments are one array.
#[test]
fn an_array_copied_onto_itself_stays_as_it_is() {
    gives("OntoItself", "a|b|Name: b");
}
