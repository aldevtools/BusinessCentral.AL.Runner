//! `CopyArray` of an array of records copies each element as a by-value array parameter does (al-runner issue 11229): the
//! copy's Get, Modify and Delete leave the source element as it was, and a temporary element's copy has an empty table.
//! Measured on local arrays and on a named result with a standalone app (issue 11229; corpus PR 2556 holds the caller cells).

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50100 "X Rec" { fields { field(1; Code; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; Code) { } } }
codeunit 50101 Consumer {
    var G: array[3] of Record "X Rec"; T: array[3] of Record "X Rec" temporary;
    local procedure Fill()
    var I: Integer; R: Record "X Rec";
    begin
        R.DeleteAll();
        for I := 1 to 3 do begin
            G[I].Code := 'G' + Format(I); G[I].Name := Format(I); G[I].Insert();
            T[I].Code := 'G' + Format(I); T[I].Name := Format(I); T[I].Insert();
        end;
    end;
    procedure StoredGet(): Text
    var L: array[3] of Record "X Rec";
    begin
        Fill(); CopyArray(L, G, 1);
        L[2].Get('G3'); L[2].Name := 'x';
        exit(L[2].Code + '|' + G[2].Code + '|' + G[2].Name);
    end;
    procedure StoredFilter(): Text
    var L: array[3] of Record "X Rec";
    begin
        Fill(); CopyArray(L, G, 1);
        L[2].SetRange(Code, 'ZZ');
        exit(G[2].GetFilters() + '|' + Format(G[2].Count()));
    end;
    procedure TemporaryGet(): Text
    var L: array[3] of Record "X Rec" temporary;
    begin
        Fill(); CopyArray(L, T, 1);
        exit(L[2].Code + '|' + Format(L[2].Get('G2')) + '|' + Format(T[2].Count()));
    end;
}
"#;

#[test]
fn copyarray_copies_a_stored_record_element() {
    assert_eq!(text(run_in(SRC, "Consumer", "StoredGet")), "G3|G2|2");
    assert_eq!(text(run_in(SRC, "Consumer", "StoredFilter")), "|3");
}

#[test]
fn copyarray_gives_a_temporary_record_element_an_empty_table() {
    assert_eq!(text(run_in(SRC, "Consumer", "TemporaryGet")), "G2|No|3");
}
