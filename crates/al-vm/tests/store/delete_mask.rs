//! What the corpus does not reach next to corpus:"DRO Probe" (record/crud/DeleteAllRowCodeOrder.al, al-runner issue
//! 10811): the writes and setups that stay refused under the global trigger mask 4 (globaltriggers.rs
//! `GlobalSetup::delete_mask`), and the reads that stay refused in the row code of a descending DeleteAll
//! (records/delete_all_order.rs `webhook_is_empty_in_database_delete`).

use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 69800 "DM Row"
{
    fields { field(1; Id; Integer) { } field(2; Info; Text[20]) { } }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnInsert() begin Stop('insert'); end;
    trigger OnModify() begin Stop('modify'); end;
    trigger OnDelete() begin Stop('delete'); end;
    trigger OnRename() begin Stop('rename'); end;
    local procedure Stop(At: Text) var Ctl: Codeunit "DM Ctl"; begin if Ctl.Mode() = At then Error('stopped'); end;
}
table 69801 "DM Alone" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 69802 "DM Insert Too" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 69803 "DM Mask 20" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 69804 "DM No Mask"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
    trigger OnDelete() var Ctl: Codeunit "DM Ctl"; begin if Ctl.Mode() = 'ondelete' then Ctl.AskWebhook(); end;
}
table 69805 "DM Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 2000000095 "API Webhook Subscription"
{
    DataPerCompany = false;
    fields { field(1; "Subscription Id"; Text[150]) { } }
    keys { key(PK; "Subscription Id") { } }
}
codeunit 69806 "DM Ctl"
{
    SingleInstance = true;
    var Seen: Text; M: Text;
    procedure Add(T: Text) begin Seen += T; end;
    procedure Take() T: Text begin T := Seen; Seen := ''; end;
    procedure Mode(): Text begin exit(M); end;
    procedure SetMode(T: Text) begin M := T; end;
    procedure AskWebhook() var W: Record "API Webhook Subscription"; begin if W.IsEmpty() then; end;
}
codeunit 69807 "DM Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure Mask(TableId: Integer; var TableTriggerMask: Integer)
    var Ctl: Codeunit "DM Ctl";
    begin
        case TableId of
            Database::"DM Row", Database::"DM Alone", Database::"DM Insert Too": TableTriggerMask := 4;
            Database::"API Webhook Subscription": if Ctl.Mode() = 'platform' then TableTriggerMask := 4;
            Database::"DM Mask 20": TableTriggerMask := 20;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var Ctl: Codeunit "DM Ctl";
    begin
        OnDatabaseDelete := TableId in [Database::"DM Row", Database::"DM Insert Too", Database::"DM Mask 20", Database::"DM No Mask"];
        if (TableId = Database::"API Webhook Subscription") and (Ctl.Mode() = 'platform') then OnDatabaseDelete := true;
        OnDatabaseInsert := TableId = Database::"DM Insert Too";
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnGlobalDelete', '', false, false)]
    local procedure GD(RecRef: RecordRef) var Ctl: Codeunit "DM Ctl"; begin Ctl.Add('g'); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure DD(RecRef: RecordRef)
    var Ctl: Codeunit "DM Ctl"; W: Record "API Webhook Subscription"; O: Record "DM Other"; RR: RecordRef;
    begin
        case Ctl.Mode() of
            'database delete': Error('stopped');
            'webhook': Ctl.AskWebhook();
            'filtered': begin W.SetRange("Subscription Id", 'a'); if W.IsEmpty() then; end;
            'count': if W.Count() = 0 then;
            'recordref': begin RR.Open(Database::"API Webhook Subscription"); if RR.IsEmpty() then; end;
            'other': if O.IsEmpty() then;
            'then other': begin Ctl.AskWebhook(); if O.IsEmpty() then; end;
            'other then': begin if O.IsEmpty() then; Ctl.AskWebhook(); end;
        end;
        Ctl.Add('d' + Format(RecRef.Field(1).Value()));
    end;
}
codeunit 69808 C
{
    var Ctl: Codeunit "DM Ctl";

    local procedure Seed(TableNo: Integer; Rows: Integer)
    var RR: RecordRef; i: Integer;
    begin
        RR.Open(TableNo);
        for i := 1 to Rows do begin RR.Field(1).Value := i; RR.Insert(false); end;
    end;

    procedure Deletes(): Text
    var R: Record "DM Row";
    begin
        Seed(Database::"DM Row", 4);
        R.Get(1); R.Delete(true);
        R.Get(2); R.Delete(false);
        R.Ascending(false); R.DeleteAll(true);
        exit(Ctl.Take());
    end;
    procedure Temporary(): Text
    var R: Record "DM Row" temporary;
    begin
        R.Id := 1; R.Insert(true); R.Modify(true); R.Rename(2); R.Delete(true);
        exit(Ctl.Take() + Format(R.Count()));
    end;

    procedure InsertFalse() var R: Record "DM Row"; begin R.Id := 1; R.Insert(false); end;
    procedure InsertTrue() var R: Record "DM Row"; begin R.Id := 1; R.Insert(true); end;
    procedure RefInsertTrue() var RR: RecordRef; begin RR.Open(Database::"DM Row"); RR.Field(1).Value := 1; RR.Insert(true); end;
    procedure Modify() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); R.Get(1); R.Modify(false); end;
    procedure ModifyAll() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); R.ModifyAll(Info, 'x'); end;
    procedure Rename() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); R.Get(1); R.Rename(2); end;
    procedure RefDelete() var RR: RecordRef; begin Seed(Database::"DM Row", 1); RR.Open(Database::"DM Row"); RR.FindFirst(); RR.Delete(true); end;
    procedure RefInsertKeepId() var RR: RecordRef; begin RR.Open(Database::"DM Row"); RR.Field(1).Value := 1; RR.Insert(false, true); end;
    procedure Platform() var W: Record "API Webhook Subscription"; begin Ctl.SetMode('platform'); W.DeleteAll(true); end;
    procedure MovedDelete() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); R.ChangeCompany(CompanyName()); R.Get(1); R.Delete(true); end;
    procedure MovedDeleteAll() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); R.ChangeCompany(CompanyName()); R.DeleteAll(true); end;
    procedure MovedDeleteAllAsksFirst() var R: Record "DM Row"; begin R.ChangeCompany(CompanyName()); R.DeleteAll(true); end;
    procedure MovedRefInsert() var RR: RecordRef; begin RR.Open(Database::"DM Row"); RR.ChangeCompany(CompanyName()); RR.Field(1).Value := 1; RR.Insert(false); end;
    // An error of the row code before the refusal would hide it from asserterror.
    procedure StoppedRefDelete() var RR: RecordRef; begin Seed(Database::"DM Row", 1); Ctl.SetMode('database delete'); RR.Open(Database::"DM Row"); RR.FindFirst(); asserterror RR.Delete(true); end;
    procedure StoppedRefDeleteTrigger() var RR: RecordRef; begin Seed(Database::"DM Row", 1); Ctl.SetMode('delete'); RR.Open(Database::"DM Row"); RR.FindFirst(); asserterror RR.Delete(true); end;
    procedure StoppedInsert() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); Ctl.SetMode('insert'); R.Id := 2; asserterror R.Insert(true); end;
    procedure StoppedModify() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); Ctl.SetMode('modify'); R.Get(1); asserterror R.Modify(true); end;
    procedure StoppedModifyAll() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); Ctl.SetMode('modify'); asserterror R.ModifyAll(Info, 'x', true); end;
    procedure StoppedRename() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); Ctl.SetMode('rename'); R.Get(1); asserterror R.Rename(2); end;
    procedure Truncate() var R: Record "DM Row"; begin Seed(Database::"DM Row", 1); R.Truncate(); end;
    procedure Alone() var R: Record "DM Alone"; begin R.DeleteAll(true); end;
    procedure InsertToo() var R: Record "DM Insert Too"; begin R.DeleteAll(true); end;
    procedure Mask20() var R: Record "DM Mask 20"; begin R.DeleteAll(true); end;

    procedure Descending(Mode: Text): Text
    var R: Record "DM No Mask";
    begin
        Seed(Database::"DM No Mask", 3);
        Ctl.SetMode(Mode);
        R.Ascending(false);
        R.DeleteAll(true);
        exit(Ctl.Take());
    end;
    procedure Webhook(): Text begin exit(Descending('webhook')); end;
    procedure Filtered(): Text begin exit(Descending('filtered')); end;
    procedure Counted(): Text begin exit(Descending('count')); end;
    procedure ThroughRecordRef(): Text begin exit(Descending('recordref')); end;
    procedure OtherTable(): Text begin exit(Descending('other')); end;
    procedure ThenOtherTable(): Text begin exit(Descending('then other')); end;
    procedure AfterOtherTable(): Text begin exit(Descending('other then')); end;
    procedure InOnDelete(): Text begin exit(Descending('ondelete')); end;
    procedure HoldsARow(): Text
    var W: Record "API Webhook Subscription";
    begin
        W."Subscription Id" := 'a'; W.Insert();
        exit(Descending('webhook'));
    end;
}
"#;

/// The routines of `routines` that do not refuse with a text that starts with `why`.
fn not_refused(routines: &[&str], why: &str) -> Vec<String> {
    let wrong = |r: &&str| match al_testkit::run_in(SRC, "C", r) {
        Err(Signal::Unsupported(m)) if m.starts_with(why) => None,
        other => Some(format!("{r}: {other:?}")),
    };
    routines.iter().filter_map(wrong).collect()
}

/// As corpus:"DRO Probe"/AllRowCode_PrimaryKey_Order and corpus:"DRO Probe"/AllRowCode_SingleDelete_Control; a temporary
/// record asks for no setup (corpus:"Probe Environment Contracts"/GlobalTriggers_TemporaryRecord_RaisesNoDatabaseEventAndAsksNoSetup).
#[test]
fn deletes_under_the_mask_4_raise_no_global_event() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "Deletes")), "d1d2d4d3");
    assert_eq!(text(al_testkit::run_in(SRC, "C", "Temporary")), "0");
}

#[test]
fn other_writes_and_setups_under_the_mask_4_are_refused() {
    let writes = [
        "InsertFalse",
        "InsertTrue",
        "RefInsertTrue",
        "Modify",
        "ModifyAll",
        "Rename",
        "RefDelete",
        "Truncate",
        "Alone",
        "InsertToo",
        "RefInsertKeepId",
        "Platform",
        "MovedDelete",
        "MovedDeleteAll",
        "MovedDeleteAllAsksFirst",
        "MovedRefInsert",
        "StoppedRefDelete",
        "StoppedRefDeleteTrigger",
        "StoppedInsert",
        "StoppedModify",
        "StoppedModifyAll",
        "StoppedRename",
    ];
    let wrong = not_refused(&writes, "Global Triggers: table trigger mask 4 for ");
    assert!(wrong.is_empty(), "{wrong:#?}");
    let wrong = not_refused(&["Mask20"], "Global Triggers: table trigger mask 20 for ");
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// The read of corpus-pr2642:"DRO Webhook Probe"/RowCodeReads_WebhookIsEmpty_Order runs under its own assumption.
#[test]
fn a_webhook_is_empty_in_on_database_delete_keeps_the_scan_order() {
    al_builtins::assumptions::take_hits();
    assert_eq!(text(al_testkit::run_in(SRC, "C", "Webhook")), "d3d2d1");
    let hits = al_builtins::assumptions::take_hits();
    assert!(hits.contains(&al_builtins::assumptions::Assumption::DeleteAllWebhookIsEmpty));
}

#[test]
fn other_reads_in_the_row_code_stay_refused() {
    let reads = [
        "Filtered",
        "Counted",
        "ThroughRecordRef",
        "OtherTable",
        "ThenOtherTable",
        "AfterOtherTable",
        "InOnDelete",
        "HoldsARow",
    ];
    let wrong = not_refused(&reads, "DeleteAll with delete events, database triggers or OnDelete");
    assert!(wrong.is_empty(), "{wrong:#?}");
}
