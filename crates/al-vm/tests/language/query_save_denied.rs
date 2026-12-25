//! A save of a query the permission set may not execute writes the file (standalone probe on
//! a local BC 28.5 under an exact set; corpus pull request 2777, codeunit "Query Save Permissions").
//!
//! A save of a query the permission set may not read: OnBeforeOpen runs before the Read check, and a denied SaveAsCsv
//! writes the header line, then raises the denial or answers No (standalone probe on a local BC 28.5, set without Read on
//! the table; corpus pull request 2777, codeunit "Query Save Permissions"; assumption `query-save-runs-before-open`).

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

query 50101 "QD Plain"
{
    elements { dataitem(D; "QD Own") { column(Id; Id) { } } }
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
        P: Query "QD Plain";
        Counter: Codeunit "QD Count";
        R: Text;
    begin
        DenyExecute();
        R := Format(Q.SaveAsCsv(Fresh())) + ' ' + Format(Q.SaveAsXml(Fresh())) + ' ' + Format(Q.SaveAsJson(Fresh()));
        R += ' ' + Format(P.SaveAsCsv(Fresh())) + ' ' + Format(P.SaveAsXml(Fresh())) + ' ' + Format(P.SaveAsJson(Fresh()));
        R += ' ' + Format(Query.SaveAsCsv(Query::"QD Query", Fresh())) + ' ' + Format(Query.SaveAsXml(Query::"QD Query", Fresh()));
        R += ' ' + Format(Query.SaveAsCsv(Query::"QD Plain", Fresh())) + ' ' + Format(Query.SaveAsXml(Query::"QD Plain", Fresh()));
        Q.SaveAsCsv(Fresh());
        P.SaveAsXml(Fresh());
        Query.SaveAsCsv(Query::"QD Query", Fresh());
        exit(StrSubstNo('%1 %2', R, Counter.Get()));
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
fn a_save_does_not_check_execute_on_the_query() {
    let run = |routine: &str| Built::from_source(SRC).run_in("QD Probe", routine);
    assert_eq!(
        text(run("NoExecute")),
        "Yes Yes Yes Yes Yes Yes Yes Yes Yes Yes 7"
    );
}
