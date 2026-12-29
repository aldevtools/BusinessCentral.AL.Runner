//! `BindSubscription` / `UnbindSubscription` failures and the last error (al-runner issue 12494): a failure with the result
//! used answers false and leaves the statement form's error, the statement-form unbind of a non-manual codeunit raises, and a
//! success leaves the last error alone (corpus PR 3061 "Test Event Manual Binding", corpus PR 3062 "BLE Last Error Tests").

use al_builtins::assumptions::Assumption;

const SRC: &str = r#"
dotnet { assembly("mscorlib") {
    type("System.Exception"; BindExc) { }
    type("System.Type"; BindType) { }
} }
codeunit 50700 Static { }
codeunit 50701 Manual { EventSubscriberInstance = Manual; }

codeunit 50702 C
{
    local procedure Seen(): Text
    var
        R: Text;
    begin
        R := GetLastErrorCode() + '|' + GetLastErrorText();
        if GetLastErrorCallStack() <> '' then
            R += '|stack';
        exit(R);
    end;

    procedure BindStaticUsed(): Text
    var
        S: Codeunit Static;
    begin
        if BindSubscription(S) then
            exit('true');
        exit(Seen());
    end;

    procedure UnbindStaticUsed(): Text
    var
        S: Codeunit Static;
        Ok: Boolean;
    begin
        Ok := UnbindSubscription(S);
        exit(Format(Ok) + ';' + Seen());
    end;

    procedure UnbindStaticStatement(): Text
    var
        S: Codeunit Static;
    begin
        asserterror UnbindSubscription(S);
        exit(Seen());
    end;

    procedure BindTwiceReplaces(): Text
    var
        M: Codeunit Manual;
    begin
        asserterror Error('earlier');
        if not BindSubscription(M) then
            exit('first false');
        if BindSubscription(M) then
            exit('second true');
        exit(Seen());
    end;

    procedure SuccessKeeps(): Text
    var
        M: Codeunit Manual;
        R: Text;
    begin
        UnbindSubscription(M);
        R := Seen();
        asserterror Error('earlier');
        BindSubscription(M);
        UnbindSubscription(M);
        if not UnbindSubscription(M) then
            exit('unbind false');
        exit(R + ';' + GetLastErrorText());
    end;

    local procedure Object(): Text
    var
        Exc: DotNet BindExc;
        T: DotNet BindType;
    begin
        Exc := GetLastErrorObject();
        T := Exc.GetType();
        exit(T.FullName + '|' + Format(Exc.Message = GetLastErrorText()) + '|' + Format(IsNull(Exc.InnerException)) + '|' +
            Format(Format(Exc) = Exc.ToString()) + '|' + Format(StrPos(Exc.ToString(), '   at ') > 0) + '|' +
            Format(Exc.GetBaseException().Message = Exc.Message) + '|' + Format(Exc.Equals(Exc)));
    end;

    procedure ObjectAfterUsedBind(): Text
    var
        S: Codeunit Static;
    begin
        ClearLastError();
        if BindSubscription(S) then
            exit('true');
        exit(Object());
    end;

    procedure ObjectAfterStatementUnbind(): Text
    var
        S: Codeunit Static;
    begin
        asserterror Error('x');
        asserterror UnbindSubscription(S);
        exit(Object());
    end;

    procedure FlagTextAfterSecondBind(): Text
    var
        M: Codeunit Manual;
    begin
        asserterror Error('x');
        BindSubscription(M);
        if BindSubscription(M) then
            exit('true');
        exit(GetLastErrorText(true));
    end;

    procedure CodeAfterStatementBind(): Text
    var
        S: Codeunit Static;
    begin
        asserterror BindSubscription(S);
        exit(Seen());
    end;

    procedure FlagTextAfterStatementBind(): Text
    var
        S: Codeunit Static;
    begin
        asserterror BindSubscription(S);
        exit(GetLastErrorText(true));
    end;

    procedure ObjectAfterStatementBind(): Text
    var
        S: Codeunit Static;
    begin
        asserterror BindSubscription(S);
        exit(Object());
    end;

    local procedure Trace(): Text
    var
        Exc: DotNet BindExc;
    begin
        Exc := GetLastErrorObject();
        if Format(Exc) <> Exc.ToString() then
            exit('Format differs');
        exit(Exc.ToString());
    end;

    procedure TraceAfterUsedBind(): Text
    var
        S: Codeunit Static;
    begin
        ClearLastError();
        if BindSubscription(S) then
            exit('true');
        exit(Trace());
    end;

    procedure TraceAfterStatementUnbind(): Text
    var
        S: Codeunit Static;
    begin
        asserterror UnbindSubscription(S);
        exit(Trace());
    end;

    [TryFunction]
    local procedure TryBind()
    var
        S: Codeunit Static;
    begin
        if BindSubscription(S) then
            Error('true');
    end;

    procedure InTry(): Text
    begin
        if not TryBind() then
            exit('try false');
        exit(Seen());
    end;
}
"#;

const STATIC: &str =
    "EventBinding|The binding of codeunit 50700 was unsuccessful. The codeunit does not use manual binding|stack";

fn run(procedure: &str) -> String {
    al_testkit::text(al_testkit::run_in(SRC, "C", procedure))
}

#[test]
fn a_used_false_result_sets_the_statement_forms_error() {
    assert_eq!(run("BindStaticUsed"), STATIC);
    assert_eq!(run("UnbindStaticUsed"), format!("No;{STATIC}"));
    assert_eq!(run("InTry"), STATIC);
}

#[test]
fn the_statement_unbind_of_a_non_manual_codeunit_raises() {
    assert_eq!(run("UnbindStaticStatement"), STATIC);
}

#[test]
fn a_failed_second_bind_replaces_the_earlier_error() {
    assert_eq!(
        run("BindTwiceReplaces"),
        "EventBinding|The binding of codeunit 50701 was unsuccessful. The codeunit has already been bound.|stack"
    );
}

/// `GetLastErrorObject` and `GetLastErrorText(true)` after the failure (BC measured a `NavNCLEventBindingException` with no
/// inner exception and the unredacted text, corpus PR 3062 "BLE Last Error Tests").
#[test]
fn the_exception_object_and_the_flagged_text_of_a_failure() {
    let object = "Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLEventBindingException|Yes|Yes|Yes|Yes|Yes|Yes";
    assert_eq!(run("ObjectAfterUsedBind"), object);
    assert_eq!(run("ObjectAfterStatementUnbind"), object);
    assert_eq!(
        run("FlagTextAfterSecondBind"),
        "The binding of codeunit 50701 was unsuccessful. The codeunit has already been bound."
    );
}

/// `ToString` and `Format`: the first line and the `   at ` marker are what corpus PR 3062 "LT Bind Error Object Tests"
/// reads. No cell reads a frame, so none is written (not the asserterror frame of another exception either).
#[test]
fn the_exception_text_names_no_frame() {
    let text = "Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLEventBindingException: \
        The binding of codeunit 50700 was unsuccessful. The codeunit does not use manual binding\n   at \u{FDD0}";
    for procedure in ["TraceAfterUsedBind", "TraceAfterStatementUnbind"] {
        al_builtins::assumptions::clear_hits();
        assert_eq!(run(procedure), text, "{procedure}");
        let hits = al_builtins::assumptions::hit_bits();
        assert!(hits.has(Assumption::SubscriptionFailureLastError));
        assert!(!hits.has(Assumption::ExceptionToStringStackFrames));
    }
}

#[test]
fn a_success_leaves_the_last_error() {
    assert_eq!(run("SuccessKeeps"), "|;earlier");
}

#[test]
fn a_failure_is_assumed_only_where_it_is_read() {
    let hit = |procedure: &str| {
        al_builtins::assumptions::clear_hits();
        run(procedure);
        al_builtins::assumptions::hit_bits().has(Assumption::SubscriptionFailureLastError)
    };
    assert!(hit("BindStaticUsed"));
    assert!(hit("UnbindStaticStatement"));
    assert!(!hit("SuccessKeeps"));
    // The statement-form bind is pinned for its text and code; its flagged text and object are not.
    assert!(!hit("CodeAfterStatementBind"));
    assert!(hit("FlagTextAfterStatementBind"));
    assert!(hit("ObjectAfterStatementBind"));
}
