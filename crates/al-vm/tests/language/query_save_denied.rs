//! A save of a query with OnBeforeOpen that the permission set may not execute keeps the runner's answer from before: no
//! trigger, the denial (a static save: refused). BC's answer there depends on earlier use of the query (issue #11841).
//!
//! A save of a query the permission set may not read: OnBeforeOpen runs before the Read check, and a denied SaveAsCsv
//! writes the header line, then raises the denial or answers No (standalone probe on a local BC 28.5, set without Read on
//! the table; corpus pull request 2777, codeunit "Query Save Permissions"; assumption `query-save-runs-before-open`).

use al_builtins::native::Signal;
use al_testkit::{Built, text};

const SRC: &str = r#"
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 50100 "QD Own"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "QD Blob"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } field(2; Content; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50101 "QD Count"
{
    SingleInstance = true;

    var
        Runs: Integer;

    procedure Count() begin Runs += 1; end;

    procedure Get(): Integer begin exit(Runs); end;
}

query 50100 "QD Query"
{
    elements { dataitem(D; "QD Own") { column(Id; Id) { } } }

    trigger OnBeforeOpen()
    var
        Counter: Codeunit "QD Count";
    begin
        Counter.Count();
    end;
}

permissionset 50100 "QD NOREAD"
{
    Assignable = true;
    Permissions = query "QD Query" = X, codeunit "QD Count" = X, codeunit "QD Probe" = X;
}

permissionset 50101 "QD NOEXEC"
{
    Assignable = true;
    Permissions = tabledata "QD Own" = RIMD, codeunit "QD Count" = X, codeunit "QD Probe" = X;
}

codeunit 50100 "QD Probe"
{
    var
        Blobs: Integer;

    local procedure DenyExecute()
    var
        H: DotNet PermissionTestHelper;
        Own: Record "QD Own";
    begin
        Own.Id := 1;
        Own.Insert();
        H := H.PermissionTestHelper();
        H.AddEffectivePermissionSet('QD NOEXEC');
    end;

    procedure NoExecute(): Text
    var
        Q: Query "QD Query";
        Counter: Codeunit "QD Count";
        R: Text;
    begin
        DenyExecute();
        asserterror Q.SaveAsCsv(Fresh());
        R := GetLastErrorCode();
        asserterror if Q.SaveAsCsv(Fresh()) then;
        R += ' ' + GetLastErrorCode();
        asserterror Q.SaveAsXml(Fresh());
        R += ' ' + GetLastErrorCode();
        asserterror if Q.SaveAsJson(Fresh()) then;
        R += ' ' + GetLastErrorCode();
        exit(StrSubstNo('%1 %2', R, Counter.Get()));
    end;

    procedure NoExecuteStatic()
    begin
        DenyExecute();
        if Query.SaveAsCsv(Query::"QD Query", Fresh()) then;
    end;

    local procedure Fresh() Out: OutStream
    var
        TempBlob: Record "QD Blob" temporary;
    begin
        Blobs += 1;
        TempBlob.Id := Blobs;
        TempBlob.Content.CreateOutStream(Out);
    end;

    local procedure Deny()
    var
        H: DotNet PermissionTestHelper;
        Own: Record "QD Own";
    begin
        // A denied read of a table without rows is not denied.
        Own.Id := 1;
        Own.Insert();
        H := H.PermissionTestHelper();
        H.AddEffectivePermissionSet('QD NOREAD');
    end;

    procedure Used(): Text
    var
        Q: Query "QD Query";
        TempBlob: Record "QD Blob" temporary;
        Counter: Codeunit "QD Count";
        Out: OutStream;
        Saved: Boolean;
    begin
        Deny();
        TempBlob.Content.CreateOutStream(Out);
        Saved := Q.SaveAsCsv(Out);
        exit(StrSubstNo('%1 %2 %3', Saved, TempBlob.Content.Length, Counter.Get()));
    end;

    procedure StaticUsed(): Text
    var
        TempBlob: Record "QD Blob" temporary;
        Out: OutStream;
        Saved: Boolean;
    begin
        Deny();
        TempBlob.Content.CreateOutStream(Out);
        Saved := Query.SaveAsCsv(Query::"QD Query", Out);
        exit(StrSubstNo('%1 %2', Saved, TempBlob.Content.Length));
    end;

    procedure Dropped()
    var
        Q: Query "QD Query";
        TempBlob: Record "QD Blob" temporary;
        Out: OutStream;
    begin
        Deny();
        TempBlob.Content.CreateOutStream(Out);
        Q.SaveAsCsv(Out);
    end;
}
"#;

#[test]
fn a_denied_save_as_csv_runs_the_trigger_writes_the_header_and_answers_no_or_raises() {
    let run = |routine: &str| Built::from_source(SRC).run_in("QD Probe", routine);
    assert_eq!(text(run("Used")), "No 4 1");
    assert_eq!(text(run("StaticUsed")), "No 4");
    let denied = format!("{:?}", run("Dropped"));
    assert!(denied.contains("DB:ClientReadDenied"), "{denied}");
}

#[test]
fn a_save_without_execute_runs_no_trigger_and_is_denied_as_before() {
    let run = |routine: &str| Built::from_source(SRC).run_in("QD Probe", routine);
    let denied = "DB:ExecuteObjDenied";
    assert_eq!(
        text(run("NoExecute")),
        format!("{denied} {denied} {denied} {denied} 0")
    );
    assert!(matches!(run("NoExecuteStatic"), Err(Signal::Unsupported(_))));
}
