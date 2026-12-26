//! The table's own write triggers on a `TableType = CRM` table through the test connection (al-vm `crm/triggers.rs`): what the corpus
//! cells (corpus:"SES CRM Triggered Tests") do not measure is refused. The served shapes are those cells and the neighbor app.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;

/// `Act` is what the trigger does; it is a global of the table, so the variable hands it to its trigger.
const TRIGGERS: &str = "table 50100 Row { TableType = CRM;
    fields { field(1; K; Guid) { } field(2; Name; Text[50]) { trigger OnValidate() begin Note := xRec.Name; end; } field(3; Note; Text[100]) { } }
    keys { key(PK; K) { } }
    trigger OnInsert() begin Perform(); end;
    trigger OnModify() begin Perform(); end;
    trigger OnRename() begin Perform(); end;
    trigger OnDelete() begin Perform(); end;
    var Act: Text;
    procedure SetAct(NewAct: Text) begin Act := NewAct; end;
    procedure XRecName(): Text begin exit(xRec.Name); end;
    local procedure Perform()
    var Other: Record Row; Ref: RecordRef;
    begin
        case Act of
            '': Note := 'ran';
            'key': Note := Format(K);
            'record id': Note := Format(RecordId());
            'ref key': begin Ref.GetTable(Rec); Note := Format(Ref.Field(1).Value()); end;
            'copied key': begin Other := Rec; Note := Format(Other.K); end;
            'new key': K := CreateGuid();
            'xRec': Note := xRec.Name;
            'xRec of Rec': Note := Rec.XRecName();
            'system id': Note := Format(SystemId);
            'rows': Note := Format(Other.Count());
            'raise': Error('raised');
            'commit': Commit();
            'validate': Validate(Name, 'b');
            'new system id': SystemId := CreateGuid();
            'unregister': UnregisterTableConnection(TableConnectionType::CRM, 'A');
        end;
    end; }
table 50101 Extended { TableType = CRM; fields { field(1; K; Guid) { } } keys { key(PK; K) { } } }
tableextension 50102 Ext extends Extended { trigger OnInsert() begin end; }
codeunit 50100 C {
    local procedure Connect(Name: Text)
    begin
        RegisterTableConnection(TableConnectionType::CRM, Name, '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, Name);
    end;
    [TryFunction] local procedure TryRename(var R: Record Row; NewKey: Guid) begin R.Rename(NewKey); end;
    [TryFunction] local procedure TryBelow(var R: Record Row) begin PlainRename(R); end;
    [TryFunction] local procedure TryInsert(var R: Record Row) begin R.Insert(true); end;
    local procedure PlainRename(var R: Record Row) begin R.Rename(CreateGuid()); end;
    procedure Go(How: Text; Act: Text): Text
    var R: Record Row; E: Record Extended; Ref: RecordRef; Ok: Boolean;
    begin
        Connect('A');
        R.K := CreateGuid(); R.Name := 'a';
        if How in ['modify', 'delete', 'rename', 'rename to itself', 'plain rename', 'unused try', 'below a try', 'delete all', 'duplicate'] then R.Insert(false);
        R.SetAct(Act);
        case How of
            'insert', 'duplicate': R.Insert(true);
            'empty': begin Clear(R.K); R.Insert(true); end;
            'used': Ok := R.Insert(true);
            'with id': R.Insert(true, true);
            'ref': begin Ref.GetTable(R); Ref.Insert(true); end;
            'other default': begin Connect('B'); R.Insert(true); end;
            'modify', 'missing': R.Modify(true);
            'delete': R.Delete(true);
            'rename': if not TryRename(R, CreateGuid()) then Error(GetLastErrorText());
            'rename to itself': if not TryRename(R, R.K) then Error(GetLastErrorText());
            'plain rename': R.Rename(CreateGuid());
            'unused try': TryRename(R, CreateGuid());
            'below a try': if not TryBelow(R) then Error(GetLastErrorText());
            'insert in a try': if not TryInsert(R) then Error(GetLastErrorText());
            'delete all': R.DeleteAll(true);
            'rolled back': begin R.Insert(true); asserterror Error('x'); R.FindFirst(); end;
            'extension': begin E.K := CreateGuid(); E.Insert(true); end;
        end;
        exit(R.Note + '|' + Format(IsNullGuid(R.K)));
    end;
}";

fn run(how: &str, act: &str) -> Result<Value, Signal> {
    let args = vec![Value::Text(how.into()), Value::Text(act.into())];
    al_testkit::run_with(TRIGGERS, "C", "Go", args).map(|(result, _)| result)
}

fn refused(how: &str, act: &str, fragment: &str) {
    match run(how, act) {
        Err(Signal::Unsupported(why)) => assert!(why.contains(fragment), "{how}, {act}: {why}"),
        other => panic!("{how}, {act}: expected a refusal, got {other:?}"),
    }
}

// corpus:"SES CRM Triggered Tests"/Crm_InsertTrue_EmptyGuid_RunsOnInsert and the RunsOnModify and OnRename cells.
#[test]
fn a_pinned_statement_runs_the_trigger_and_keeps_a_key() {
    for how in ["insert", "empty", "modify", "rename"] {
        match run(how, "") {
            Ok(Value::Text(t)) => assert_eq!(t.as_str(), "ran|No", "{how}"),
            other => panic!("{how}: {other:?}"),
        }
    }
}

#[test]
fn a_statement_outside_the_pinned_shape_is_refused() {
    for (how, why) in [
        ("used", "only for the statement form"),
        ("with id", "only for the statement form"),
        ("ref", "on a Record variable"),
        ("delete all", "on a Record variable"),
        ("other default", "a connection that is not the default"),
        ("duplicate", "for a key that is stored already"),
        ("rename to itself", "for a key that is stored already"),
        ("missing", "before a missing row fails"),
        ("plain rename", "only for Rename in a TryFunction"),
        ("unused try", "only for Rename in a TryFunction"),
        ("below a try", "only for Rename in a TryFunction"),
        ("insert in a try", "only for Rename in a TryFunction"),
        ("extension", "a table extension's triggers"),
    ] {
        refused(how, "", why);
    }
}

#[test]
fn the_key_bc_assigns_or_changes_is_refused_while_the_trigger_runs() {
    for how in ["empty", "rename"] {
        for act in ["key", "record id", "ref key", "copied key"] {
            refused(how, act, "the key of a TableType = CRM record while OnInsert");
        }
    }
}

#[test]
fn xrec_the_system_id_and_the_rows_are_refused_while_the_trigger_runs() {
    for how in ["insert", "modify", "rename"] {
        refused(how, "xRec", "xRec in a trigger of a TableType = CRM table");
        refused(how, "rows", "the rows while a trigger of such a table runs");
    }
    // Rename refuses the call itself: Rec holds the key it hides.
    for how in ["insert", "modify"] {
        refused(how, "xRec of Rec", "xRec in a trigger of a TableType = CRM table");
    }
    refused("insert", "system id", "the SystemId in OnInsert");
}

#[test]
fn a_trigger_that_raises_or_writes_the_key_or_changes_the_connection_is_refused() {
    for how in ["insert", "empty", "modify", "rename"] {
        refused(how, "new key", "a trigger that writes the key or a system field");
        refused(how, "raise", "a trigger that raises an error");
    }
    refused(
        "insert",
        "unregister",
        "a trigger that changes the default table connection",
    );
}

/// The first write of a CRM table asks the subscribers of `Global Triggers` for its setup (`Mode`: what they do).
const SETUP: &str = r#"table 50100 Row { TableType = CRM; fields { field(1; K; Guid) { } field(2; Note; Text[50]) { } } keys { key(PK; K) { } }
    trigger OnInsert() var L: Codeunit Log; begin Note := 'ran'; if L.GetMode() = 'trigger decides' then L.Add('t'); end; }
table 50105 Quiet { TableType = CRM; fields { field(1; K; Guid) { } field(2; Note; Text[50]) { } } keys { key(PK; K) { } }
    trigger OnInsert() begin Note := 'ran'; end; }
table 50101 Wide { TableType = CRM; fields { field(1; K; Integer) { } } keys { key(PK; K) { } }
    trigger OnInsert() begin end; }
table 50104 Ordinary { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
codeunit 50102 Log { SingleInstance = true;
    var Text: Text; Mode: Text;
    procedure Add(What: Text) begin Text += What; end;
    procedure Get(): Text begin exit(Text); end;
    procedure SetMode(M: Text) begin Mode := M; end;
    procedure GetMode(): Text begin exit(Mode); end; }
codeunit 50103 Sub {
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var L: Codeunit Log; O: Record Ordinary;
    begin
        if not (TableId in [Database::Row, Database::Wide, Database::Quiet]) then exit;
        case L.GetMode() of
            'logs': L.Add('s');
            'writes a row': O.Insert();
            'commits': Commit();
            'raises': Error('raised');
            'turns on': OnDatabaseInsert := true;
            'turns on another': OnDatabaseModify := true;
            'reads a row': if O.FindFirst() then OnDatabaseModify := true;
            'trigger decides': OnDatabaseModify := L.Get() <> '';
        end;
    end; }
codeunit 50106 Idle { EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnNothing', '', false, false)]
    local procedure Nothing() begin end; }
codeunit 50107 Heard { EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer) begin end; }
codeunit 50108 Pub { [IntegrationEvent(false, false)] procedure OnNothing() begin end; }
codeunit 50109 Untouched { SingleInstance = true;
    var N: Integer;
    procedure Touch() begin N += 1; end; }
codeunit 50100 C {
    var Silent: Codeunit Idle; Listens: Codeunit Heard;
    procedure Go(Mode: Text; Wide: Boolean; Asked: Boolean): Text
    var R: Record Row; W: Record Wide; L: Codeunit Log;
    begin
        if Mode = 'binds an idle instance' then BindSubscription(Silent);
        if Mode = 'binds a subscriber of the ask' then BindSubscription(Listens);
        RegisterTableConnection(TableConnectionType::CRM, 'A', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'A');
        if Asked then begin R.K := CreateGuid(); R.Insert(false); R.K := CreateGuid(); end;
        L.SetMode(Mode);
        if Wide then W.Insert(true) else R.Insert(true);
        exit(R.Note);
    end;
    procedure MakeCarried() var U: Codeunit Untouched; begin U.Touch(); end;
    procedure Carried(): Text begin exit(Go('', false, false)); end;
    procedure Quiet(): Text
    var Q: Record Quiet; L: Codeunit Log;
    begin
        RegisterTableConnection(TableConnectionType::CRM, 'A', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'A');
        L.SetMode('logs');
        Q.K := CreateGuid(); Q.Insert(true);
        exit(Q.Note + '|' + L.Get());
    end;
}"#;

fn setup(mode: &str, wide: bool, asked: bool) -> Result<Value, Signal> {
    let args = vec![Value::Text(mode.into()), Value::Boolean(wide), Value::Boolean(asked)];
    al_testkit::run_with(SETUP, "C", "Go", args).map(|(result, _)| result)
}

// Whether the ask comes before or after the trigger is not pinned: served where no AL code can tell.
#[test]
fn a_setup_ask_that_leaves_nothing_runs_the_trigger() {
    for (mode, asked) in [
        ("", false),
        ("reads a row", false),
        ("turns on another", false),
        ("binds an idle instance", false),
        ("logs", true),
        ("trigger decides", true),
    ] {
        match setup(mode, false, asked) {
            Ok(Value::Text(t)) => assert_eq!(t.as_str(), "ran", "{mode}"),
            other => panic!("{mode}: {other:?}"),
        }
    }
}

// A single instance an earlier codeunit left, which neither the ask nor the trigger uses, is no state the ask left.
#[test]
fn a_carried_single_instance_nothing_uses_leaves_the_setup_ask_served() {
    let mut b = al_testkit::Built::from_source(SETUP);
    b.run_in("C", "MakeCarried").expect("made");
    let moved = b.session.take_single_instances();
    b.session.adopt_single_instances(moved);
    match b.run_in("C", "Carried") {
        Ok(Value::Text(t)) => assert_eq!(t.as_str(), "ran"),
        other => panic!("{other:?}"),
    }
}

// The trigger reads nothing the subscriber changed: the log holds the same in both orders.
#[test]
fn a_subscriber_that_logs_shows_no_order_to_a_trigger_that_does_not_read_the_log() {
    match al_testkit::run_with(SETUP, "C", "Quiet", vec![]) {
        Ok((Value::Text(t), _)) => assert_eq!(t.as_str(), "ran|s"),
        other => panic!("{:?}", other.map(|(v, _)| v)),
    }
}

#[test]
fn a_setup_ask_that_could_show_its_order_is_refused() {
    let order = "a subscriber to the setup of the database events whose order";
    for (mode, wide, fragment) in [
        ("logs", false, order),
        ("writes a row", false, order),
        ("commits", false, order),
        ("trigger decides", false, order),
        ("binds a subscriber of the ask", false, order),
        ("raises", false, "a subscriber that raises an error"),
        ("raises", true, "a primary key that is not one Guid field"),
        ("turns on", false, "whether the database trigger runs"),
    ] {
        match setup(mode, wide, false) {
            Err(Signal::Unsupported(why)) => assert!(why.contains(fragment), "{mode}: {why}"),
            other => panic!("{mode}: expected a refusal, got {other:?}"),
        }
    }
}

/// What the subscriber changes reaches the trigger through a global of the record (`Mode`: which one the trigger reads).
const SHARED: &str = r#"table 50100 Row { TableType = CRM; fields { field(1; K; Guid) { } field(2; Note; Text[50]) { } } keys { key(PK; K) { } }
    trigger OnInsert() var T: Text;
    begin
        case Mode of
            'list', 'returned list': Note := Format(Seen.Count());
            'list by foreach': foreach T in Seen do Note += T;
            'temporary table': Note := Format(Buf.Count());
            'statements', 'statements, no read': if SessionInformation.SqlStatementsExecuted() - Before > 0 then Note := 'more' else Note := 'same';
            'rows read': if SessionInformation.SqlRowsRead() - Before > 0 then Note := 'more' else Note := 'same';
            else Note := 'ran';
        end;
    end;
    procedure Share(M: Text; List: List of [Text]; var Temp: Record Ordinary temporary)
    begin
        Mode := M; Seen := List; Buf.Copy(Temp, true);
        if Mode in ['statements', 'statements, no read'] then Before := SessionInformation.SqlStatementsExecuted();
        if Mode = 'rows read' then Before := SessionInformation.SqlRowsRead();
    end;
    var Seen: List of [Text]; Buf: Record Ordinary temporary; Mode: Text; Before: BigInteger; }
table 50104 Ordinary { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
codeunit 50102 Log { SingleInstance = true;
    var Seen: List of [Text]; Temp: Record Ordinary temporary; Mode: Text;
    procedure Share(M: Text; var R: Record Row) var Own: List of [Text];
    begin
        Mode := M;
        if M = 'own list' then begin Own.Add('o'); R.Share(M, Own, Temp); end else R.Share(M, Seen, Temp);
    end;
    procedure GetList(): List of [Text] begin exit(Seen); end;
    procedure SetMode(M: Text) begin Mode := M; end;
    procedure Ask() var O: Record Ordinary;
    begin
        case Mode of
            'list', 'returned list', 'list by foreach': Seen.Add('s');
            'temporary table': begin Temp.K := 1; Temp.Insert(); end;
            'statements', 'rows read': if O.FindFirst() then;
            'own list': Mode := 'asked';
        end;
    end; }
codeunit 50103 Sub {
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var L: Codeunit Log;
    begin
        if TableId = Database::Row then L.Ask();
    end; }
codeunit 50100 C {
    procedure Go(Mode: Text): Text
    var R: Record Row; L: Codeunit Log; Own: Record Ordinary temporary;
    begin
        RegisterTableConnection(TableConnectionType::CRM, 'A', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'A');
        if Mode = 'returned list' then begin L.SetMode(Mode); R.Share(Mode, L.GetList(), Own); end else L.Share(Mode, R);
        if Mode = 'asked, statements' then begin R.K := CreateGuid(); R.Insert(false); R.Share('statements', L.GetList(), Own); end;
        R.K := CreateGuid(); R.Insert(true);
        exit(R.Note);
    end;
}"#;

fn shared(mode: &str) -> Result<Value, Signal> {
    al_testkit::run_with(SHARED, "C", "Go", vec![Value::Text(mode.into())]).map(|(v, _)| v)
}

#[test]
fn a_setup_ask_that_reaches_the_trigger_through_the_record_is_refused() {
    let order = "a subscriber to the setup of the database events whose order";
    for mode in ["list", "list by foreach", "returned list", "temporary table"] {
        match shared(mode) {
            Err(Signal::Unsupported(why)) => assert!(why.contains(order), "{mode}: {why}"),
            other => panic!("{mode}: expected a refusal, got {other:?}"),
        }
    }
    // A list global of the record that the subscriber does not reach shows no order.
    match shared("own list") {
        Ok(Value::Text(t)) => assert_eq!(t.as_str(), "ran"),
        other => panic!("own list: {other:?}"),
    }
}

// The write itself is an operation of the store, so a SQL counter read before it and in its trigger differs by an unknown
// number, whether the subscriber reads a row, reads none or was asked before.
#[test]
fn a_sql_counter_shows_no_change_since_before_the_write() {
    for mode in ["statements", "statements, no read", "rows read", "asked, statements"] {
        match shared(mode) {
            Err(Signal::Unsupported(why)) => {
                assert!(why.contains("a comparison of a SQL counter value"), "{mode}: {why}")
            }
            other => panic!("{mode}: expected a refusal, got {other:?}"),
        }
    }
}

// A rollback after the write leaves the rows only by assumption (crm_connection.rs `rows_stay_after_the_rollback_of_a_caught_error`).
#[test]
fn a_commit_in_the_trigger_does_not_commit_the_write() {
    assumptions::clear_hits();
    assert!(run("rolled back", "commit").is_ok());
    assert!(assumptions::take_hits().contains(&Assumption::RecordRefGetTableCrmConnection));
}

#[test]
fn xrec_of_a_validate_in_the_trigger_and_a_written_system_id_are_refused() {
    for how in ["insert", "empty", "modify", "rename", "delete"] {
        // An empty key and a Rename refuse the Validate itself: Rec holds the key they hide.
        let why = match how {
            "empty" | "rename" => "the key of a TableType = CRM record while OnInsert",
            _ => "xRec in a trigger of a TableType = CRM table",
        };
        refused(how, "validate", why);
        refused(how, "new system id", "a trigger that writes the key or a system field");
    }
}
