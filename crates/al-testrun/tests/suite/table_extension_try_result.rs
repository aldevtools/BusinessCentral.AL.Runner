//! The result of a TryFunction that a table extension declares, assigned to a Boolean (al-runner issue 11244, assumption
//! `table-extension-try-result-assigned`). `main` did not compile this app: AL0122 from None.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const APP: &str = r#"table 50100 "TFE Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { } }
}

tableextension 50101 "TFE Row Ext" extends "TFE Row"
{
    fields
    {
        field(50101; Ok; Boolean) { }
        field(50102; Value; Integer) { trigger OnValidate() begin Ok := TryLocal(Value); end; }
        field(50103; Write; Boolean) { trigger OnValidate() begin Ok := TryModify(xRec); end; }
    }

    trigger OnBeforeInsert() begin Ok := TryLocal(K); end;

    procedure ViaLocal(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryLocal(V);
        exit(Result);
    end;

    procedure ViaOverload(V: Text): Boolean
    var
        Result: Boolean;
    begin
        Result := TryOverload(V);
        exit(Result);
    end;

    procedure ViaArrayElement(V: Integer): Boolean
    var
        Result: array[2] of Boolean;
    begin
        Result[2] := TryLocal(V);
        exit(Result[2]);
    end;

    procedure AsStatement(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryLocal(1);
        TryLocal(V);
        exit(Result);
    end;

    procedure ViaWith(var Other: Record "TFE Row"): Boolean
    var
        Result: Boolean;
    begin
        with Other do
            Result := TryPositive();
        exit(Result);
    end;

    procedure ViaProtected(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryProtected(V);
        exit(Result);
    end;

    procedure ViaProtectedWith(var Other: Record "TFE Row"): Boolean
    var
        Result: Boolean;
    begin
        with Other do
            Result := TryProtectedPositive();
        exit(Result);
    end;

    [TryFunction]
    protected procedure TryProtected(V: Integer) begin if V < 0 then Error('protected %1', V); end;

    [TryFunction]
    protected procedure TryProtectedPositive() begin if K < 0 then Error('protected %1', K); end;

    [TryFunction]
    internal procedure TryInternal(V: Integer) begin if V < 0 then Error('internal %1', V); end;

    [TryFunction]
    internal procedure TryInternalPositive() begin if K < 0 then Error('internal %1', K); end;

    [TryFunction]
    procedure TryPositive() begin if K < 0 then Error('negative %1', K); end;

    [TryFunction]
    local procedure TryLocal(V: Integer) begin if V < 0 then Error('local %1', V); end;

    [TryFunction]
    procedure TryPublic(V: Integer) begin if V < 0 then Error('public %1', V); end;

    [TryFunction]
    local procedure TryOverload(V: Integer) begin Error('integer'); end;

    [TryFunction]
    local procedure TryOverload(V: Text) begin if V = 'bad' then Error('text'); end;

    [TryFunction]
    local procedure TryModify(var R: Record "TFE Row") begin R.Modify(false); end;
}

tableextension 50102 "TFE Row Second" extends "TFE Row"
{
    procedure ViaOtherExtension(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryPublic(V);
        exit(Result);
    end;

    procedure ViaSiblingProtected(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryProtected(V);
        exit(Result);
    end;

    procedure ViaSiblingInternal(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryInternal(V);
        exit(Result);
    end;

    procedure ViaSiblingProtectedWith(var Other: Record "TFE Row"): Boolean
    var
        Result: Boolean;
    begin
        with Other do
            Result := TryProtectedPositive();
        exit(Result);
    end;

    procedure ViaSiblingInternalWith(var Other: Record "TFE Row"): Boolean
    var
        Result: Boolean;
    begin
        with Other do
            Result := TryInternalPositive();
        exit(Result);
    end;
}

codeunit 50103 "TFE Tests"
{
    Subtype = Test;

    var
        Row: Record "TFE Row";

    local procedure Check(Good: Boolean; Bad: Boolean; Expected: Text)
    begin
        if not Good or Bad or (GetLastErrorText() <> Expected) then
            Error('%1 %2 %3', Good, Bad, GetLastErrorText());
    end;

    [Test] procedure LocalVariable() begin Check(Row.ViaLocal(1), Row.ViaLocal(-1), 'local -1'); end;
    [Test] procedure Overload() begin Check(Row.ViaOverload('good'), Row.ViaOverload('bad'), 'text'); end;
    [Test] procedure ArrayElement() begin Check(Row.ViaArrayElement(1), Row.ViaArrayElement(-1), 'local -1'); end;
    [Test] procedure OtherExtension() begin Check(Row.ViaOtherExtension(1), Row.ViaOtherExtension(-1), 'public -1'); end;

    [Test] procedure OwnProtected() begin Check(Row.ViaProtected(1), Row.ViaProtected(-1), 'protected -1'); end;
    [Test] procedure SiblingProtected() begin Check(Row.ViaSiblingProtected(1), Row.ViaSiblingProtected(-1), 'protected -1'); end;
    [Test] procedure SiblingInternal() begin Check(Row.ViaSiblingInternal(1), Row.ViaSiblingInternal(-1), 'internal -1'); end;

    [Test]
    procedure RestrictedInAWithStatement()
    var
        Good: Record "TFE Row";
        Bad: Record "TFE Row";
    begin
        Good.K := 1;
        Bad.K := -1;
        Check(Bad.ViaProtectedWith(Good), Good.ViaProtectedWith(Bad), 'protected -1');
        Check(Bad.ViaSiblingProtectedWith(Good), Good.ViaSiblingProtectedWith(Bad), 'protected -1');
        Check(Bad.ViaSiblingInternalWith(Good), Good.ViaSiblingInternalWith(Bad), 'internal -1');
    end;

    [Test]
    procedure RecordOfAWithStatement()
    var
        Good: Record "TFE Row";
        Bad: Record "TFE Row";
    begin
        Good.K := 1;
        Bad.K := -1;
        Check(Bad.ViaWith(Good), Good.ViaWith(Bad), 'negative -1');
    end;

    [Test]
    procedure FieldTrigger()
    var
        Good: Boolean;
    begin
        Row.Validate(Value, 1);
        Good := Row.Ok;
        Row.Validate(Value, -1);
        Check(Good, Row.Ok, 'local -1');
    end;

    [Test]
    procedure InsertTrigger()
    begin
        Row.K := 1;
        Row.Insert(true);
        if not Row.Ok then
            Error('false');
    end;

    [Test]
    procedure WriteToXRec()
    begin
        Row.K := 2;
        Row.Insert(false);
        asserterror Row.Validate(Write, true);
        if GetLastErrorCode() <> 'TryFunctionWrite' then
            Error('%1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure StatementStillThrows()
    begin
        asserterror Row.AsStatement(-1);
        if GetLastErrorText() <> 'local -1' then
            Error(GetLastErrorText());
    end;
}
"#;

/// corpus-pr2910:"ERR TryExt Tests" measures the callers and the write; the array element and the call as a statement
/// beside an assigned one are shapes of other pins (corpus:"LT ErT Try Basics"/TryReturnValues), and so is the record a
/// `with` statement supplies (corpus:"LT WithAmb"/P195_With_ProcedureSameNameAsTableProcedure). The `protected` and the
/// sibling's `internal` functions are measured too, and are not in the merged pull request yet.
#[test]
fn issue_11244_a_table_extension_assigns_the_result_of_its_try_function() {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), APP.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    );
    let results = rt.results();
    assert_eq!(results.len(), 13);
    for r in results.iter() {
        let marks: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        assert!(matches!(r.outcome, Outcome::Pass), "{}: {:?}", r.test, r.outcome);
        assert_eq!(marks, ["table-extension-try-result-assigned"], "{}", r.test);
    }
}
