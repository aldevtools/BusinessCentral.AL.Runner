//! `CopyArray` and an array passed by value make a new object on the same node of each element of an array of a Json type:
//! a write through the node shows in both, a `ReadFrom` of one leaves the other (assumption
//! `json-variable-object-and-node`; the corpus tests are in its probe pull request).

use al_testkit::{run_in, text};

const SRC: &str = r#"
codeunit 50100 Copies {
    procedure CopyThenAdd(): Text
    var A: array[3] of JsonObject; B: array[3] of JsonObject;
    begin
        A[2].Add('k', 'b'); CopyArray(B, A, 1); B[2].Add('n', 1);
        exit(Format(A[2]) + Format(B[2]));
    end;
    procedure CopyThenReadFrom(): Text
    var A: array[3] of JsonObject; B: array[3] of JsonObject;
    begin
        A[2].Add('k', 'b'); CopyArray(B, A, 1); B[2].ReadFrom('{"rf":1}');
        exit(Format(A[2]) + Format(B[2]));
    end;
    procedure CopyThenReadSource(): Text
    var A: array[3] of JsonObject; B: array[3] of JsonObject;
    begin
        A[2].Add('k', 'b'); CopyArray(B, A, 1); A[2].ReadFrom('{"rf":1}');
        exit(Format(A[2]) + Format(B[2]));
    end;
    procedure ByValue(): Text
    var A: array[3] of JsonObject;
    begin
        A[2].Add('k', 'b');
        exit(Callee(A) + Format(A[2]));
    end;
    procedure NeverUsed(): Text
    var A: array[1] of JsonArray; B: array[1] of JsonArray; T: array[1] of JsonToken; U: array[1] of JsonToken;
        Held: JsonArray; Item: JsonToken; N: Integer;
    begin
        CopyArray(B, A, 1); foreach Item in B[1] do N += 1;
        CopyArray(U, T, 1); Held.Add('x');
        exit(Format(N) + '|' + Format(Held.IndexOf(U[1])));
    end;
    local procedure Callee(B: array[3] of JsonObject): Text
    begin
        B[2].Add('n', 1); B[2].ReadFrom('{"rf":1}');
        exit(Format(B[2]));
    end;
}
"#;

fn run(procedure: &str) -> String {
    text(run_in(SRC, "Copies", procedure))
}

#[test]
fn a_copied_element_shares_the_node() {
    assert_eq!(run("CopyThenAdd"), r#"{"k":"b","n":1}{"k":"b","n":1}"#);
}

#[test]
fn read_from_on_the_copy_leaves_the_source() {
    assert_eq!(run("CopyThenReadFrom"), r#"{"k":"b"}{"rf":1}"#);
}

#[test]
fn read_from_on_the_source_leaves_the_copy() {
    assert_eq!(run("CopyThenReadSource"), r#"{"rf":1}{"k":"b"}"#);
}

#[test]
fn an_array_by_value_shares_the_nodes_and_not_the_objects() {
    assert_eq!(run("ByValue"), r#"{"rf":1}{"k":"b","n":1}"#);
}

/// The copy of a never-used element is still a never-used variable: it has no items and is in no array.
#[test]
fn a_copy_of_a_never_used_element_is_never_used() {
    assert_eq!(run("NeverUsed"), "0|-1");
}
