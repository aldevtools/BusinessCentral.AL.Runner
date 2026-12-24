//! A write that the permissions deny on a table whose `GetGlobalTableTriggerMask` answered 4 (Delete alone). Where the
//! denial depends on the table's database events (a write that touches no row, an Insert of an existing key), it is
//! refused: no corpus test denies a write under that mask. A write that touches a row raises the denial without asking.

use super::permission_writes::run_main;
use al_testrun::Outcome;
use al_testrun::runtime::RunOptions;

const MAIN: &str = r#"
table 50990 "DP Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 50990 "DP R"
{
    Assignable = true;
    Permissions = tabledata "DP Row" = R;
}

codeunit 50991 "DP Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure Mask(TableId: Integer; var TableTriggerMask: Integer)
    begin
        if TableId = Database::"DP Row" then
            TableTriggerMask := 4;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnDatabaseDelete := TableId = Database::"DP Row";
    end;
}

codeunit 50990 "DP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    // The row comes from the one write shape of an Insert that the corpus makes under the mask 4: RecordRef.Insert(false).
    local procedure Lower()
    var
        Row: Record "DP Row";
        RR: RecordRef;
    begin
        Row.Id := 1;
        RR.GetTable(Row);
        RR.Insert(false);
        Mock.Start();
        Mock.Set('DP R');
    end;

    [Test]
    procedure DeleteAllOfAnEmptyTable()
    var
        Row: Record "DP Row";
    begin
        Mock.Start();
        Mock.Set('DP R');
        Row.DeleteAll();
        Mock.Stop();
    end;

    [Test]
    procedure InsertOfAnExistingKey()
    var
        Row: Record "DP Row";
    begin
        Lower();
        Row.Id := 1;
        asserterror Row.Insert();
        Mock.Stop();
    end;

    [Test]
    procedure DeleteOfAMissingRow()
    var
        Row: Record "DP Row";
    begin
        Lower();
        Row.Id := 9;
        asserterror Row.Delete();
        Mock.Stop();
    end;

    [Test]
    procedure DeleteAllOverNoMatchingRow()
    var
        Row: Record "DP Row";
    begin
        Lower();
        Row.SetRange(Id, 9);
        Row.DeleteAll();
        Mock.Stop();
    end;

    [Test]
    procedure DeleteOfARow()
    var
        Row: Record "DP Row";
    begin
        Lower();
        Row.Id := 1;
        asserterror Row.Delete();
        Mock.Stop();
    end;

    [Test]
    procedure DeleteAllOfARow()
    var
        Row: Record "DP Row";
    begin
        Lower();
        asserterror Row.DeleteAll();
        Mock.Stop();
    end;

    [Test]
    procedure InsertOfANewKey()
    var
        Row: Record "DP Row";
    begin
        Lower();
        Row.Id := 2;
        asserterror Row.Insert();
        Mock.Stop();
    end;
}
"#;

#[test]
fn a_denial_that_depends_on_the_database_events_is_refused_under_the_delete_mask() {
    let run = run_main(MAIN, &RunOptions::default());
    let mut denied = Vec::new();
    let mut refused = Vec::new();
    for r in run.results() {
        match &r.outcome {
            Outcome::Pass => denied.push(r.test.as_str()),
            Outcome::NotRun(why) if why.contains("table trigger mask 4 for DP Row") => refused.push(r.test.as_str()),
            other => panic!("{}: {other:?}", r.test),
        }
    }
    let on_no_row = [
        "DeleteAllOfAnEmptyTable",
        "InsertOfAnExistingKey",
        "DeleteOfAMissingRow",
        "DeleteAllOverNoMatchingRow",
    ];
    assert_eq!(refused, on_no_row);
    assert_eq!(denied, ["DeleteOfARow", "DeleteAllOfARow", "InsertOfANewKey"]);
}
