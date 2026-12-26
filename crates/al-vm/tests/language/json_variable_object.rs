//! Where a Json variable passes the assumption `json-variable-object-and-node` (al-builtins `json/var.rs`): each result
//! only the model measures is flagged, and the shapes the pinned corpus has stay clean. The results themselves are in the
//! probe pull request of the assumption.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_testkit::{run_in, text};

const SRC: &str = r#"
codeunit 50100 Marks {
    var GlobalToken: JsonToken;
    procedure WriteThroughAReturnedGlobal(): Text
    var R: JsonObject;
    begin
        R.ReadFrom('{"g":"b"}'); R.Get('g', GlobalToken); ReturnGlobal().ReadFrom('"m"');
        exit(TextOf(GlobalToken) + Format(R));
    end;
    local procedure ReturnGlobal(): JsonToken
    begin
        exit(GlobalToken);
    end;
    procedure WriteThroughAListElement(): Text
    var L: List of [JsonToken]; R: JsonObject;
    begin
        R.ReadFrom('{"g":"b"}'); AddMember(L, R); L.Get(1).ReadFrom('"m"');
        exit(TextOf(L.Get(1)) + Format(R));
    end;
    local procedure AddMember(L: List of [JsonToken]; R: JsonObject)
    var T: JsonToken;
    begin
        R.Get('g', T); L.Add(T);
    end;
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
    procedure ReadIntoACopyOfAnUnusedElement(): Text
    var G: array[2] of JsonObject; L: array[2] of JsonObject;
    begin
        CopyArray(L, G, 1); L[1].ReadFrom('{"a":1}');
        exit(Format(G[1]) + Format(L[1]));
    end;
    procedure ReadIntoAnUnusedElementPassedByValue(): Text
    var G: array[2] of JsonObject;
    begin
        exit(ReadInCallee(G) + Format(G[1]));
    end;
    local procedure ReadInCallee(A: array[2] of JsonObject): Text
    begin
        A[1].ReadFrom('{"a":1}');
        exit(Format(A[1]));
    end;
    procedure ReadIntoAnUnusedVariable(): Text
    var G: array[2] of JsonObject; O: JsonObject;
    begin
        O.ReadFrom('{"a":1}'); G[1].ReadFrom('{"a":2}');
        exit(Format(O) + Format(G[1]));
    end;
    procedure EvaluateIntoAContainedArray(): Text
    var A: JsonArray; R: JsonObject;
    begin
        R.Add('a', A); Evaluate(A, '[1]');
        exit(Format(A) + Format(R));
    end;
    procedure EvaluateIntoAContainedArrayWithTwoNames(): Text
    var A: JsonArray; Same: JsonArray; R: JsonObject;
    begin
        R.Add('a', A); Same := A; Evaluate(A, '[1]');
        exit(Format(A) + Format(Same) + Format(R));
    end;
    procedure EvaluateIntoAContainedGlobal(): Text
    var R: JsonObject;
    begin
        R.Add('g', GlobalArray); Evaluate(GlobalArray, '[1]');
        exit(Format(GlobalArray));
    end;
    var GlobalArray: JsonArray;
    procedure EvaluateIntoAContainedElement(): Text
    var A: array[1] of JsonArray; R: JsonObject;
    begin
        R.Add('e', A[1]); Evaluate(A[1], '[2]');
        exit(Format(A[1]));
    end;
    procedure WriteWithATokenNobodyReads(): Text
    var V: JsonValue; T: JsonToken;
    begin
        V.SetValue('b'); T := V.AsToken(); V.SetValue('m');
        exit(Format(V));
    end;
    procedure WriteThroughTheLoopVariable(): Text
    var A: JsonArray; T: JsonToken;
    begin
        A.ReadFrom('[{"n":1},{"n":2}]');
        foreach T in A do
            T.ReadFrom('"x"');
        exit(Format(A));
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

/// A call on a return value holds no place, so the one other name of the object is counted.
#[test]
fn a_write_through_a_return_value_to_a_shared_member_is_flagged() {
    assert_eq!(run("WriteThroughAReturnedGlobal"), (r#""m"{"g":"b"}"#.into(), true));
    assert_eq!(run("WriteThroughAListElement"), (r#""m"{"g":"b"}"#.into(), true));
}

#[test]
fn the_path_of_an_added_value_is_flagged() {
    assert_eq!(run("PathOfAdded"), ("g".into(), true));
}

/// The copy and the source are two objects on a node without content, so the one that is not read into keeps it.
#[test]
fn a_read_into_one_of_two_objects_on_an_unused_node_is_flagged() {
    let flagged = |out: &str| (out.to_string(), true);
    assert_eq!(run("ReadIntoACopyOfAnUnusedElement"), flagged(r#"{}{"a":1}"#));
    assert_eq!(run("ReadIntoAnUnusedElementPassedByValue"), flagged(r#"{"a":1}{}"#));
}

#[test]
fn a_read_into_a_variable_alone_on_its_node_stays_clean() {
    assert_eq!(run("ReadIntoAnUnusedVariable"), (r#"{"a":1}{"a":2}"#.into(), false));
}

/// `Evaluate` has no receiver: its `var` argument is the variable and the operand copy, so one name is no second name.
#[test]
fn evaluate_into_a_contained_array_with_one_name_stays_clean() {
    let clean = |out: &str| (out.to_string(), false);
    assert_eq!(run("EvaluateIntoAContainedArray"), clean(r#"[1]{"a":[]}"#));
    assert_eq!(run("EvaluateIntoAContainedGlobal"), clean("[1]"));
    assert_eq!(run("EvaluateIntoAContainedElement"), clean("[2]"));
}

#[test]
fn evaluate_into_a_contained_array_with_two_names_is_flagged() {
    assert_eq!(
        run("EvaluateIntoAContainedArrayWithTwoNames"),
        (r#"[1][1]{"a":[]}"#.into(), true)
    );
}

/// corpus:"PA Json Contracts"/ValueTypes_DurationTimeDateTime; corpus:"LT JsT WriteTo Streams"/ModifyNestedThroughToken.
#[test]
fn the_pinned_writes_stay_clean() {
    let clean = |out: &str| (out.to_string(), false);
    assert_eq!(run("AddTwiceWithASet"), clean(r#""m"{"g":"b","h":"m"}"#));
    assert_eq!(run("WriteThroughAMemberToken"), clean(r#""m"g{"g":"b"}"#));
}

/// The result only the model measures is what the token left behind reads (corpus:"LT JsT Value Setters"/ValueAsToken writes
/// with such a token, corpus:"W4 Json Foreach Tests"/ForeachJsonArray_ReassignTheLoopVariable through a `foreach`).
#[test]
fn a_write_whose_result_nothing_left_behind_reads_stays_clean() {
    let clean = |out: &str| (out.to_string(), false);
    assert_eq!(run("WriteWithATokenNobodyReads"), clean(r#""m""#));
    assert_eq!(run("WriteThroughTheLoopVariable"), clean(r#"[{"n":1},{"n":2}]"#));
}

/// Every procedure writes an object whose node is in the container `R`. A `One...` procedure has one name for the object,
/// however many handles the calls hold; a `Two...` procedure has a second name.
const NAMES: &str = r#"
codeunit 50101 Names {
    var
        R: JsonObject; GlobalArray: JsonArray; Same: JsonArray;
        Pub: Codeunit Pub; Other: Codeunit Other;

    procedure OneReadFrom(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Fill(A);
        exit(Format(A) + Format(R));
    end;
    procedure OneEvaluate(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); FillEvaluate(A);
        exit(Format(A) + Format(R));
    end;
    procedure OneSetValue(): Text
    var V: JsonValue;
    begin
        V.SetValue('b'); R.Add('a', V); SetTo(V);
        exit(Format(V) + Format(R));
    end;
    procedure OneTwoLevels(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); FillThrough(A);
        exit(Format(A) + Format(R));
    end;
    procedure OneWriteAfterTheCall(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Touch(A); A.ReadFrom('[1]');
        exit(Format(A) + Format(R));
    end;
    procedure OneAsBothParameters(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); FillFirst(A, A);
        exit(Format(A) + Format(R));
    end;
    procedure OneGlobal(): Text
    begin
        R.Add('a', GlobalArray); Fill(GlobalArray);
        exit(Format(GlobalArray) + Format(R));
    end;
    procedure OneElement(): Text
    var A: array[2] of JsonArray;
    begin
        R.Add('a', A[2]); Fill(A[2]);
        exit(Format(A[2]) + Format(R));
    end;
    procedure OneElementOfAnArrayParameter(): Text
    var A: array[2] of JsonArray;
    begin
        R.Add('a', A[2]); FillSecond(A);
        exit(Format(A[2]) + Format(R));
    end;
    procedure OneInAnotherCodeunit(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Other.Fill(A);
        exit(Format(A) + Format(R));
    end;
    procedure OneThroughAnInterface(): Text
    var A: JsonArray; I: Interface IFill;
    begin
        I := Other; R.Add('a', A); I.Fill(A);
        exit(Format(A) + Format(R));
    end;
    procedure OneAfterAFailedTry(): Text
    var A: JsonArray;
    begin
        R.Add('a', A);
        if TryTouch(A) then;
        A.ReadFrom('[1]');
        exit(Format(A) + Format(R));
    end;
    procedure OneThroughASubscriber(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Pub.OnFill(A);
        exit(Format(A) + Format(R));
    end;
    procedure OneGlobalThroughASubscriber(): Text
    begin
        R.Add('a', GlobalArray); Pub.RaiseWithGlobal(R);
        exit(Format(R));
    end;
    procedure OneNewInASubscriber(): Text
    begin
        exit(Pub.RaiseReplace());
    end;
    procedure OneLoopVariable(): Text
    var A: JsonArray; T: JsonToken;
    begin
        A.ReadFrom('[{"n":1},{"n":2}]');
        foreach T in A do
            ReadToken(T);
        exit(Format(A));
    end;
    procedure OneAfterExpressions(): Text
    var A: JsonArray; N: Integer;
    begin
        R.Add('a', A);
        N := A.Count() + CountOf(A); N += CountOf(Returned(A));
        if Format(A) + Format(Returned(A)) <> '[][]' then exit('changed');
        A.ReadFrom('[1]');
        exit(Format(A) + Format(R));
    end;

    procedure TwoReadFrom(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; Fill(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    procedure TwoTwoLevels(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; FillThrough(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    procedure TwoByValue(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); FillByValue(A);
        exit(Format(A) + Format(R));
    end;
    procedure TwoWriteThroughTheOther(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; FillSame(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    procedure TwoAssignedInTheCall(): Text
    var A: JsonArray;
    begin
        R.Add('a', GlobalArray); AssignAndFill(A);
        exit(Format(A) + Format(GlobalArray) + Format(R));
    end;
    procedure TwoThroughASubscriber(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; Pub.OnFill(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    procedure TwoLeftByTheParameter(): Text
    var A: JsonArray; Third: JsonArray;
    begin
        R.Add('a', A); Same := A; Third := A; LeaveAndFillSame(A);
        exit(Format(A) + Format(Same) + Format(Third) + Format(R));
    end;
    procedure OneLeftByTheParameter(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; LeaveAndFillSame(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    procedure TwoInAStatementBeingRun(): Text
    var A: JsonArray;
    begin
        R.Add('a', A);
        exit(Shown(A, Filled(A)) + Format(R));
    end;

    local procedure Fill(var P: JsonArray) begin P.ReadFrom('[1]'); end;
    local procedure FillEvaluate(var P: JsonArray) begin Evaluate(P, '[1]'); end;
    local procedure SetTo(var P: JsonValue) begin P.SetValue('m'); end;
    local procedure FillThrough(var P: JsonArray) begin Fill(P); end;
    local procedure FillFirst(var P: JsonArray; var Q: JsonArray) begin P.ReadFrom('[1]'); end;
    local procedure FillSecond(var P: array[2] of JsonArray) begin P[2].ReadFrom('[1]'); end;
    local procedure Touch(var P: JsonArray) begin if P.Count() = 0 then; end;
    [TryFunction] local procedure TryTouch(var P: JsonArray) begin if P.Count() = 0 then Error('no'); end;
    local procedure ReadToken(var P: JsonToken) begin P.ReadFrom('"x"'); end;
    local procedure FillByValue(P: JsonArray) begin P.ReadFrom('[1]'); end;
    local procedure FillSame(var P: JsonArray) begin Same.ReadFrom('[1]'); end;
    local procedure AssignAndFill(var P: JsonArray) begin P := GlobalArray; P.ReadFrom('[1]'); end;
    local procedure LeaveAndFillSame(var P: JsonArray) var New: JsonArray; begin P := New; Same.ReadFrom('[1]'); end;
    local procedure CountOf(P: JsonArray): Integer begin exit(P.Count()); end;
    local procedure Returned(P: JsonArray): JsonArray begin exit(P); end;
    local procedure Filled(var P: JsonArray): Text begin P.ReadFrom('[1]'); exit('f'); end;
    local procedure Shown(P: JsonArray; T: Text): Text begin exit(Format(P) + T); end;
}
interface IFill { procedure Fill(var P: JsonArray); }
codeunit 50102 Other implements IFill {
    procedure Fill(var P: JsonArray) begin P.ReadFrom('[1]'); end;
}
codeunit 50103 Pub {
    var GlobalArray: JsonArray; Holder: JsonObject;
    [IntegrationEvent(false, false)] procedure OnFill(var P: JsonArray) begin end;
    [IntegrationEvent(true, false)] procedure OnReplace(var P: JsonArray) begin end;
    procedure RaiseWithGlobal(var R: JsonObject)
    begin
        R.Add('g', GlobalArray); OnFill(GlobalArray);
        if Format(GlobalArray) <> '[1]' then Error('not filled');
    end;
    procedure RaiseReplace(): Text
    begin
        OnReplace(GlobalArray);
        exit(Format(GlobalArray) + Format(Holder));
    end;
    procedure NewContained(Name: Text) A: JsonArray
    begin
        Holder.Add(Name, A);
    end;
    procedure Touch() begin end;
}
codeunit 50104 Sub {
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, OnFill, '', false, false)]
    local procedure FillIt(var P: JsonArray) begin P.ReadFrom('[1]'); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, OnReplace, '', false, false)]
    local procedure ReplaceIt(var P: JsonArray; sender: Codeunit Pub)
    begin
        P := sender.NewContained('n'); sender.Touch(); P.ReadFrom('[1]');
    end;
}
"#;

fn run_names(procedure: &str) -> (String, bool) {
    clear_hits();
    let out = text(run_in(NAMES, "Names", procedure));
    (out, take_hits().contains(&Assumption::JsonVariableObjectAndNode))
}

/// A `var` parameter is the caller's variable: the handles the calls hold are no second name.
#[test]
fn a_write_through_var_parameters_with_one_name_stays_clean() {
    let one = [
        ("OneReadFrom", r#"[1]{"a":[]}"#),
        ("OneEvaluate", r#"[1]{"a":[]}"#),
        ("OneSetValue", r#""m"{"a":"b"}"#),
        ("OneTwoLevels", r#"[1]{"a":[]}"#),
        ("OneWriteAfterTheCall", r#"[1]{"a":[]}"#),
        ("OneGlobal", r#"[1]{"a":[]}"#),
        ("OneElement", r#"[1]{"a":[]}"#),
        ("OneElementOfAnArrayParameter", r#"[1]{"a":[]}"#),
        ("OneInAnotherCodeunit", r#"[1]{"a":[]}"#),
        ("OneThroughAnInterface", r#"[1]{"a":[]}"#),
        ("OneAfterAFailedTry", r#"[1]{"a":[]}"#),
        ("OneThroughASubscriber", r#"[1]{"a":[]}"#),
        ("OneGlobalThroughASubscriber", r#"{"a":[],"g":[]}"#),
        ("OneNewInASubscriber", r#"[1]{"n":[]}"#),
        ("OneLoopVariable", r#"[{"n":1},{"n":2}]"#),
        ("OneAfterExpressions", r#"[1]{"a":[]}"#),
        ("OneLeftByTheParameter", r#"[][1]{"a":[]}"#),
    ];
    let expected: Vec<_> = one.iter().map(|(p, out)| (*p, out.to_string(), false)).collect();
    let got: Vec<_> = one
        .iter()
        .map(|(p, _)| (*p, run_names(p)))
        .map(|(p, (out, hit))| (p, out, hit))
        .collect();
    assert_eq!(got, expected);
}

/// The second name may be written itself, may be the one the parameter was assigned from, or may be the value a running
/// statement took before the write. One variable passed to two `var` parameters of one call counts as two names.
#[test]
fn a_write_through_var_parameters_with_two_names_is_flagged() {
    let two = [
        ("TwoReadFrom", r#"[1][1]{"a":[]}"#),
        ("TwoTwoLevels", r#"[1][1]{"a":[]}"#),
        ("TwoByValue", r#"[1]{"a":[]}"#),
        ("OneAsBothParameters", r#"[1]{"a":[]}"#),
        ("TwoWriteThroughTheOther", r#"[1][1]{"a":[]}"#),
        ("TwoAssignedInTheCall", r#"[1][1]{"a":[]}"#),
        ("TwoThroughASubscriber", r#"[1][1]{"a":[]}"#),
        ("TwoLeftByTheParameter", r#"[][1][1]{"a":[]}"#),
        ("TwoInAStatementBeingRun", r#"[1]f{"a":[]}"#),
    ];
    let expected: Vec<_> = two.iter().map(|(p, out)| (*p, out.to_string(), true)).collect();
    let got: Vec<_> = two
        .iter()
        .map(|(p, _)| (*p, run_names(p)))
        .map(|(p, (out, hit))| (p, out, hit))
        .collect();
    assert_eq!(got, expected);
}
