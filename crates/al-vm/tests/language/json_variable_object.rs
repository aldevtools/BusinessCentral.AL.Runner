//! Where a Json variable passes the assumption `json-variable-object-and-node` (al-builtins `json/var.rs`): each result
//! only the model measures is flagged, and the shapes the pinned corpus has stay clean. The results themselves are in the
//! probe pull request of the assumption.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_testkit::{run_in, text};

const SRC: &str = r#"
codeunit 50100 Marks {
    procedure WriteWithTokenTakenBefore(): Text
    var V: JsonValue; T: JsonToken; R: JsonObject;
    begin
        V.SetValue('b'); T := V.AsToken(); R.Add('g', V); V.SetValue('m');
        exit(Format(V) + TextOf(T) + Format(R));
    end;
    procedure WriteWithTokenTakenAfter(): Text
    var V: JsonValue; T: JsonToken; R: JsonObject;
    begin
        V.SetValue('b'); R.Add('g', V); T := V.AsToken(); T.ReadFrom('"m"');
        exit(Format(V) + TextOf(T) + Format(R));
    end;
    procedure PathOfAdded(): Text
    var V: JsonValue; R: JsonObject;
    begin
        V.SetValue('b'); R.Add('g', V);
        exit(V.Path());
    end;
    procedure AddTwiceWithASet(): Text
    var V: JsonValue; R: JsonObject;
    begin
        V.SetValue('b'); R.Add('g', V); V.SetValue('m'); R.Add('h', V);
        exit(Format(V) + Format(R));
    end;
    procedure WriteThroughAMemberToken(): Text
    var V: JsonValue; T: JsonToken; R: JsonObject;
    begin
        R.ReadFrom('{"g":"b"}'); R.Get('g', T); V := T.AsValue(); V.SetValue('m');
        exit(Format(V) + T.Path() + Format(R));
    end;
    procedure WriteAMemberWithTwoNames(): Text
    var T: JsonToken; Same: JsonToken; R: JsonObject;
    begin
        R.ReadFrom('{"g":"b"}'); R.Get('g', T); Same := T; T.ReadFrom('"m"');
        exit(TextOf(T) + TextOf(Same) + Format(R));
    end;
    local procedure TextOf(T: JsonToken) Out: Text
    begin
        T.WriteTo(Out);
    end;
}
"#;

fn run(procedure: &str) -> (String, bool) {
    clear_hits();
    let out = text(run_in(SRC, "Marks", procedure));
    (out, take_hits().contains(&Assumption::JsonVariableObjectAndNode))
}

/// Before a container held the node of an added scalar, the token stayed with the variable.
#[test]
fn a_write_to_an_added_value_with_another_object_on_its_node_is_flagged() {
    let flagged = |out: &str| (out.to_string(), true);
    assert_eq!(run("WriteWithTokenTakenBefore"), flagged(r#""m""b"{"g":"b"}"#));
    assert_eq!(run("WriteWithTokenTakenAfter"), flagged(r#""b""m"{"g":"b"}"#));
}

#[test]
fn a_write_to_a_member_that_two_names_share_is_flagged() {
    assert_eq!(run("WriteAMemberWithTwoNames"), (r#""m""m"{"g":"b"}"#.into(), true));
}

#[test]
fn the_path_of_an_added_value_is_flagged() {
    assert_eq!(run("PathOfAdded"), ("g".into(), true));
}

/// corpus:"PA Json Contracts"/ValueTypes_DurationTimeDateTime; corpus:"LT JsT WriteTo Streams"/ModifyNestedThroughToken.
#[test]
fn the_pinned_writes_stay_clean() {
    let clean = |out: &str| (out.to_string(), false);
    assert_eq!(run("AddTwiceWithASet"), clean(r#""m"{"g":"b","h":"m"}"#));
    assert_eq!(run("WriteThroughAMemberToken"), clean(r#""m"g{"g":"b"}"#));
}
