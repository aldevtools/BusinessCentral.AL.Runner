//! The license as a ceiling of the permission check (ADR-062 amendment 1 point 5, ADR-060 decision 6), with a synthetic
//! license (made-up ranges, no signature; no real license file is ever a fixture).
//!
//! License facts measured on BC 28.5 with a customer license, 2026-11-06 (owner decision): with a table licensed Read Yes
//! and Insert, Modify, Delete Indirect, a SUPER user's Insert from code without a `Permissions` property fails with
//! `Sorry, the current permissions prevented the action. (TableData <id> <name> Insert: <app>)`, code
//! `DB:ClientInsertDenied`; from a codeunit whose `Permissions` names the table it works; a read works. Modify, Delete and
//! Read at Indirect reuse the denials the corpus pins for a user-level indirect grant (corpus:"LT CP Permission Leads"/Indirect_DirectInsert, corpus:"LT CP Permission Leads"/Indirect_DirectModify, corpus:"LT CP Permission Leads"/Indirect_DirectCount,
//! corpus:"LT Y19 Perm Writes"/Y19_P4_IndirectDeleteAndModify). A license level that is blank stays refused (ADR-060 decision 6).

use super::permission_writes::run_main;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions};
use std::sync::Arc;

const MAIN: &str = r#"
table 50100 "LC Ind"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "LC Full"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50102 "LC Read Ind"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50103 "LC Blank"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50104 "LC Head"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Total; Decimal) { FieldClass = FlowField; CalcFormula = sum("LC Read Ind".Amount); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50105 "LC Read Ind Before"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnBeforeModify()
    begin
    end;
}

table 50106 "LC Read Ind On"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify()
    begin
    end;
}

table 50107 "LC Read Ind Ext"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50107 "LC Read Ind Ext X" extends "LC Read Ind Ext"
{
    trigger OnBeforeModify()
    begin
    end;
}

permissionset 50100 "LC R"
{
    Assignable = true;
    Permissions = tabledata "LC Read Ind Before" = R, tabledata "LC Read Ind Ext" = R;
}

codeunit 50110 "LC Granted"
{
    Permissions = tabledata "LC Ind" = rimd, tabledata "LC Read Ind" = rimd, tabledata "LC Read Ind On" = rimd;

    procedure InsertInd(NewId: Integer)
    var
        R: Record "LC Ind";
    begin
        R.Id := NewId;
        R.Insert();
    end;

    procedure InsertReadInd(NewId: Integer)
    var
        R: Record "LC Read Ind";
    begin
        R.Id := NewId;
        R.Amount := 5;
        R.Insert();
    end;

    procedure InsertReadIndOn(NewId: Integer)
    var
        R: Record "LC Read Ind On";
    begin
        R.Id := NewId;
        R.Insert();
    end;

    procedure CountReadInd(): Integer
    var
        R: Record "LC Read Ind";
    begin
        exit(R.Count());
    end;

    procedure ModifyInd(Id: Integer)
    var
        R: Record "LC Ind";
    begin
        R.Get(Id);
        R.Amount := 7;
        R.Modify();
    end;
}

codeunit 50120 "LC Tests"
{
    Subtype = Test;

    var
        Mock: Codeunit "Permissions Mock";

    local procedure Expect(Txt: Text; Code: Text)
    begin
        if GetLastErrorText() <> Txt then
            Error('text: %1', GetLastErrorText());
        if GetLastErrorCode() <> Code then
            Error('code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure IndirectInsertDenied()
    var
        R: Record "LC Ind";
    begin
        R.Id := 1;
        asserterror R.Insert();
        Expect('Sorry, the current permissions prevented the action. (TableData 50100 LC Ind Insert: main)', 'DB:ClientInsertDenied');
    end;

    [Test]
    procedure IndirectRecordRefInsertDenied()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"LC Ind");
        RR.Field(1).Value := 2;
        asserterror RR.Insert();
        Expect('Sorry, the current permissions prevented the action. (TableData 50100 LC Ind Insert: main)', 'DB:ClientInsertDenied');
    end;

    [Test]
    procedure IndirectInsertThroughGrant()
    var
        G: Codeunit "LC Granted";
        R: Record "LC Ind";
    begin
        G.InsertInd(3);
        G.ModifyInd(3);
        if not R.FindFirst() then
            Error('no row');
    end;

    [Test]
    procedure IndirectModifyAndDeleteDenied()
    var
        G: Codeunit "LC Granted";
        R: Record "LC Ind";
    begin
        G.InsertInd(4);
        R.Get(4);
        R.Amount := 1;
        asserterror R.Modify();
        Expect('Sorry, the current permissions prevented the action. (TableData 50100 LC Ind Modify: main)', 'DB:ClientModifyDenied');
        // asserterror rolls the insert back.
        G.InsertInd(4);
        asserterror R.Delete();
        Expect('Sorry, the current permissions prevented the action. (TableData 50100 LC Ind Delete: main)', 'DB:ClientDeleteDenied');
    end;

    [Test]
    procedure TemporaryIsNotChecked()
    var
        R: Record "LC Ind" temporary;
    begin
        R.Id := 5;
        R.Insert();
    end;

    [Test]
    procedure FullLicenseInserts()
    var
        R: Record "LC Full";
    begin
        R.Id := 1;
        R.Insert();
    end;

    [Test]
    procedure IndirectReadDenied()
    var
        G: Codeunit "LC Granted";
        R: Record "LC Read Ind";
    begin
        G.InsertReadInd(1);
        asserterror R.FindFirst();
        Expect('Sorry, the current permissions prevented the action. (TableData 50102 LC Read Ind Read: main)', 'DB:ClientReadDenied');
        // asserterror rolls the insert back.
        G.InsertReadInd(1);
        asserterror R.Count();
        Expect('Sorry, the current permissions prevented the action. (TableData 50102 LC Read Ind Read: main)', 'DB:ClientReadDenied');
        G.InsertReadInd(1);
        asserterror R.IsEmpty();
        Expect('Sorry, the current permissions prevented the action. (TableData 50102 LC Read Ind Read: main)', 'DB:ClientReadDenied');
    end;

    [Test]
    procedure IndirectReadOfAnEmptyTable()
    var
        R: Record "LC Read Ind";
    begin
        if not R.IsEmpty() then
            Error('rows');
    end;

    [Test]
    procedure IndirectReadThroughGrant()
    var
        G: Codeunit "LC Granted";
    begin
        G.InsertReadInd(11);
        if G.CountReadInd() < 1 then
            Error('count');
    end;

    [Test]
    procedure IndirectReadByFlowField()
    var
        G: Codeunit "LC Granted";
        H: Record "LC Head";
    begin
        G.InsertReadInd(12);
        H.Id := 1;
        H.Insert();
        H.CalcFields(Total);
        if H.Total < 5 then
            Error('total %1', H.Total);
    end;

    [Test]
    procedure IndirectCalcSums()
    var
        G: Codeunit "LC Granted";
        R: Record "LC Read Ind";
    begin
        G.InsertReadInd(13);
        R.CalcSums(Amount);
    end;

    [Test]
    procedure IndirectReadPermission()
    var
        R: Record "LC Read Ind";
        I: Record "LC Ind";
    begin
        if R.ReadPermission() then
            Error('read');
        if not I.ReadPermission() then
            Error('direct read');
        if I.WritePermission() then
            Error('write');
    end;

    [Test]
    procedure BulkByRowReadOnlyByLicense()
    var
        R: Record "LC Read Ind Before";
    begin
        R.Id := 1;
        R.Insert();
        R.SetRange(Id, 99);
        R.ModifyAll(Amount, 2, true);
        R.Reset();
        R.ModifyAll(Amount, 1, true);
        R.DeleteAll(true);
    end;

    [Test]
    procedure BulkByRowNoMatchReadRefusedByLicense()
    var
        G: Codeunit "LC Granted";
        R: Record "LC Read Ind On";
    begin
        G.InsertReadIndOn(1);
        R.SetRange(Id, 99);
        R.ModifyAll(Amount, 2, true);
    end;

    local procedure SeedAndRestrict()
    var
        B: Record "LC Read Ind Before";
        E: Record "LC Read Ind Ext";
    begin
        B.Id := 1;
        B.Insert();
        E.Id := 1;
        E.Insert();
        Restrict();
    end;

    local procedure Restrict()
    begin
        Mock.Start();
        Mock.Set('LC R');
    end;

    [Test]
    procedure BulkNoMatchDeniedTableTrigger()
    var
        R: Record "LC Read Ind Before";
    begin
        SeedAndRestrict();
        R.SetRange(Id, 99);
        R.ModifyAll(Amount, 2, true);
    end;

    [Test]
    procedure BulkNoMatchDeniedExtensionTrigger()
    var
        R: Record "LC Read Ind Ext";
    begin
        SeedAndRestrict();
        R.SetRange(Id, 99);
        R.ModifyAll(Amount, 2, true);
    end;

    [Test]
    procedure BulkEmptyDeniedTableTriggerRecordRef()
    var
        RR: RecordRef;
    begin
        Restrict();
        RR.Open(Database::"LC Read Ind Before");
        RR.DeleteAll(true);
    end;

    [Test]
    procedure BulkEmptyDeniedExtensionTriggerRecordRef()
    var
        RR: RecordRef;
    begin
        Restrict();
        RR.Open(Database::"LC Read Ind Ext");
        RR.DeleteAll(true);
    end;

    [Test]
    procedure BulkMatchDeniedTableTrigger()
    var
        R: Record "LC Read Ind Before";
    begin
        SeedAndRestrict();
        asserterror R.ModifyAll(Amount, 2, true);
        Expect('Sorry, the current permissions prevented the action. (TableData 50105 LC Read Ind Before Modify: main)', 'DB:ClientModifyDenied');
        Mock.Stop();
    end;

    [Test]
    procedure BulkMatchDeniedExtensionTrigger()
    var
        R: Record "LC Read Ind Ext";
    begin
        SeedAndRestrict();
        asserterror R.ModifyAll(Amount, 2, true);
        Expect('Sorry, the current permissions prevented the action. (TableData 50107 LC Read Ind Ext Modify: main)', 'DB:ClientModifyDenied');
        Mock.Stop();
    end;

    [Test]
    procedure BlankInsert()
    var
        R: Record "LC Blank";
    begin
        R.Id := 1;
        R.Insert();
    end;
}
"#;

fn license() -> Arc<al_host::license::License> {
    let bytes = al_host::license::synthetic::file(
        "Synthetic Licensee",
        "1/2/2040",
        &[
            (
                "TableData",
                &[
                    (1, 50099, 31),
                    (50100, 50100, 449),
                    (50101, 50101, 31),
                    (50102, 50102, 480),
                    (50104, 50104, 31),
                    // 50105 and 50107: Read indirect, Insert, Modify and Delete yes. 50106: all indirect.
                    (50105, 50105, 62),
                    (50106, 50106, 480),
                    (50107, 50107, 62),
                    (50108, 50108, 62),
                    (50109, 99999, 31),
                ],
            ),
            ("Codeunit", &[(1, 999999, 31)]),
            ("TableDescription", &[(1, 999999, 31)]),
        ],
    );
    Arc::new(al_host::license::parse(&bytes).expect("the synthetic license parses"))
}

fn results() -> &'static CorpusRuntime {
    static RT: std::sync::OnceLock<CorpusRuntime> = std::sync::OnceLock::new();
    RT.get_or_init(|| {
        run_main(
            MAIN,
            &RunOptions {
                license: Some(license()),
                ..Default::default()
            },
        )
    })
}

fn outcome(test: &str) -> Outcome {
    results()
        .results()
        .iter()
        .find(|r| r.test == test)
        .unwrap_or_else(|| panic!("{test} did not run"))
        .outcome
        .clone()
}

fn passes(test: &str) {
    assert_eq!(outcome(test), Outcome::Pass, "{test}");
}

fn refused(test: &str, reason: &str) {
    match outcome(test) {
        Outcome::NotRun(why) => assert!(why.contains(reason), "{test}: {why}"),
        other => panic!("{test}: {other:?}"),
    }
}

#[test]
fn an_insert_the_license_grants_only_indirectly_needs_the_permissions_property() {
    passes("IndirectInsertDenied");
    passes("IndirectRecordRefInsertDenied");
    passes("IndirectInsertThroughGrant");
    passes("TemporaryIsNotChecked");
    passes("FullLicenseInserts");
}

#[test]
fn modify_and_delete_at_indirect_reuse_the_user_level_denials() {
    passes("IndirectModifyAndDeleteDenied");
}

#[test]
fn a_read_the_license_grants_only_indirectly_needs_the_permissions_property() {
    passes("IndirectReadDenied");
    passes("IndirectReadOfAnEmptyTable");
    passes("IndirectReadThroughGrant");
    passes("IndirectReadByFlowField");
    passes("IndirectReadPermission");
    // CalcSums at an indirect level is not pinned (corpus:"LT Y24 Perm Reads" pins it under a set without Read).
    refused("IndirectCalcSums", "read shape other than");
}

/// No cell measures a license that limits the read of a row-by-row bulk write, so it keeps the answer it had before the
/// read check: an allowed write runs, and a denied one over no matching row asks for its read with an OnModify trigger.
#[test]
fn a_bulk_write_by_row_gets_no_read_check_from_the_license() {
    passes("BulkByRowReadOnlyByLicense");
    // The denied write over no matching row asks its read as before, and that read is not pinned under a license.
    refused(
        "BulkByRowNoMatchReadRefusedByLicense",
        "finds no row on a table that has rows",
    );
}

/// A bulk write the permission sets deny, on a table whose license limits the read, keeps the decision of each row state as it
/// was before the read check, with a trigger of the table and with one of a table extension.
#[test]
fn a_denied_bulk_write_under_a_license_that_limits_the_read_keeps_each_row_state() {
    for trigger in ["TableTrigger", "ExtensionTrigger"] {
        passes(&format!("BulkMatchDenied{trigger}"));
        refused(
            &format!("BulkNoMatchDenied{trigger}"),
            "a write on a missing or existing row, through a RecordRef or with triggers",
        );
        refused(
            &format!("BulkEmptyDenied{trigger}RecordRef"),
            "on an empty table with triggers, through a RecordRef or with the object's Permissions",
        );
    }
}

/// An app of its own: a subscriber of the database trigger setup would have every write of [`MAIN`] ask it.
const SETUP: &str = r#"
table 50108 "LC Read Ind Setup"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 50108 "LC S"
{
    Assignable = true;
    Permissions = tabledata "LC Read Ind Setup" = r;
}

codeunit 50130 "LC Setup Asks"
{
    SingleInstance = true;

    var
        Asked: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"LC Read Ind Setup" then
            Asked += 1;
    end;

    procedure Count(): Integer
    begin
        exit(Asked);
    end;
}

codeunit 50131 "LC Setup Tests"
{
    Subtype = Test;

    [Test]
    procedure BulkEmptyRunTriggerAsksNoSetup()
    var
        Mock: Codeunit "Permissions Mock";
        Asks: Codeunit "LC Setup Asks";
        R: Record "LC Read Ind Setup";
    begin
        Mock.Start();
        Mock.Set('LC S');
        R.ModifyAll(Amount, 2, true);
        if Asks.Count() <> 0 then
            Error('setup asked %1 times', Asks.Count());
        // The write of a DeleteAll over an empty table asks the setup itself, so only that nothing is raised is checked.
        R.DeleteAll(true);
        Mock.Stop();
    end;
}
"#;

/// Over an empty table with RunTrigger, a bulk write the permission sets deny asks no database trigger setup, as before the
/// read check.
#[test]
fn a_denied_bulk_write_over_an_empty_table_asks_no_trigger_setup_under_a_license_that_limits_the_read() {
    let run = run_main(
        SETUP,
        &RunOptions {
            license: Some(license()),
            ..Default::default()
        },
    );
    for r in run.results() {
        assert_eq!(r.outcome, Outcome::Pass, "{}", r.test);
    }
    assert_eq!(run.results().len(), 1);
}

#[test]
fn a_blank_license_level_is_refused() {
    refused("BlankInsert", "license");
}
