//! Event publishers and subscribers end to end: AL source → compile → run.
//!
//! Semantics are pinned by corpus tests, cited per test; subscriber order
//! among several subscribers is NOT pinned there, so no test depends on it.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_sema::workspace::AppSource;
use al_testkit::{boolean, error_message, int, text};
use al_vm::{Engine, Session};

fn run(src: &str, routine: &str) -> Result<Value, Signal> {
    al_testkit::run_in(src, "C", routine)
}

const PUB: &str = r#"
codeunit 50200 Pub
{
    [IntegrationEvent(false, false)]
    procedure OnWork(Input: Integer; var Total: Integer; var Log: Text) begin end;

    procedure Raise(Input: Integer; var Log: Text): Integer
    var Total: Integer;
    begin
        Total := 100;
        OnWork(Input, Total, Log);
        exit(Total);
    end;
}
"#;

// codeunits/TestEventContracts.al:12 (var parameters are modifiable and visible to the caller),
// codeunit/TestCodeunitEventSubscriberMutation / TestTableEventByRefMutation.al:23.
#[test]
fn a_static_subscriber_runs_and_its_var_parameters_write_back() {
    let src = format!(
        "{PUB}
codeunit 50201 Sub
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnWork', '', false, false)]
    local procedure H(Input: Integer; var Total: Integer; var Log: Text)
    begin
        Total += Input;
        Log += 'S;';
    end;
}}
codeunit 50100 C
{{
    procedure F(): Text
    var P: Codeunit Pub; Log: Text; T: Integer;
    begin
        T := P.Raise(7, Log);
        exit(Format(T) + '|' + Log);
    end;
}}"
    );
    assert_eq!(text(run(&src, "F")), "107|S;");
}

// codeunits/TestEventContracts.al:12 -- with no subscriber the publisher is a no-op.
#[test]
fn an_event_without_subscribers_does_nothing() {
    let src = format!(
        "{PUB}
codeunit 50100 C
{{
    procedure F(): Text
    var P: Codeunit Pub; Log: Text; T: Integer;
    begin
        T := P.Raise(7, Log);
        exit(Format(T) + '|' + Log);
    end;
}}"
    );
    assert_eq!(text(run(&src, "F")), "100|");
}

// corpus:"Test Integration Event Fanout"/IntegrationEvent_Fanout_MultipleSubscribers_AllReceiveSinglePublish -- every subscriber receives each publish.
// Order among subscribers is not pinned, so the effects below commute.
#[test]
fn every_subscriber_runs_once_per_publish() {
    let src = format!(
        "{PUB}
codeunit 50201 SubA
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnWork', '', false, false)]
    local procedure H(Input: Integer; var Total: Integer) begin Total += 1000; end;
}}
codeunit 50202 SubB
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'onwork', '', false, false)]
    local procedure H(var Total: Integer) begin Total += 1; end;
}}
codeunit 50100 C
{{
    procedure F(): Integer
    var P: Codeunit Pub; Log: Text;
    begin
        P.Raise(1, Log);
        exit(P.Raise(1, Log));
    end;
}}"
    );
    // A subscriber may declare any subset of the publisher's parameters (SenderPosition.al:5).
    assert_eq!(int(run(&src, "F")), 1101);
}

// corpus:"Test Event Underscore Name"/UnderscoredEvent_SubscriberError_Propagates
#[test]
fn a_subscriber_error_reaches_the_publishers_caller() {
    let src = format!(
        "{PUB}
codeunit 50201 Sub
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnWork', '', false, false)]
    local procedure H(Input: Integer) begin Error('Strict subscriber rejected %1', Input); end;
}}
codeunit 50100 C
{{
    procedure F()
    var P: Codeunit Pub; Log: Text;
    begin
        P.Raise(5, Log);
    end;
}}"
    );
    assert_eq!(error_message(run(&src, "F")), "Strict subscriber rejected 5");
}

// corpus:"Test Event Underscore Name"/UnderscoredEvent_RaisedFromSubscriber_ReachesItsSubscriber
#[test]
fn a_subscriber_may_raise_another_event() {
    let src = r#"
codeunit 50200 Pub
{
    [IntegrationEvent(false, false)] procedure OnOuter(var Log: Text) begin end;
    [IntegrationEvent(false, false)] procedure OnInner(var Log: Text) begin end;
    procedure Go(var Log: Text) begin OnOuter(Log); end;
    procedure GoInner(var Log: Text) begin OnInner(Log); end;
}
codeunit 50201 Sub
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnOuter', '', false, false)]
    local procedure Outer(var Log: Text) var P: Codeunit Pub; begin Log += 'Outer;'; P.GoInner(Log); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnInner', '', false, false)]
    local procedure Inner(var Log: Text) begin Log += 'Inner;'; end;
}
codeunit 50100 C
{
    procedure F(): Text var P: Codeunit Pub; Log: Text; begin P.Go(Log); exit(Log); end;
}"#;
    assert_eq!(text(run(src, "F")), "Outer;Inner;");
}

// Quoted event names: corpus:"Test Event Quoted Name".
#[test]
fn quoted_event_and_procedure_names_match() {
    let src = r#"
codeunit 50200 Pub
{
    [IntegrationEvent(false, false)] local procedure "On-Check.Value (Qty) & Amt"(var Log: Text) begin end;
    procedure Go(var Log: Text) begin "On-Check.Value (Qty) & Amt"(Log); end;
}
codeunit 50201 Sub
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'On-Check.Value (Qty) & Amt', '', false, false)]
    local procedure H(var Log: Text) begin Log += 'Q;'; end;
}
codeunit 50100 C
{
    procedure F(): Text var P: Codeunit Pub; Log: Text; begin P.Go(Log); exit(Log); end;
}"#;
    assert_eq!(text(run(src, "F")), "Q;");
}

const SENDER: &str = r#"
codeunit 50200 Pub
{
    var Marker: Text;
    procedure Seed(): Integer begin exit(100); end;
    procedure SetMarker(M: Text) begin Marker := M; end;
    procedure GetMarker(): Text begin exit(Marker); end;
    [IntegrationEvent(true, false)] local procedure OnFirst(var Value: Integer; Tag: Text) begin end;
    [IntegrationEvent(true, false)] local procedure OnMiddle(var Value: Integer; Tag: Text) begin end;
    [IntegrationEvent(true, false)] local procedure OnLastOmit(var Value: Integer; Tag: Text) begin end;
    procedure Go(Which: Integer; Tag: Text) Value: Integer
    begin
        Value := 10;
        case Which of
            1: OnFirst(Value, Tag);
            2: OnMiddle(Value, Tag);
            3: OnLastOmit(Value, Tag);
        end;
    end;
}
codeunit 50201 Sub
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnFirst', '', false, false)]
    local procedure F1(var Sender: Codeunit Pub; var Value: Integer; Tag: Text) begin Value += Sender.Seed(); Sender.SetMarker(Tag); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnMiddle', '', false, false)]
    local procedure F2(var Value: Integer; var Sender: Codeunit Pub; Tag: Text) begin Value += Sender.Seed(); Sender.SetMarker(Tag); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnLastOmit', '', false, false)]
    local procedure F3(var Value: Integer; var Sender: Codeunit Pub) begin Value += Sender.Seed(); Sender.SetMarker('omitted'); end;
}
codeunit 50100 C
{
    procedure F(Which: Integer): Text
    var P: Codeunit Pub; V: Integer;
    begin
        V := P.Go(Which, 'T');
        exit(Format(V) + P.GetMarker());
    end;
    procedure F1(): Text begin exit(F(1)); end;
    procedure F2(): Text begin exit(F(2)); end;
    procedure F3(): Text begin exit(F(3)); end;
}"#;

// corpus:"Test Codeunit Evt SenderPos": the sender binds wherever it is declared,
// even when a trailing publisher parameter is omitted, and is the publishing instance.
#[test]
fn include_sender_binds_the_publisher_instance_at_any_position() {
    assert_eq!(text(run(SENDER, "F1")), "110T");
    assert_eq!(text(run(SENDER, "F2")), "110T");
    assert_eq!(text(run(SENDER, "F3")), "110omitted");
}

const ISO: &str = r#"
table 50300 Row { fields { field(1; "No."; Integer) { } field(2; Source; Text[30]) { } } keys { key(PK; "No.") { } } }
codeunit 50200 Pub
{
    [IntegrationEvent(false, false, true)] local procedure OnIsolated() begin end;
    [IntegrationEvent(false, false)] local procedure OnShared() begin end;
    procedure RaiseIsolated() begin OnIsolated(); end;
    procedure RaiseShared() begin OnShared(); end;
}
codeunit 50201 Subs
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnIsolated', '', false, false)]
    local procedure FailsAfterWriting() var R: Record Row; begin R."No." := 1; R.Insert(); Error('ISO-SUBSCRIBER-FAILED'); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnIsolated', '', false, false)]
    local procedure Writes() var R: Record Row; begin R."No." := 2; R.Insert(); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnShared', '', false, false)]
    local procedure SharedFails() var R: Record Row; begin R."No." := 3; R.Insert(); Error('SHARED-SUBSCRIBER-FAILED'); end;
}
codeunit 50100 C
{
    procedure Clean() var R: Record Row; begin R.DeleteAll(); Commit(); end;
    procedure NoPendingWrite(): Text
    var P: Codeunit Pub; R: Record Row;
    begin
        Clean();
        P.RaiseIsolated();
        exit(Format(R.Get(1)) + Format(R.Get(2)) + Format(R.Count()));
    end;
    procedure PendingWrite(): Text
    var P: Codeunit Pub; R: Record Row;
    begin
        Clean();
        R."No." := 10; R.Insert();
        asserterror P.RaiseIsolated();
        exit(GetLastErrorText());
    end;
    procedure Shared(): Text
    var P: Codeunit Pub;
    begin
        Clean();
        asserterror P.RaiseShared();
        exit(GetLastErrorText());
    end;
}"#;

// corpus:"Test Isolated Event Sub Error": with nothing pending, an isolated subscriber's
// error is swallowed and its writes are rolled back, the other subscribers still run and
// keep theirs.
#[test]
fn an_isolated_subscriber_error_is_swallowed_and_only_its_writes_are_rolled_back() {
    assert_eq!(text(run(ISO, "NoPendingWrite")), "NoYes1");
}

// IsolatedEvent_WithCallerWritePending_SubscriberErrorPropagates, and SharedEvent_... (control).
#[test]
fn with_a_write_pending_or_without_isolation_the_subscriber_error_propagates() {
    assert_eq!(text(run(ISO, "PendingWrite")), "ISO-SUBSCRIBER-FAILED");
    assert_eq!(text(run(ISO, "Shared")), "SHARED-SUBSCRIBER-FAILED");
}

const MANUAL: &str = r#"
codeunit 50200 Pub
{
    [IntegrationEvent(false, false)] procedure OnBefore(EntryNo: Integer; var Handled: Boolean) begin end;
    procedure Fire(EntryNo: Integer): Boolean var Handled: Boolean; begin OnBefore(EntryNo, Handled); exit(Handled); end;
}
codeunit 50201 Manual
{
    EventSubscriberInstance = Manual;
    var FireCount: Integer; LastEntryNo: Integer;
    procedure Count(): Integer begin exit(FireCount); end;
    procedure Last(): Integer begin exit(LastEntryNo); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnBefore', '', false, false)]
    local procedure H(EntryNo: Integer; var Handled: Boolean) begin FireCount += 1; LastEntryNo := EntryNo; Handled := true; end;
}
codeunit 50202 StaticSub
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnBefore', '', false, false)]
    local procedure H(EntryNo: Integer) begin end;
}
codeunit 50100 C
{
    var Leaked: Codeunit Manual;
    procedure Unbound(): Boolean var P: Codeunit Pub; M: Codeunit Manual; begin exit(P.Fire(1) or (M.Count() <> 0)); end;
    procedure Bound(): Text
    var P: Codeunit Pub; M: Codeunit Manual; B: Boolean; H: Boolean;
    begin
        B := BindSubscription(M);
        H := P.Fire(2);
        exit(Format(B) + Format(H) + Format(M.Count()) + Format(M.Last()));
    end;
    procedure Unbind(): Text
    var P: Codeunit Pub; M: Codeunit Manual; U: Boolean; H: Boolean;
    begin
        BindSubscription(M);
        P.Fire(3);
        U := UnbindSubscription(M);
        H := P.Fire(4);
        exit(Format(U) + Format(H) + Format(M.Count()) + Format(M.Last()));
    end;
    procedure TwiceExpression(): Text
    var M: Codeunit Manual; A: Boolean; B: Boolean;
    begin
        A := BindSubscription(M);
        B := BindSubscription(M);
        exit(Format(A) + Format(B));
    end;
    procedure TwiceStatement() var M: Codeunit Manual; begin BindSubscription(M); BindSubscription(M); end;
    procedure BindStatic(): Boolean var S: Codeunit StaticSub; begin exit(BindSubscription(S)); end;
    procedure UnbindNeverBound(): Boolean var M: Codeunit Manual; begin exit(UnbindSubscription(M)); end;
    procedure TwoInstances(): Text
    var P: Codeunit Pub; M1: Codeunit Manual; M2: Codeunit Manual;
    begin
        BindSubscription(M1);
        BindSubscription(M2);
        P.Fire(5);
        exit(Format(M1.Count()) + Format(M2.Count()));
    end;
    procedure BindAndForgetLocal() var M: Codeunit Manual; begin BindSubscription(M); end;
    procedure FiresAfterLocalWasDropped(): Boolean var P: Codeunit Pub; begin BindAndForgetLocal(); exit(P.Fire(6)); end;
    procedure BindGlobalForget() begin BindSubscription(Leaked); end;
    procedure FiresWhileGlobalHoldsIt(): Boolean var P: Codeunit Pub; begin BindGlobalForget(); exit(P.Fire(7)); end;
    procedure PassedByValue(): Text
    var P: Codeunit Pub; M: Codeunit Manual;
    begin
        BindSubscription(M);
        exit(Format(ReadCount(M)) + Format(P.Fire(8)) + Format(ReadCount(M)));
    end;
    local procedure ReadCount(M: Codeunit Manual): Integer begin exit(M.Count()); end;
    procedure BindInCalleeLocalCopiedToCaller(): Text
    var P: Codeunit Pub; M: Codeunit Manual;
    begin
        BindAndGive(M);
        exit(Format(P.Fire(9)) + Format(M.Count()));
    end;
    local procedure BindAndGive(var Out: Codeunit Manual) var L: Codeunit Manual; begin BindSubscription(L); Out := L; end;
    procedure TwoLocalsSharingOneInstance(): Boolean var P: Codeunit Pub; begin BindShared(); exit(P.Fire(10)); end;
    local procedure BindShared() var A: Codeunit Manual; B: Codeunit Manual; begin B := A; BindSubscription(A); end;
}"#;

// corpus:"Test Event Manual Binding" Contract 1.
#[test]
fn an_unbound_manual_subscriber_never_fires() {
    assert!(!boolean(run(MANUAL, "Unbound")));
}

// Contracts 2 and 3: fires on the bound instance, with its state, until unbound.
#[test]
fn a_bound_manual_subscriber_fires_on_the_bound_instance_until_unbound() {
    assert_eq!(text(run(MANUAL, "Bound")), "YesYes12");
    assert_eq!(text(run(MANUAL, "Unbind")), "YesNo13");
}

// Contract 4 (Boolean form returns false) and Contract 8 (statement form raises).
#[test]
fn binding_the_same_instance_twice_is_false_as_a_value_and_an_error_as_a_statement() {
    assert_eq!(text(run(MANUAL, "TwiceExpression")), "YesNo");
    let m = error_message(run(MANUAL, "TwiceStatement"));
    assert!(m.contains("already been bound"), "{m}");
}

// Contract 5 and 6.
#[test]
fn binding_a_static_subscriber_is_false_and_unbinding_a_never_bound_manual_one_is_true() {
    assert!(!boolean(run(MANUAL, "BindStatic")));
    assert!(boolean(run(MANUAL, "UnbindNeverBound")));
}

// Contract 7: every bound instance fires once.
#[test]
fn each_bound_instance_of_a_manual_subscriber_fires_once() {
    assert_eq!(text(run(MANUAL, "TwoInstances")), "11");
}

// Contract 10 and corpus:"Test Manual Bind By Value": a binding ends with the last
// reference to the instance; a global variable keeps it.
#[test]
fn a_binding_ends_when_the_last_reference_to_the_instance_is_gone() {
    assert!(!boolean(run(MANUAL, "FiresAfterLocalWasDropped")));
    assert!(boolean(run(MANUAL, "FiresWhileGlobalHoldsIt")));
    assert_eq!(text(run(MANUAL, "PassedByValue")), "0Yes1");
    assert_eq!(text(run(MANUAL, "BindInCalleeLocalCopiedToCaller")), "Yes1");
    assert!(!boolean(run(MANUAL, "TwoLocalsSharingOneInstance")));
}

// corpus:"Test Manual Bind By Value"/SingleInstanceLocalBoundInCallee_StillFiresAfterReturn
#[test]
fn a_single_instance_manual_subscriber_stays_bound_and_unbinds_through_any_variable() {
    let src = r#"
codeunit 50200 Pub
{
    [IntegrationEvent(false, false)] procedure OnBefore(var Handled: Boolean) begin end;
    procedure Fire(): Boolean var Handled: Boolean; begin OnBefore(Handled); exit(Handled); end;
}
codeunit 50201 Single
{
    SingleInstance = true;
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnBefore', '', false, false)]
    local procedure H(var Handled: Boolean) begin Handled := true; end;
}
codeunit 50100 C
{
    procedure F(): Text
    var P: Codeunit Pub; S: Codeunit Single; First: Boolean;
    begin
        BindInCallee();
        First := P.Fire();
        UnbindSubscription(S);
        exit(Format(First) + Format(P.Fire()));
    end;
    local procedure BindInCallee() var L: Codeunit Single; begin BindSubscription(L); end;
}"#;
    assert_eq!(text(run(src, "F")), "YesNo");
}

// corpus:"Test Event Manual Binding" Contract 9: a binding made through a codeunit's global
// variable survives the procedure, and a second bind in the next procedure on the same
// instance is the "already bound" error.
#[test]
fn a_binding_through_a_global_variable_survives_into_the_next_procedure_of_the_instance() {
    let src = r#"
codeunit 50201 Manual
{
    EventSubscriberInstance = Manual;
}
codeunit 50100 C
{
    var Leaked: Codeunit Manual;
    procedure A(): Boolean begin exit(BindSubscription(Leaked)); end;
    procedure B() begin BindSubscription(Leaked); end;
}"#;
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), src.into())],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = |n: &str| l.program.objects[oi].routines.iter().position(|r| r.name == n).unwrap();
    let (a, b) = (ri("A"), ri("B"));
    let engine = Engine::new(l.program, blocked);
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    assert!(matches!(
        s.call(oi, a, inst.clone(), vec![]),
        Ok((Value::Boolean(true), _))
    ));
    let r = s.call(oi, b, inst, vec![]);
    assert!(
        matches!(&r, Err(Signal::Error(e)) if e.message.contains("already been bound")),
        "{r:?}"
    );
}

// ---- table events -------------------------------------------------------------------

const TABLE: &str = r#"
codeunit 50300 Trace
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin if Log <> '' then Log += ','; Log += S; end;
    procedure Get(): Text begin exit(Log); end;
    procedure Clear() begin Log := ''; end;
}
table 50301 ET
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Watched; Text[30]) { trigger OnValidate() var T: Codeunit Trace; begin T.Add('OnValidate'); end; }
        field(4; Other; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
    trigger OnInsert() var T: Codeunit Trace; begin T.Add('OnInsert'); end;
    trigger OnModify() var T: Codeunit Trace; begin T.Add('OnModify'); end;
    trigger OnDelete() var T: Codeunit Trace; begin T.Add('OnDelete'); end;
    trigger OnRename() var T: Codeunit Trace; begin T.Add('OnRename'); end;
}
table 50302 Quiet
{
    fields { field(1; "No."; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { } }
}
codeunit 50310 Subs
{
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeInsertEvent', '', false, false)]
    local procedure BI(var Rec: Record ET; RunTrigger: Boolean) var T: Codeunit Trace; begin T.Add('BI' + Format(RunTrigger)); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterInsertEvent', '', false, false)]
    local procedure AI(var Rec: Record ET; RunTrigger: Boolean) var T: Codeunit Trace; begin T.Add('AI' + Format(Rec."No.")); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeModifyEvent', '', false, false)]
    local procedure BM(var Rec: Record ET; var xRec: Record ET; RunTrigger: Boolean) var T: Codeunit Trace; begin T.Add('BM' + xRec.Name + '>' + Rec.Name); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterModifyEvent', '', false, false)]
    local procedure AM(var Rec: Record ET; var xRec: Record ET; RunTrigger: Boolean) var T: Codeunit Trace; begin T.Add('AM' + xRec.Name + '>' + Rec.Name); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BD(var Rec: Record ET; RunTrigger: Boolean) var T: Codeunit Trace; begin T.Add('BD' + Format(Rec."No.")); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterDeleteEvent', '', false, false)]
    local procedure AD(var Rec: Record ET; RunTrigger: Boolean) var T: Codeunit Trace; begin T.Add('AD' + Format(Rec."No.")); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeRenameEvent', '', false, false)]
    local procedure BR(var Rec: Record ET; var xRec: Record ET; RunTrigger: Boolean) var T: Codeunit Trace; begin T.Add('BR' + Format(xRec."No.") + '>' + Format(Rec."No.")); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterRenameEvent', '', false, false)]
    local procedure AR(var Rec: Record ET; var xRec: Record ET; RunTrigger: Boolean) var T: Codeunit Trace; begin T.Add('AR' + Format(xRec."No.") + '>' + Format(Rec."No.")); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeValidateEvent', 'Watched', false, false)]
    local procedure BV(var Rec: Record ET; var xRec: Record ET; CurrFieldNo: Integer) var T: Codeunit Trace; begin T.Add('BV' + xRec.Watched + '>' + Rec.Watched); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterValidateEvent', 'Watched', false, false)]
    local procedure AV(var Rec: Record ET; var xRec: Record ET; CurrFieldNo: Integer) var T: Codeunit Trace; begin T.Add('AV'); end;
}
"#;

fn trace(body: &str) -> Result<Value, Signal> {
    let src = format!(
        "{TABLE}
codeunit 50100 C
{{
    procedure F(): Text
    var R: Record ET; T: Codeunit Trace;
    begin
        {body}
        exit(T.Get());
    end;
}}"
    );
    run(&src, "F")
}

// corpus:"Test Trigger Dispatch Order"/TriggerOrder_Insert_RecordPipeline_IsStable -- the
// Before event, then OnInsert, then the After event; corpus:"Test Table Event Dispatch"/TableEvent_OnAfterInsert_Subscriber_Fires.
#[test]
fn insert_raises_the_before_event_then_the_trigger_then_the_after_event() {
    assert_eq!(text(trace("R.\"No.\" := 1; R.Insert(true);")), "BIYes,OnInsert,AI1");
}

// corpus:"Test Storage Write Routes"/StorageWrite_InsertFalse_RunsNoTrigger_ButStillWritesKeyAndStamps
// -- Insert(false) runs no trigger, but the event subscribers still run.
#[test]
fn table_events_fire_even_when_the_trigger_does_not_run() {
    assert_eq!(text(trace("R.\"No.\" := 1; R.Insert(false);")), "BINo,AI1");
}

// TriggerOrder_Modify_RecordPipeline_IsStable and TableEvent_OnAfterModify_Subscriber_Fires:
// xRec equals Rec when code drives the Modify, in both events and the trigger (corpus
// corpus:"Probe Table Events"/ModifyRenameDelete_EventsAndTrigger,
// 'S.BeforeModify(run=Yes,rec=a2,x=a2)').
#[test]
fn modify_raises_before_trigger_after_with_xrec_equal_to_rec() {
    assert_eq!(
        text(trace(
            "R.\"No.\" := 1; R.Name := 'old'; R.Insert(false); T.Clear();
             R.Name := 'new'; R.Modify(true);"
        )),
        "BMnew>new,OnModify,AMnew>new"
    );
}

// TriggerOrder_Delete_RecordPipeline_IsStable
#[test]
fn delete_raises_before_trigger_after() {
    assert_eq!(
        text(trace("R.\"No.\" := 4; R.Insert(false); T.Clear(); R.Delete(true);")),
        "BD4,OnDelete,AD4"
    );
}

// TriggerOrder_Rename_RecordPipeline_IsStable and TableEvent_OnAfterRename_Subscriber_FiresWithOldAndNewKeys:
// Rec carries the new key and xRec the old one.
#[test]
fn rename_raises_before_trigger_after_with_old_and_new_keys() {
    assert_eq!(
        text(trace("R.\"No.\" := 5; R.Insert(false); T.Clear(); R.Rename(55);")),
        "BR5>55,OnRename,AR5>55"
    );
}

// TriggerOrder_Validate_FieldPipeline_IsStable (without the table-extension steps):
// OnBeforeValidateEvent, the field's OnValidate, OnAfterValidateEvent. Only the
// subscribed field raises it (corpus:"Test No Subscriber Events", per (table, event)).
#[test]
fn validate_raises_before_on_validate_after_for_the_subscribed_field_only() {
    assert_eq!(
        text(trace("R.Validate(Watched, 'v'); R.Validate(Other, 'o');")),
        "BV>v,OnValidate,AV"
    );
}

// corpus:"Test No Subscriber Events": a table nobody subscribes to raises nothing; with a
// subscriber on another event of the same table, an unsubscribed event raises nothing.
#[test]
fn unsubscribed_tables_raise_nothing() {
    let src = format!(
        "{TABLE}
codeunit 50100 C
{{
    procedure F(): Text
    var Q: Record Quiet; T: Codeunit Trace;
    begin
        Q.\"No.\" := 1; Q.Insert(true); Q.Name := 'x'; Q.Modify(true); Q.Delete(true);
        exit('ok' + T.Get());
    end;
}}"
    );
    assert_eq!(text(run(&src, "F")), "ok");
}

// corpus:"Test Event ByRef Mut": a Before subscriber's change to Rec is stored;
// an After subscriber's change is visible to the caller's variable but not stored.
#[test]
fn rec_is_passed_by_reference_to_table_event_subscribers() {
    let src = r#"
table 50301 ET
{
    fields { field(1; "No."; Integer) { } field(2; Name; Text[30]) { } field(3; Note; Text[30]) { } }
    keys { key(PK; "No.") { } }
}
codeunit 50310 Subs
{
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeInsertEvent', '', false, false)]
    local procedure BI(var Rec: Record ET) begin Rec.Name := 'before'; end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterInsertEvent', '', false, false)]
    local procedure AI(var Rec: Record ET) begin Rec.Note := 'after'; end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeModifyEvent', '', false, false)]
    local procedure BM(var Rec: Record ET; var xRec: Record ET) begin xRec.Note := 'xrec-mutated'; end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterModifyEvent', '', false, false)]
    local procedure AM(var Rec: Record ET; var xRec: Record ET) begin Rec.Note := xRec.Note; end;
}
codeunit 50100 C
{
    procedure F(): Text
    var R: Record ET; S: Record ET;
    begin
        R."No." := 1; R.Insert(true);
        S.Get(1);
        if (R.Note <> 'after') or (S.Note <> '') then exit('after-not-by-ref');
        R.Modify(true);
        exit(S.Name + '|' + R.Note);
    end;
}"#;
    // After Insert: the caller's R carries the After subscriber's Note, the stored row does not;
    // the xRec the Before-Modify subscriber mutated is the one the After-Modify subscriber sees.
    assert_eq!(text(run(src, "F")), "before|xrec-mutated");
}

// corpus:"Test Tbl Evt Async Sub Error": an error in a Before subscriber refuses the write.
#[test]
fn an_error_in_a_before_event_subscriber_refuses_the_write() {
    let src = r#"
table 50301 ET
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { } }
}
codeunit 50310 Subs
{
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeInsertEvent', '', false, false)]
    local procedure BI(var Rec: Record ET) begin Error('refused %1', Rec."No."); end;
}
codeunit 50100 C
{
    procedure F(): Text
    var R: Record ET; Msg: Text;
    begin
        R."No." := 3;
        asserterror R.Insert(true);
        Msg := GetLastErrorText();
        exit(Msg + '|' + Format(R.Count()));
    end;
}"#;
    assert_eq!(text(run(src, "F")), "refused 3|0");
}

// corpus:"Test Trigger Contracts"/DeleteAll_WithTrigger_FiresForEachFilteredRecord -- DeleteAll(true)
// is one Delete(true) per matching row; that the events fire per row too is
// docs/probes-needed.md. Only the filtered rows go.
#[test]
fn delete_all_true_deletes_row_by_row_with_trigger_and_events() {
    assert_eq!(
        text(trace(
            "R.\"No.\" := 1; R.Insert(false); R.\"No.\" := 2; R.Insert(false); R.\"No.\" := 3; R.Insert(false);
             T.Clear(); R.SetRange(\"No.\", 1, 2); R.DeleteAll(true);
             R.Reset(); T.Add(Format(R.Count()));"
        )),
        "BD1,OnDelete,AD1,BD2,OnDelete,AD2,1"
    );
}

// DeleteAll(false) raises no trigger, but the delete events fire per row (real BC 27.5, probe
// codeunit 68212, corpus:"Probe Table Ext Trigger Order"/Delete_And_DeleteAll_WithAndWithoutRunTrigger
// Delete_And_DeleteAll_WithAndWithoutRunTrigger). A table without delete subscribers just deletes.
#[test]
fn delete_all_false_raises_the_delete_events_per_row() {
    assert_eq!(text(trace("R.DeleteAll(false);")), "");
    assert_eq!(
        text(trace("R.\"No.\" := 1; R.Insert(false); R.DeleteAll(false);")),
        "BINo,AI1,BD1,AD1"
    );
    let src = format!(
        "{TABLE}
codeunit 50100 C
{{
    procedure F(): Integer
    var Q: Record Quiet;
    begin
        Q.\"No.\" := 1; Q.Insert(false); Q.DeleteAll(false);
        exit(Q.Count());
    end;
}}"
    );
    assert_eq!(int(run(&src, "F")), 0);
}

// Temporary records raise the table events and run the triggers (corpus
// corpus:"Probe Table Events"/TemporaryRecord_RaisesTheEventsAndRunsTheTriggers).
#[test]
fn table_events_on_temporary_records_fire() {
    assert_eq!(
        text(trace_with(
            "T2: Record ET temporary;",
            "T2.\"No.\" := 1; T2.Insert(true);"
        )),
        "BIYes,OnInsert,AI1"
    );
}

fn trace_with(vars: &str, body: &str) -> Result<Value, Signal> {
    let src = format!(
        "{TABLE}
codeunit 50100 C
{{
    procedure F(): Text
    var R: Record ET; T: Codeunit Trace; {vars}
    begin
        {body}
        exit(T.Get());
    end;
}}"
    );
    run(&src, "F")
}

// corpus:"Test Table Event Manual Bind" Contracts 1-3 on a table event: a Manual subscriber
// to a table event fires only while bound, on the bound instance.
#[test]
fn a_manual_subscriber_to_a_table_event_fires_only_while_bound() {
    let src = r#"
table 50301 ET
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { } }
}
codeunit 50310 ManualSub
{
    EventSubscriberInstance = Manual;
    var Fired: Integer; LastNo: Integer;
    procedure Count(): Integer begin exit(Fired); end;
    procedure Last(): Integer begin exit(LastNo); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterInsertEvent', '', false, false)]
    local procedure AI(var Rec: Record ET; RunTrigger: Boolean) begin Fired += 1; LastNo := Rec."No."; end;
}
codeunit 50100 C
{
    procedure F(): Text
    var R: Record ET; M: Codeunit ManualSub; Before: Integer;
    begin
        R."No." := 1; R.Insert(true);
        Before := M.Count();
        BindSubscription(M);
        R."No." := 2; R.Insert(true);
        UnbindSubscription(M);
        R."No." := 3; R.Insert(true);
        exit(Format(Before) + '|' + Format(M.Count()) + '|' + Format(M.Last()));
    end;
}"#;
    assert_eq!(text(run(src, "F")), "0|1|2");
}

/// A table `Watched` with an OnInsert/OnModify/OnDelete/OnRename trigger that logs, a `Log`
/// table, and subscribers to the platform codeunit `Global Triggers` (2000000002, System.app:
/// all events are body-less business events the runtime raises itself) that log too.
/// `mask` is what `GetGlobalTableTriggerMask` answers for Watched; `db` whether
/// `GetDatabaseTableTriggerSetup` enables the four database triggers.
fn global_triggers_src(mask: i32, db: bool, extra: &str) -> String {
    format!(
        r#"
table 50301 Watched
{{
    fields {{ field(1; "No."; Integer) {{ }} field(2; V; Integer) {{ }} }}
    keys {{ key(PK; "No.") {{ }} }}
    trigger OnInsert() begin Logger.Add('ONINSERT'); end;
    trigger OnModify() begin Logger.Add('ONMODIFY'); end;
    trigger OnDelete() begin Logger.Add('ONDELETE'); end;
    trigger OnRename() begin Logger.Add('ONRENAME'); end;
    var Logger: Codeunit Logger;
}}
table 50302 Free
{{
    fields {{ field(1; "No."; Integer) {{ }} }}
    keys {{ key(PK; "No.") {{ }} }}
}}
codeunit 50309 Logger
{{
    SingleInstance = true;
    var Text: Text;
    procedure Add(What: Text) begin if Text <> '' then Text += ','; Text += What; end;
    procedure Get(): Text begin exit(Text); end;
    procedure Clear() begin Text := ''; end;
}}
codeunit 50310 GT
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure Mask(TableId: Integer; var TableTriggerMask: Integer)
    begin
        if TableId <> Database::Watched then exit;
        TableTriggerMask := {mask};
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::Watched then exit;
        OnDatabaseInsert := {db};
        OnDatabaseModify := {db};
        OnDatabaseDelete := {db};
        OnDatabaseRename := {db};
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnGlobalInsert', '', false, false)]
    local procedure GI(RecRef: RecordRef) var L: Codeunit Logger; begin if RecRef.Number = Database::Watched then L.Add('ONGLOBALINSERT'); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnGlobalModify', '', false, false)]
    local procedure GM(RecRef: RecordRef; xRecRef: RecordRef) var L: Codeunit Logger; begin if RecRef.Number = Database::Watched then L.Add('ONGLOBALMODIFY'); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnGlobalDelete', '', false, false)]
    local procedure GD(RecRef: RecordRef) var L: Codeunit Logger; begin if RecRef.Number = Database::Watched then L.Add('ONGLOBALDELETE'); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnGlobalRename', '', false, false)]
    local procedure GR(RecRef: RecordRef; xRecRef: RecordRef) var L: Codeunit Logger; begin if RecRef.Number = Database::Watched then L.Add('ONGLOBALRENAME:' + Format(xRecRef.Field(1).Value) + '>' + Format(RecRef.Field(1).Value)); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure DI(RecRef: RecordRef) var L: Codeunit Logger; begin if RecRef.Number = Database::Watched then L.Add('ONDATABASEINSERT:' + Format(RecRef.Field(1).Value)); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure DM(RecRef: RecordRef) var L: Codeunit Logger; begin if RecRef.Number = Database::Watched then L.Add('ONDATABASEMODIFY:' + Format(RecRef.Field(2).Value)); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure DD(RecRef: RecordRef) var L: Codeunit Logger; begin if RecRef.Number = Database::Watched then L.Add('ONDATABASEDELETE'); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseRename', '', false, false)]
    local procedure DR(RecRef: RecordRef; xRecRef: RecordRef) var L: Codeunit Logger; begin if RecRef.Number = Database::Watched then L.Add('ONDATABASERENAME:' + Format(xRecRef.Field(1).Value) + '>' + Format(RecRef.Field(1).Value)); end;

    [EventSubscriber(ObjectType::Table, Database::Watched, 'OnBeforeInsertEvent', '', false, false)]
    local procedure BI() var L: Codeunit Logger; begin L.Add('BEFOREINSERT'); end;
    [EventSubscriber(ObjectType::Table, Database::Watched, 'OnAfterInsertEvent', '', false, false)]
    local procedure AI() var L: Codeunit Logger; begin L.Add('AFTERINSERT'); end;
    [EventSubscriber(ObjectType::Table, Database::Watched, 'OnBeforeRenameEvent', '', false, false)]
    local procedure BR() var L: Codeunit Logger; begin L.Add('BEFORERENAME'); end;
    [EventSubscriber(ObjectType::Table, Database::Watched, 'OnAfterRenameEvent', '', false, false)]
    local procedure AR() var L: Codeunit Logger; begin L.Add('AFTERRENAME'); end;
}}
codeunit 50100 C
{{
{extra}
}}"#
    )
}

// record/TestTriggerDispatchOrder.al:TriggerOrder_Insert_RecordPipeline_IsStable (:44-58), _Modify_
// (:60-80), _Delete_ (:82-100): the database trigger comes after the table's own trigger and before
// the After event; the subscriber sees the record (RecRef.Number, its fields).
#[test]
fn database_triggers_run_between_the_table_trigger_and_the_after_event() {
    let src = global_triggers_src(
        0,
        true,
        r#"procedure Insert(): Text var R: Record Watched; L: Codeunit Logger; begin L.Clear(); R."No." := 1; R.V := 5; R.Insert(true); exit(L.Get()); end;
    procedure Modify(): Text var R: Record Watched; L: Codeunit Logger; begin R.Get(1); L.Clear(); R.V := 7; R.Modify(true); exit(L.Get()); end;
    procedure Delete(): Text var R: Record Watched; L: Codeunit Logger; begin R.Get(1); L.Clear(); R.Delete(true); exit(L.Get()); end;
    procedure All(): Text var R: Record Watched; L: Codeunit Logger; begin R."No." := 1; R.Insert(true); L.Clear(); R.V := 7; R.Modify(true); R.Delete(true); exit(L.Get()); end;"#,
    );
    assert_eq!(
        text(run(&src, "Insert")),
        "BEFOREINSERT,ONINSERT,ONDATABASEINSERT:1,AFTERINSERT"
    );
    assert_eq!(
        text(run(&src, "All")),
        "ONMODIFY,ONDATABASEMODIFY:7,ONDELETE,ONDATABASEDELETE"
    );
}

// record/TestTriggerDispatchOrder.al:TriggerOrder_Rename_RecordPipeline_IsStable (:102-123): the
// global rename event comes before the database one, both after the table's OnRename and before the
// After event. xRecRef holds the old key.
#[test]
fn rename_raises_the_global_event_then_the_database_event() {
    let src = global_triggers_src(
        15,
        true,
        r#"procedure Rename(): Text var R: Record Watched; L: Codeunit Logger; begin R."No." := 105; R.Insert(false); L.Clear(); R.Rename(205); exit(L.Get()); end;"#,
    );
    assert_eq!(
        text(run(&src, "Rename")),
        "BEFORERENAME,ONRENAME,ONGLOBALRENAME:105>205,ONDATABASERENAME:105>205,AFTERRENAME"
    );
}

// record/TestTriggerDispatchOrder.al:TriggerOrder_GlobalTriggerDispatch_MatchesObservedRuntime
// (:125-165): even with every global bit set, Insert, Modify and Delete do not publish
// OnGlobalInsert, OnGlobalModify or OnGlobalDelete (BC 27.5 and 28.1); only Rename publishes
// OnGlobalRename.
#[test]
fn only_rename_raises_a_global_event() {
    let src = global_triggers_src(
        15,
        true,
        r#"procedure All(): Text var R: Record Watched; L: Codeunit Logger; begin R."No." := 1; R.Insert(true); R.V := 7; R.Modify(true); R.Delete(true); exit(L.Get()); end;"#,
    );
    let log = text(run(&src, "All"));
    assert!(!log.contains("ONGLOBAL"), "{log}");
    assert!(log.contains("ONDATABASEINSERT") && log.contains("ONDATABASEMODIFY") && log.contains("ONDATABASEDELETE"));
}

// record/TestTriggerDispatchOrder.al:TriggerOrder_GlobalTriggerDispatch_...: "OnDatabaseInsert when
// database triggers are enabled" -- by GetDatabaseTableTriggerSetup, per table. Without it no
// database event is raised, and a table the setup does not name is not affected.
#[test]
fn database_events_follow_the_setup_event_per_table() {
    let src = global_triggers_src(
        0,
        false,
        r#"procedure Off(): Text var R: Record Watched; L: Codeunit Logger; begin R."No." := 1; R.Insert(true); exit(L.Get()); end;
    procedure Other(): Integer var R: Record Free; begin R."No." := 1; R.Insert(true); exit(R.Count()); end;"#,
    );
    assert_eq!(text(run(&src, "Off")), "BEFOREINSERT,ONINSERT,AFTERINSERT");
    assert_eq!(int(run(&src, "Other")), 1);
}

// corpus:"LT Y79 Install Unrelated" (test session, Y79_TestSession_Table61370/61371/61377/61378
// via Verdicts, corpus:"LT Y79 Install Unrelated"/Clean, corpus:"LT Y79 Install Unrelated"/Verdicts): a mask of 16, 32, 64 or 128 raises no global event, and the database events follow the setup.
#[test]
fn mask_bits_above_the_four_low_ones_raise_no_global_event() {
    for mask in [16, 32, 64, 128] {
        let src = global_triggers_src(
            mask,
            true,
            r#"procedure Rename(): Text var R: Record Watched; L: Codeunit Logger; begin R."No." := 105; R.Insert(false); L.Clear(); R.Rename(205); exit(L.Get()); end;"#,
        );
        assert_eq!(
            text(run(&src, "Rename")),
            "BEFORERENAME,ONRENAME,ONDATABASERENAME:105>205,AFTERRENAME",
            "mask {mask}"
        );
    }
}

// A write that touches no row (DeleteAll on an empty table) raises nothing, as before.
#[test]
fn deleteall_with_nothing_to_delete_raises_no_global_trigger_event() {
    let src = global_triggers_src(
        15,
        true,
        r#"procedure Empty(): Text var R: Record Watched; L: Codeunit Logger; begin R.DeleteAll(false); exit(L.Get()); end;"#,
    );
    assert_eq!(text(run(&src, "Empty")), "");
}

// corpus:"Probe Environment Contracts"/TestLibrariesInstalled, corpus:"Probe Environment Contracts"/YesNo, corpus:"Probe Environment Contracts"/GlobalTriggers_PlainTable_FlagsAreSetOnlyBySubscribersOfTheOnAfterEvent, corpus:"Probe Environment Contracts"/GlobalTriggers_ChangeLogSetup_LogsOnlyTheKindsOfChangeTheTableIsSetUpFor, corpus:"Probe Environment Contracts"/GlobalTriggers_SubscriberSetsInsertFlag_RaisesOnDatabaseInsertForBothInsertForms (probe batch 3): the first write
// to a table, a DeleteAll that finds no row included, asks for the mask and then the setup, once per
// session; a subscriber that sets OnDatabaseInsert gets OnDatabaseInsert for Insert(true) and Insert(false).
fn setup_log_src(extra: &str) -> String {
    format!(
        r#"
table 50311 Own
{{
    fields {{ field(1; Id; Integer) {{ }} }}
    keys {{ key(PK; Id) {{ }} }}
}}
codeunit 50312 Log
{{
    SingleInstance = true;
    var Text: Text;
    procedure Add(What: Text) begin Text += What + ';'; end;
    procedure Take(): Text var R: Text; begin R := Text; Text := ''; exit(R); end;
}}
codeunit 50313 GT
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var L: Codeunit Log;
    begin
        if TableId <> Database::Own then exit;
        L.Add('Setup(' + Format(OnDatabaseInsert) + ')');
        OnDatabaseInsert := true;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure Mask(TableId: Integer; var TableTriggerMask: Integer)
    var L: Codeunit Log;
    begin
        if TableId <> Database::Own then exit;
        L.Add('Mask(' + Format(TableTriggerMask) + ')');
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure DI(RecRef: RecordRef)
    var L: Codeunit Log;
    begin
        if RecRef.Number = Database::Own then L.Add('OnDatabaseInsert');
    end;
}}
codeunit 50100 C
{{
{extra}
}}"#
    )
}

#[test]
fn the_first_write_even_a_deleteall_of_nothing_asks_the_mask_then_the_setup_once() {
    let src = setup_log_src(
        r#"procedure First(): Text var R: Record Own; L: Codeunit Log; begin R.DeleteAll(); exit(L.Take()); end;
    procedure Both(): Text var R: Record Own; L: Codeunit Log; begin R.DeleteAll(); L.Take(); R.Id := 1; R.Insert(true); R.Id := 2; R.Insert(false); exit(L.Take()); end;"#,
    );
    assert_eq!(text(run(&src, "First")), "Mask(0);Setup(No);");
    assert_eq!(text(run(&src, "Both")), "OnDatabaseInsert;OnDatabaseInsert;");
}

// corpus:"Test Manual TableEvent" and corpus:"Test Table IncludeSender Evt": an
// [IntegrationEvent] declared on a table is raised from the table's own code and reaches
// its subscribers, with Rec or as Sender.
#[test]
fn events_declared_on_a_table_reach_their_subscribers() {
    let src = r#"
table 50301 Pub
{
    fields { field(1; "No."; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { } }
    trigger OnDelete() begin OnAfterDeleteHook(Rec); end;
    procedure Discover() begin OnDiscover(); end;
    [IntegrationEvent(false, false)] local procedure OnAfterDeleteHook(var Rec: Record Pub) begin end;
    [IntegrationEvent(true, false)] local procedure OnDiscover() begin end;
}
tableextension 50302 PubExt extends Pub
{
    procedure RaiseExt(V: Integer) begin OnExt(V); end;
    [IntegrationEvent(false, false)] local procedure OnExt(V: Integer) begin end;
}
codeunit 50300 Trace
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin Log += S + ';'; end;
    procedure Get(): Text begin exit(Log); end;
}
codeunit 50310 Subs
{
    [EventSubscriber(ObjectType::Table, Database::Pub, 'OnAfterDeleteHook', '', false, false)]
    local procedure H(var Rec: Record Pub) var T: Codeunit Trace; begin T.Add('del' + Format(Rec."No.")); end;
    [EventSubscriber(ObjectType::Table, Database::Pub, 'OnDiscover', '', false, false)]
    local procedure D(var Sender: Record Pub) var T: Codeunit Trace; begin T.Add('sender' + Sender.Name); end;
    [EventSubscriber(ObjectType::Table, Database::Pub, 'OnExt', '', false, false)]
    local procedure E(V: Integer) var T: Codeunit Trace; begin T.Add('ext' + Format(V)); end;
}
codeunit 50100 C
{
    procedure F(): Text
    var R: Record Pub; T: Codeunit Trace;
    begin
        R."No." := 7; R.Name := 'N'; R.Insert(false);
        R.Delete(true);
        R.Discover();
        R.RaiseExt(5);
        exit(T.Get());
    end;
}"#;
    assert_eq!(text(run(src, "F")), "del7;senderN;ext5;");
}

// Regression guard (corpus 60150 TempTable_*, 60943 TempVar_*): a Manual subscriber nobody
// has bound does not listen, so it neither fires nor blocks writes to temporary records.
#[test]
fn an_unbound_manual_subscriber_does_not_block_temporary_records_or_duplicate_keys() {
    let src = r#"
table 50301 ET
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { } }
}
codeunit 50310 ManualSub
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterInsertEvent', '', false, false)]
    local procedure AI(var Rec: Record ET; RunTrigger: Boolean) begin end;
}
codeunit 50100 C
{
    procedure F(): Text
    var T: Record ET temporary; R: Record ET;
    begin
        T."No." := 1; T.Insert(true);
        R."No." := 1; R.Insert(true);
        Commit();
        asserterror begin R.Insert(true); R.Count(); end;
        exit(Format(T.Count()) + Format(R.Count()) + GetLastErrorText());
    end;
}"#;
    let r = text(run(src, "F"));
    assert!(r.starts_with("11") && r.contains("already exists"), "{r}");
}

// corpus:"Test Trigger Rollback"/OnValidate_Throws_FieldValueRolledBack -- when the field's
// OnValidate raises, the field is back at its old value.
#[test]
fn an_error_in_on_validate_puts_the_field_back() {
    let src = r#"
table 50301 ET
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Value; Integer) { trigger OnValidate() begin Error('validate refused %1', Value); end; }
    }
    keys { key(PK; "No.") { } }
}
codeunit 50100 C
{
    procedure F(): Text
    var R: Record ET;
    begin
        R.Value := 10;
        asserterror R.Validate(Value, 99);
        exit(GetLastErrorText() + '|' + Format(R.Value));
    end;
}"#;
    assert_eq!(text(run(src, "F")), "validate refused 99|10");
}

// ---- table extension triggers -------------------------------------------------------

const EXT: &str = r#"
codeunit 50300 Trace
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin if Log <> '' then Log += ','; Log += S; end;
    procedure Get(): Text begin exit(Log); end;
    procedure Clear() begin Log := ''; end;
}
table 50301 ET
{
    fields { field(1; "No."; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { } }
    trigger OnInsert() var T: Codeunit Trace; begin T.Add('BaseOnInsert'); end;
}
tableextension 50302 ETExt extends ET
{
    trigger OnBeforeInsert() var T: Codeunit Trace; begin T.Add('ExtBeforeInsert'); end;
    trigger OnAfterInsert() var T: Codeunit Trace; begin T.Add('ExtAfterInsert'); end;
    trigger OnBeforeModify() var T: Codeunit Trace; begin T.Add('ExtBeforeModify' + xRec.Name + '>' + Rec.Name); end;
    trigger OnAfterModify() var T: Codeunit Trace; begin T.Add('ExtAfterModify'); end;
    trigger OnBeforeDelete() var T: Codeunit Trace; begin T.Add('ExtBeforeDelete'); end;
    trigger OnAfterDelete() var T: Codeunit Trace; begin T.Add('ExtAfterDelete'); end;
    trigger OnBeforeRename() var T: Codeunit Trace; begin T.Add('ExtBeforeRename' + Format(xRec."No.") + '>' + Format(Rec."No.")); end;
    trigger OnAfterRename() var T: Codeunit Trace; begin T.Add('ExtAfterRename'); end;
}
codeunit 50310 Subs
{
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeInsertEvent', '', false, false)]
    local procedure BI(var Rec: Record ET) var T: Codeunit Trace; begin T.Add('EvBeforeInsert'); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterInsertEvent', '', false, false)]
    local procedure AI(var Rec: Record ET) var T: Codeunit Trace; begin T.Add('EvAfterInsert'); end;
}
"#;

fn ext_trace(body: &str) -> Result<Value, Signal> {
    let src = format!(
        "{EXT}
codeunit 50100 C
{{
    procedure F(): Text
    var R: Record ET; T: Codeunit Trace;
    begin
        {body}
        exit(T.Get());
    end;
}}"
    );
    run(&src, "F")
}

// corpus:"TXT Table Trigger Tests" and
// corpus:"Test Trigger Dispatch Order": the extension's OnBefore/OnAfter triggers bracket the
// base table's own trigger, inside the Before and After events; Insert(false) runs none.
#[test]
fn table_extension_insert_triggers_bracket_the_base_trigger_inside_the_events() {
    assert_eq!(
        text(ext_trace("R.\"No.\" := 1; R.Insert(true);")),
        "EvBeforeInsert,ExtBeforeInsert,BaseOnInsert,ExtAfterInsert,EvAfterInsert"
    );
    assert_eq!(
        text(ext_trace("R.\"No.\" := 1; R.Insert(false);")),
        "EvBeforeInsert,EvAfterInsert"
    );
}

#[test]
fn table_extension_modify_delete_rename_triggers_run_with_xrec() {
    assert_eq!(
        text(ext_trace(
            "R.\"No.\" := 1; R.Name := 'a'; R.Insert(false); T.Clear(); R.Name := 'b'; R.Modify(true);
             R.Modify(false);"
        )),
        "ExtBeforeModifyb>b,ExtAfterModify"
    );
    assert_eq!(
        text(ext_trace(
            "R.\"No.\" := 1; R.Insert(false); T.Clear(); R.Delete(true); R.\"No.\" := 2; R.Insert(false); R.Delete(false);"
        )),
        "ExtBeforeDelete,ExtAfterDelete,EvBeforeInsert,EvAfterInsert"
    );
    // Rename takes no RunTrigger flag and always runs the triggers.
    assert_eq!(
        text(ext_trace("R.\"No.\" := 1; R.Insert(false); T.Clear(); R.Rename(5);")),
        "ExtBeforeRename1>5,ExtAfterRename"
    );
}

#[test]
fn delete_all_true_runs_the_extension_triggers_per_row_and_false_runs_none() {
    assert_eq!(
        text(ext_trace(
            "R.\"No.\" := 1; R.Insert(false); R.\"No.\" := 2; R.Insert(false); T.Clear();
             R.DeleteAll(false); R.\"No.\" := 3; R.Insert(false); T.Clear(); R.DeleteAll(true);"
        )),
        "ExtBeforeDelete,ExtAfterDelete"
    );
}

// corpus:"PA Event Contracts"/ExtensionTriggers_TwoExtensionsSameTrigger_Order: two extensions' triggers of the same
// kind run one after the other, in the order of the extensions' object ids (here 50302 before 50303, whichever is declared first).
#[test]
fn two_extensions_declaring_the_same_trigger_run_in_the_order_of_their_ids() {
    let src = format!(
        "{EXT}
tableextension 50303 ETExt2 extends ET
{{
    trigger OnBeforeInsert() var T: Codeunit Trace; begin T.Add('Ext2BeforeInsert'); end;
}}
codeunit 50100 C
{{
    procedure F(): Text var R: Record ET; T: Codeunit Trace; begin T.Clear(); R.\"No.\" := 1; R.Insert(true); exit(T.Get()); end;
}}"
    );
    let log = text(run(&src, "F"));
    let first = log.find("ExtBeforeInsert").expect(&log);
    let second = log.find("Ext2BeforeInsert").expect(&log);
    assert!(first < second, "{log}");
}

// record/TestTriggerDispatchOrder.al:TriggerOrder_Validate_FieldPipeline_IsStable (:21-37): the
// triggers a table extension attaches to a field (`modify(Field) { trigger OnBeforeValidate }`)
// bracket the field's own OnValidate, inside the Before and After events. A field of another
// name runs none of them, and neither does the extension's own added field.
#[test]
fn table_extension_field_validate_triggers_bracket_the_fields_own_on_validate() {
    let src = r#"
codeunit 50300 Trace
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin if Log <> '' then Log += ','; Log += S; end;
    procedure Get(): Text begin exit(Log); end;
    procedure Clear() begin Log := ''; end;
}
table 50301 ET
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { trigger OnValidate() var T: Codeunit Trace; begin T.Add('ONVALIDATE:' + xRec.Name + '>' + Rec.Name); end; }
        field(3; Other; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
}
tableextension 50302 ETExt extends ET
{
    fields
    {
        field(50; Extra; Text[30]) { trigger OnValidate() var T: Codeunit Trace; begin T.Add('EXTFIELD'); end; }
        modify(Name)
        {
            trigger OnBeforeValidate() var T: Codeunit Trace; begin T.Add('EXTBEFORE:' + xRec.Name + '>' + Rec.Name); end;
            trigger OnAfterValidate() var T: Codeunit Trace; begin T.Add('EXTAFTER'); end;
        }
    }
}
codeunit 50310 Subs
{
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure B() var T: Codeunit Trace; begin T.Add('BEFOREEVENT'); end;
    [EventSubscriber(ObjectType::Table, Database::ET, 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure A() var T: Codeunit Trace; begin T.Add('AFTEREVENT'); end;
}
codeunit 50100 C
{
    procedure Name(): Text var R: Record ET; T: Codeunit Trace; begin T.Clear(); R.Validate(Name, 'x'); exit(T.Get()); end;
    procedure Other(): Text var R: Record ET; T: Codeunit Trace; begin T.Clear(); R.Validate(Other, 'x'); exit(T.Get()); end;
    procedure Extra(): Text var R: Record ET; T: Codeunit Trace; begin T.Clear(); R.Validate(Extra, 'x'); exit(T.Get()); end;
}"#;
    assert_eq!(
        text(run(src, "Name")),
        "BEFOREEVENT,EXTBEFORE:>x,ONVALIDATE:>x,EXTAFTER,AFTEREVENT"
    );
    assert_eq!(text(run(src, "Other")), "");
    assert_eq!(text(run(src, "Extra")), "EXTFIELD");
}

// corpus:"Test xRec Contracts"/OnValidate_Nested_InnerTrigger_SeesPreOuterValidateBeforeImage -- a
// Validate nested in another Validate's trigger on the same record keeps the outer call's
// xRec (the record as it was before the outer call), and a Validate afterwards starts afresh.
#[test]
fn a_nested_validate_keeps_the_outer_calls_xrec() {
    let src = r#"
codeunit 50300 Trace
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin Log += S + ';'; end;
    procedure Get(): Text begin exit(Log); end;
}
table 50301 ET
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Integer) { trigger OnValidate() begin Validate(Ref, 0); end; }
        field(3; Ref; Integer) { trigger OnValidate() var T: Codeunit Trace; begin T.Add('xKind=' + Format(xRec.Kind) + ',xRef=' + Format(xRec.Ref) + ',Ref=' + Format(Rec.Ref)); end; }
    }
    keys { key(PK; "No.") { } }
}
codeunit 50100 C
{
    procedure F(): Text
    var R: Record ET; T: Codeunit Trace;
    begin
        R.Kind := 1; R.Ref := 5;
        R.Validate(Kind, 2);
        R.Validate(Ref, 9);
        exit(T.Get());
    end;
}"#;
    // Nested: xRec.Kind is the value before the outer call (1), not its new value (2);
    // the later plain Validate(Ref) sees the record as it was then (Kind 2, Ref 0).
    assert_eq!(text(run(src, "F")), "xKind=1,xRef=5,Ref=0;xKind=2,xRef=0,Ref=9;");
}

// Mutation-testing additions (docs/status.md debt): these pin behaviour the corpus tests above
// reach only by accident. Each names the code it guards.

// A subscriber parameter that matches no event parameter is refused, with or without
// IncludeSender. Without a sender there is nothing to bind to the unmatched parameter.
#[test]
fn a_subscriber_parameter_matching_no_event_parameter_is_refused() {
    let src = format!(
        "{PUB}
codeunit 50201 Sub
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnWork', '', false, false)]
    local procedure H(Input: Integer; Stranger: Integer) begin end;
}}
codeunit 50100 C
{{
    procedure F(): Integer var P: Codeunit Pub; Log: Text; begin exit(P.Raise(1, Log)); end;
}}"
    );
    match run(&src, "F") {
        Err(Signal::Unsupported(m)) => assert!(m.contains("`Stranger` matches no parameter"), "{m}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

// Only one unmatched parameter can take the sender; a second one is refused.
#[test]
fn a_second_unmatched_subscriber_parameter_is_refused_even_with_a_sender() {
    let src = r#"
codeunit 50200 Pub
{
    [IntegrationEvent(true, false)] procedure OnWork(Input: Integer) begin end;
    procedure Raise() begin OnWork(1); end;
}
codeunit 50201 Sub
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnWork', '', false, false)]
    local procedure H(Input: Integer; S: Codeunit Pub; Extra: Integer) begin end;
}
codeunit 50100 C
{
    procedure F() var P: Codeunit Pub; begin P.Raise(); end;
}"#;
    match run(src, "F") {
        Err(Signal::Unsupported(m)) => assert!(m.contains("`Extra` matches no parameter"), "{m}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

const STATEFUL_SUB: &str = r#"
codeunit 50200 Pub
{
    [IntegrationEvent(false, false)] procedure OnTick() begin end;
    procedure Tick() begin OnTick(); end;
}
codeunit 50201 Sub
{
    SingleInstance = true;
    var Count: Integer;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnTick', '', false, false)]
    local procedure H() begin Count += 1; end;
    procedure Seen(): Integer begin exit(Count); end;
}
codeunit 50100 C
{
    procedure F(): Integer var P: Codeunit Pub; S: Codeunit Sub; begin P.Tick(); P.Tick(); exit(S.Seen()); end;
}"#;

// A static subscriber on a SingleInstance codeunit runs on that one instance: its global
// state survives from one event to the next and is what the codeunit's callers see.
// (Corpus: corpus:"Test Event Contracts" uses SingleInstance trace codeunits the same way.)
#[test]
fn a_single_instance_static_subscriber_keeps_its_globals_between_events() {
    assert_eq!(int(run(STATEFUL_SUB, "F")), 2);
}

// A static subscriber that is not SingleInstance gets a fresh instance for every event, so its
// globals never reach another instance (corpus:"Probe Table Events":
// Insert_EventsAndTrigger_WithAndWithoutRunTrigger, hits=1 then hits=0). `SingleInstance = false`
// is not SingleInstance: the caller's own instance of the codeunit sees nothing.
#[test]
fn a_static_subscriber_with_globals_and_single_instance_false_gets_a_fresh_instance() {
    let src = STATEFUL_SUB.replace("SingleInstance = true;", "SingleInstance = false;");
    assert_eq!(int(run(&src, "F")), 0);
}

// Only a *Manual* EventSubscriberInstance is manual. Naming the default, StaticAutomatic,
// still fires the subscriber without a binding, and BindSubscription on it is false.
// (corpus:"Test Event Manual Binding" Contract 5 covers the property being absent.)
#[test]
fn an_explicit_static_automatic_subscriber_fires_unbound_and_cannot_be_bound() {
    let src = r#"
codeunit 50200 Pub
{
    [IntegrationEvent(false, false)] procedure OnBefore(var Handled: Boolean) begin end;
    procedure Fire(): Boolean var Handled: Boolean; begin OnBefore(Handled); exit(Handled); end;
}
codeunit 50201 Auto
{
    EventSubscriberInstance = StaticAutomatic;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnBefore', '', false, false)]
    local procedure H(var Handled: Boolean) begin Handled := true; end;
}
codeunit 50100 C
{
    procedure Fires(): Boolean var P: Codeunit Pub; begin exit(P.Fire()); end;
    procedure Bind(): Boolean var A: Codeunit Auto; begin exit(BindSubscription(A)); end;
}"#;
    assert!(boolean(run(src, "Fires")));
    assert!(!boolean(run(src, "Bind")));
}

// Unbinding a static subscriber raises as a statement and is false as a value (corpus PR 3061
// "Test Event Manual Binding", assumption `subscription-failure-last-error`).
#[test]
fn unbinding_a_static_subscriber_raises_and_is_false_as_a_value() {
    let src = r#"
codeunit 50201 Auto { }
codeunit 50100 C
{
    procedure Stmt(): Boolean var A: Codeunit Auto; begin asserterror UnbindSubscription(A); exit(GetLastErrorCode() = 'EventBinding'); end;
    procedure Value(): Boolean var A: Codeunit Auto; begin exit(UnbindSubscription(A)); end;
}"#;
    assert!(boolean(run(src, "Stmt")));
    assert!(!boolean(run(src, "Value")));
}

// corpus:"Probe Environment Contracts"/GlobalTriggers_TemporaryRecord_RaisesNoDatabaseEventAndAsksNoSetup: a write to a temporary record asks for no
// trigger setup and raises no database event, also when the table's database triggers are enabled;
// the real table still does.
#[test]
fn a_temporary_record_raises_no_database_event() {
    let src = global_triggers_src(
        15,
        true,
        r#"procedure F(): Text var T: Record Watched temporary; R: Record Watched; L: Codeunit Logger; s: Text;
        begin
            L.Clear();
            T."No." := 1; T.Insert(true); T.V := 2; T.Modify(true); T.Delete(true);
            s := L.Get() + '|'; L.Clear();
            R."No." := 5; R.Insert(true);
            exit(s + L.Get());
        end;"#,
    );
    let log = text(run(&src, "F"));
    let (temp, real) = log.split_once('|').unwrap();
    assert!(!temp.contains("ONDATABASE") && !temp.contains("ONGLOBAL"), "{log}");
    assert!(real.contains("ONDATABASEINSERT:5"), "{log}");
}

// al-runner issue 6148: a setup subscriber reads a per-company table with IsEmpty and no CompanyName() guard. With no
// company open (the per-database part of an install) a write asks for no setup and raises no database event, so the
// subscriber does not run and the write succeeds; in each company the setup is asked again (corpus branch
// corpus:"LT UG Install Tests"
// TriggerSetup_AskedPerCompanyInInstall_NeverInPerDatabasePart).
#[test]
fn the_database_trigger_setup_is_asked_per_company_and_not_without_a_company() {
    let mut src = global_triggers_src(
        0,
        true,
        r#"procedure Ins(No: Integer): Text var R: Record Watched; L: Codeunit Logger; begin L.Clear(); R."No." := No; R.Insert(true); exit(L.Get()); end;"#,
    );
    // The reporter's subscriber: IsEmpty of a per-company table, no CompanyName() guard.
    src = src.replace(
        "        if TableId <> Database::Watched then exit;\n        OnDatabaseInsert := true;",
        "        if TableId <> Database::Watched then exit;\n        if PerCompany.IsEmpty() then;\n        OnDatabaseInsert := true;",
    );
    src = src.replace(
        "    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)\n    begin",
        "    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)\n    var PerCompany: Record Free;\n    begin",
    );
    assert!(src.contains("PerCompany.IsEmpty()"), "{src}");
    // A per-database table can be written with no company chosen, as an install root does.
    src = src.replace(
        "table 50301 Watched\n{",
        "table 50301 Watched\n{\n    DataPerCompany = false;",
    );
    let mut b = al_testkit::Built::from_source(&src);
    let (oi, ri) = b.routine_in("C", "Ins");
    let ins = |b: &mut al_testkit::Built, no: i32| {
        let inst = b.session.instance(oi);
        text(b.session.call(oi, ri, inst, vec![Value::Integer(no)]).map(|(v, _)| v))
    };
    b.session.set_company("");
    let log = ins(&mut b, 1);
    assert!(!log.contains("ONDATABASEINSERT"), "{log}");
    b.session.set_company("CRONUS");
    assert!(ins(&mut b, 2).contains("ONDATABASEINSERT:2"));
    b.session.set_company("Other");
    assert!(ins(&mut b, 3).contains("ONDATABASEINSERT:3"));
}

// An IncludeSender event published by a reportextension (Base Application's "Serv. Get Source Documents" extension publishes
// OnAfterServiceLineOnPreDataItem so; Tests-SCM-Service). What a subscriber's Sender is, is not pinned (the corpus pins a
// report's sender and a tableextension's, not a reportextension's): the event runs for subscribers that take no sender and
// a subscriber that asks for one is refused.
const REPORT_EXT_SENDER: &str = r#"
report 50300 Base { ProcessingOnly = true; UsageCategory = None; dataset { } }
reportextension 50301 Ext extends Base
{
    procedure Raise(): Integer begin OnPing(5); exit(1); end;
    [IntegrationEvent(true, false)] local procedure OnPing(Value: Integer) begin end;
}
codeunit 50302 Sink { SingleInstance = true; var Seen: Integer; procedure Note(V: Integer) begin Seen += V; end; procedure Get(): Integer begin exit(Seen); end; }
"#;

#[test]
fn a_reportextension_event_with_include_sender_runs_for_a_subscriber_without_a_sender() {
    let src = format!(
        r#"{REPORT_EXT_SENDER}
codeunit 50303 Sub
{{
    [EventSubscriber(ObjectType::Report, Report::Base, 'OnPing', '', false, false)]
    local procedure H(Value: Integer) var S: Codeunit Sink; begin S.Note(Value); end;
}}
codeunit 50100 C
{{
    procedure F(): Integer var R: Report Base; S: Codeunit Sink; begin R.Raise(); exit(S.Get()); end;
}}"#
    );
    assert_eq!(int(run(&src, "F")), 5);
}

// corpus:"LT RS Report Extension Sender": the Sender is the report variable that raised the event.
#[test]
fn a_reportextension_event_with_include_sender_hands_a_subscriber_the_report_variable() {
    let src = format!(
        r#"{REPORT_EXT_SENDER}
codeunit 50303 Sub
{{
    [EventSubscriber(ObjectType::Report, Report::Base, 'OnPing', '', false, false)]
    local procedure H(Value: Integer; Sender: Report Base) var S: Codeunit Sink; begin S.Note(Value + 1); end;
}}
codeunit 50100 C
{{
    procedure F(): Integer var R: Report Base; S: Codeunit Sink; begin R.Raise(); exit(S.Get()); end;
}}"#
    );
    assert_eq!(int(run(&src, "F")), 6);
}

// A `var` parameter of an event is a reference to the publisher's variable. A subscriber that changes that variable through
// the sender (`Sender.SetFlag()`), without touching its own copy of the parameter, keeps the change: Base Application's
// "Create Inventory Pick/Movement" passes its globals LineCreated and CurrWarehouseActivityHeader to
// OnAutoCreatePickOrMoveFromWhseRequest, and the manufacturing subscriber fills them through `sender.CreatePickOrMoveLine`
// (Tests-SCM "SCM Extend Warehouse".SC4TC41Silver and 34 more). Pinned by corpus:"LT EvVar Tests".
const ALIAS: &str = r#"
codeunit 50200 Pub
{
    var Flag: Boolean; Count: Integer; Note: Text;
    procedure Mark() begin Flag := true; Count := 7; Note := 'marked'; end;
    [IntegrationEvent(true, false)] local procedure OnWork(var Flag: Boolean; var Count: Integer; var Note: Text; var Own: Integer) begin end;
    procedure Go(): Text
    var Own: Integer;
    begin
        OnWork(Flag, Count, Note, Own);
        exit(Format(Flag) + Format(Count) + Note + Format(Own));
    end;
}
codeunit 50201 Sub
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnWork', '', false, false)]
    local procedure F(var Sender: Codeunit Pub; var Own: Integer) begin Sender.Mark(); Own := 3; end;
}
codeunit 50100 C
{
    procedure F(): Text var P: Codeunit Pub; begin exit(P.Go()); end;
}"#;

#[test]
fn a_var_parameter_sees_the_publishers_variable_changed_through_the_sender() {
    assert_eq!(text(run(ALIAS, "F")), "Yes7marked3");
}

// The subscriber assigns its parameter before the sender call: the sender's assignment wins; after the call: the subscriber's wins
// (events/binding-senders/EventVarThroughSender.al:SubscriberAssignsBeforeSenderCall, :SubscriberAssignsAfterSenderCall).
const ALIAS_ORDER: &str = r#"
codeunit 50210 Pub
{
    var Count: Integer;
    procedure Mark() begin Count := 5; end;
    procedure Get(): Integer begin exit(Count); end;
    [IntegrationEvent(true, false)] local procedure OnWork(var Count: Integer) begin end;
    procedure Go(): Integer begin OnWork(Count); exit(Count); end;
}
codeunit 50211 SubFirst
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnWork', '', false, false)]
    local procedure F(var Sender: Codeunit Pub; var Count: Integer) begin Count := 77; Sender.Mark(); end;
}
codeunit 50100 C
{
    procedure F(): Integer var P: Codeunit Pub; begin exit(P.Go()); end;
}"#;

#[test]
fn a_subscriber_assignment_before_the_sender_call_is_overwritten_by_the_sender() {
    assert_eq!(int(run(ALIAS_ORDER, "F")), 5);
}

#[test]
fn a_subscriber_assignment_after_the_sender_call_wins() {
    let src = ALIAS_ORDER.replace("Count := 77; Sender.Mark();", "Sender.Mark(); Count := 99;");
    assert_eq!(int(run(&src, "F")), 99);
}

const INT_FILTER: &str = r#"
table 50210 FRow
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50211 FSub
{
    SingleInstance = true;
    var Log: Text;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Filter Helper Triggers", 'MakeIntFilter', '', false, false)]
    local procedure MakeIntFilter(var IntFilterText: Text)
    begin
        Log += 'MakeIntFilter(' + IntFilterText + ')';
        if IntFilterText = 'abc' then
            IntFilterText := '5';
    end;
    procedure Take(): Text var T: Text; begin T := Log; Log := ''; exit(T); end;
}
codeunit 50100 C
{
    procedure Word(): Text
    var R: Record FRow; S: Codeunit FSub;
    begin
        R.SetFilter(Id, 'abc');
        exit(R.GetFilter(Id) + '|' + S.Take());
    end;
    procedure Range(): Text
    var R: Record FRow;
    begin
        R.SetFilter(Id, '1..x');
        exit(R.GetFilter(Id));
    end;
    procedure Star(): Text
    var R: Record FRow;
    begin
        R.SetFilter(Id, '*');
        exit(R.GetFilter(Id));
    end;
    procedure PlaceholderStar(): Text
    var R: Record FRow;
    begin
        R.SetFilter(Id, '%1*', 8);
        exit(R.GetFilter(Id));
    end;
}
"#;

// corpus:"LT W Pt Observe"/Bad_Int (corpus:"LT W Pt Observe"/Bad_Int): a filter text of one word of letters on an Integer field raises
// `MakeIntFilter` with the text, and the text a subscriber writes is read instead (m3 `res=5`).
#[test]
fn make_int_filter_is_raised_for_a_word_of_letters() {
    assert_eq!(text(run(INT_FILTER, "Word")), "5|MakeIntFilter(abc)");
}

// The failing piece of a range (`1..x`) is asked about by MakeIntFilter (corpus:"BD Filter Event Tests"/BdFilter_Int_1
// to _4). This subscriber leaves `x` as it is, so the evaluate error follows (corpus:"LT RcA SetFilter"/SetFilter_Integer_Invalid).
#[test]
fn with_a_make_int_filter_subscriber_an_unrepaired_range_piece_raises_the_evaluate_error() {
    match run(INT_FILTER, "Range") {
        Err(Signal::Error(e)) => assert!(
            e.message
                .contains("The value \"x\" can't be evaluated into type Integer"),
            "{}",
            e.message
        ),
        other => panic!("{other:?}"),
    }
}

// Whether BC raises `MakeIntFilter` for another text that does not evaluate (`*`) is not pinned: with a subscriber present the
// SetFilter is refused, not answered with the evaluate error (docs/probes-needed.md, corpus #657).
#[test]
fn with_a_make_int_filter_subscriber_another_bad_text_is_refused() {
    match run(INT_FILTER, "Star") {
        Err(Signal::Unsupported(r)) => assert!(r.contains("MakeIntFilter") && r.contains("*"), "{r}"),
        other => panic!("{other:?}"),
    }
}

// corpus:"W4 GT Tests"/SetupSubscriberWritesTheAskedTable: a DeleteAll asks for the setup before it looks for rows, so a row the setup
// subscriber inserts is deleted with the database event.
#[test]
fn deleteall_asks_the_setup_before_it_counts_the_rows() {
    let src = r#"
table 50321 Own
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 50322 Log
{
    SingleInstance = true;
    var Text: Text; Busy: Boolean;
    procedure Add(What: Text) begin Text += What + ';'; end;
    procedure Take(): Text var R: Text; begin R := Text; Text := ''; exit(R); end;
    procedure IsBusy(): Boolean begin exit(Busy); end;
    procedure SetBusy(B: Boolean) begin Busy := B; end;
}
codeunit 50323 GT
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var L: Codeunit Log; R: Record Own;
    begin
        if TableId <> Database::Own then exit;
        L.Add('Setup');
        if not L.IsBusy() then begin
            L.SetBusy(true);
            R.Id := 99;
            R.Insert(true);
            L.SetBusy(false);
        end;
        OnDatabaseDelete := true;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure DD(RecRef: RecordRef)
    var L: Codeunit Log;
    begin
        if RecRef.Number = Database::Own then L.Add('dD(' + Format(RecRef.Field(1).Value) + ')');
    end;
}
codeunit 50324 C
{
    procedure F(): Text var R: Record Own; L: Codeunit Log; begin R.DeleteAll(); exit(L.Take() + Format(R.Count())); end;
}
"#;
    assert_eq!(text(run(src, "F")), "Setup;dD(99);0");
}

// ---- subscriber order across apps -------------------------------------------------------

fn order_app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: format!("App {id}"),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    }
}

fn order_sub(id: u32, tag: &str) -> String {
    format!(
        r#"codeunit {id} "Sub {tag}"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Order Pub", 'OnOrder', '', false, false)]
    local procedure H() var L: Codeunit "Order Log"; begin L.Add('{tag}'); end;
}}
"#
    )
}

const ORDER_PUBLISHER: &str = r#"
codeunit 61100 "Order Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin Log += S + ';'; end;
    procedure Get(): Text begin exit(Log); end;
}
codeunit 61101 "Order Pub"
{
    procedure Raise(): Text var L: Codeunit "Order Log"; begin OnOrder(); exit(L.Get()); end;
    [IntegrationEvent(false, false)]
    procedure OnOrder() begin end;
}
"#;

fn raise_order(apps: Vec<AppSource>) -> Result<Value, Signal> {
    let l = al_testkit::compile_apps(apps);
    let mut b = al_testkit::Built::new(l);
    b.run_in("Order Pub", "Raise")
}

/// Across apps, BC runs one event's subscribers app by app in dependency order (A, then B on A, then C on A and B, then
/// M on all three), in ascending codeunit id inside each app; not in codeunit id across apps (corpus
/// corpus:"LT BW Subscriber Order Tests"/SubscriberOrder_OneEventOfADependencyApp_AcrossFourApps, `A1;A2;B1;B2;C1;C2;P;Q;R;S;T;` on BC 27.5, 28.5, 29.0).
#[test]
fn subscribers_of_one_event_run_app_by_app_in_dependency_order() {
    let a = format!("{ORDER_PUBLISHER}{}{}", order_sub(61105, "A1"), order_sub(61135, "A2"));
    let b = format!("{}{}", order_sub(61115, "B1"), order_sub(61145, "B2"));
    let c = format!("{}{}", order_sub(61125, "C1"), order_sub(61155, "C2"));
    let m = format!("{}{}", order_sub(83960, "P"), order_sub(83961, "Q"));
    // Declared in another order than the dependency order, so the app's position in the workspace does not decide.
    let apps = vec![
        order_app("m", &["a", "b", "c"], &m),
        order_app("c", &["a", "b"], &c),
        order_app("a", &[], &a),
        order_app("b", &["a"], &b),
    ];
    assert_eq!(text(raise_order(apps)), "A1;A2;B1;B2;C1;C2;P;Q;");
}

/// Dependency order, not the apps' lowest subscriber codeunit ids: B depends on A but has the lower ids and still runs
/// after A (corpus:"LT BW Subscriber Order Tests"/SubscriberOrder_DependentAppsWithLowerSubscriberIds_AcrossFourApps, `A;B1;B2;C;M;` on BC 27.5, 28.5, 29.0).
#[test]
fn a_dependent_app_with_lower_subscriber_ids_runs_after_the_app_it_depends_on() {
    let a = format!("{ORDER_PUBLISHER}{}", order_sub(61138, "A"));
    let b = format!("{}{}", order_sub(61117, "B1"), order_sub(61147, "B2"));
    let c = order_sub(61127, "C");
    let m = order_sub(87620, "M");
    let apps = vec![
        order_app("a", &[], &a),
        order_app("b", &["a"], &b),
        order_app("c", &["a", "b"], &c),
        order_app("m", &["a", "b", "c"], &m),
    ];
    assert_eq!(text(raise_order(apps)), "A;B1;B2;C;M;");
}

/// An app outside every other app's dependencies: corpus app D depends on A only, nothing depends on it, it is published
/// right after A, and its subscriber runs last, after the main app (corpus:"LT BW Subscriber Order Tests", last test,
/// `A;B1;B2;C;M;D;` on BC 27.5, 28.5, 29.0). `apps` in publish order, named and with ids as in the corpus.
fn outside_app_shape(d_id: &str, d_name: &str, d_deps: &[&str], d_after: bool) -> Vec<AppSource> {
    let named = |id: &str, name: &str, deps: &[&str], src: String| AppSource {
        name: name.into(),
        ..order_app(id, deps, &src)
    };
    let a_id = "cd6a4292-f27b-4af9-89bc-15a5956f5c71";
    let b_id = "c87ced6d-11a6-4ad2-87c7-ac10083d0a2f";
    let c_id = "0df0fadc-d339-4b0f-a1d5-51dc51f10900";
    let m_id = "a1b2c3d4-e5f6-7890-abcd-ef1234567890";
    let d = named(d_id, d_name, d_deps, order_sub(61160, "D"));
    let mut apps = vec![
        named(
            a_id,
            "AL Language XApp A",
            &[],
            format!("{ORDER_PUBLISHER}{}", order_sub(61138, "A")),
        ),
        named(
            b_id,
            "AL Language XApp B",
            &[a_id],
            format!("{}{}", order_sub(61117, "B1"), order_sub(61147, "B2")),
        ),
        named(c_id, "AL Language XApp C", &[a_id, b_id], order_sub(61127, "C")),
        named(
            m_id,
            "AL Language Coverage Tests",
            &[a_id, b_id, c_id],
            order_sub(87620, "M"),
        ),
    ];
    if d_after {
        apps.push(d);
    } else {
        apps.insert(1, d);
    }
    apps
}

const A_ID: &str = "cd6a4292-f27b-4af9-89bc-15a5956f5c71";
const D_ID: &str = "e92be076-de11-44ed-895e-17031341df29";

#[test]
fn an_app_no_other_app_depends_on_runs_after_the_others() {
    let apps = outside_app_shape(D_ID, "AL Language XApp D", &[A_ID], false);
    assert_eq!(text(raise_order(apps)), "A;B1;B2;C;M;D;");
}

/// An outside app takes its place by app id: BC visits the apps in ascending app id and places each app's dependencies
/// before it (corpus branch al-runtime-rs-staging-ua, BwSubscriberOrderTests.al:SubscriberOrder_PlatformTableEvent_
/// AppsThatDoNotDependOnEachOther_SixApps). Neither the app's name nor its publish order decides.
#[test]
fn an_outside_app_takes_its_place_by_app_id() {
    // A lower app id than every app but C's: visited right after C's dependencies' first root, A.
    let apps = outside_app_shape(
        "01000000-0000-0000-0000-000000000000",
        "AL Language XApp D",
        &[A_ID],
        false,
    );
    assert_eq!(text(raise_order(apps)), "A;D;B1;B2;C;M;");
    // A name before the main app's, or published after the main app: the same place as in the pin.
    assert_eq!(
        text(raise_order(outside_app_shape(D_ID, "AA Probe", &[A_ID], false))),
        "A;B1;B2;C;M;D;"
    );
    assert_eq!(
        text(raise_order(outside_app_shape(
            D_ID,
            "AL Language XApp D",
            &[A_ID],
            true
        ))),
        "A;B1;B2;C;M;D;"
    );
    // Two apps outside: ascending app id.
    let mut apps = outside_app_shape(D_ID, "AL Language XApp D", &[A_ID], false);
    apps.insert(
        2,
        AppSource {
            name: "AL Language XApp E".into(),
            ..order_app("f92be076-de11-44ed-895e-17031341df29", &[A_ID], &order_sub(61170, "E"))
        },
    );
    assert_eq!(text(raise_order(apps)), "A;B1;B2;C;M;D;E;");
}

/// The six-app pin (corpus branch al-runtime-rs-staging-ua, BwSubscriberOrderTests.al:202-210 and the install
/// variant :217-225, `A1;A2;F1;F2;B1;B2;C1;C2;M1;M2;D1;D2;`): F and A depend on nothing, B on F and A, C on A and B, D
/// on A, the test app M on F, A, B and C. A runs before F (lower app id) although F has the earlier name, the lower
/// subscriber ids and is published first; D runs last although its app id is lower than F's. Ids, publishers and the
/// declared dependency order as in the corpus; here every app also depends on the app that publishes the event.
#[test]
fn apps_that_do_not_depend_on_each_other_run_by_app_id_with_dependencies_first() {
    let p = "00000000-0000-0000-0000-00000000000p";
    let f = "f1e2d3c4-b5a6-7890-fedc-ba9876543210";
    let b = "c87ced6d-11a6-4ad2-87c7-ac10083d0a2f";
    let c = "0df0fadc-d339-4b0f-a1d5-51dc51f10900";
    let m = "a1b2c3d4-e5f6-7890-abcd-ef1234567890";
    let two = |x: u32, y: u32, tag: &str| {
        format!(
            "{}{}",
            order_sub(x, &format!("{tag}1")),
            order_sub(y, &format!("{tag}2"))
        )
    };
    let apps = vec![
        order_app(p, &[], ORDER_PUBLISHER),
        order_app(f, &[p], &two(61095, 61096, "F")),
        order_app(A_ID, &[p], &two(61107, 61136, "A")),
        order_app(D_ID, &[p, A_ID], &two(61161, 61162, "D")),
        order_app(b, &[p, f, A_ID], &two(61118, 61146, "B")),
        order_app(c, &[p, A_ID, b], &two(61121, 61151, "C")),
        order_app(m, &[p, f, A_ID, b, c], &two(90241, 90242, "M")),
    ];
    let publishers = [
        (f, "AL Language"),
        (A_ID, "AL Language"),
        (b, "Zulu Probe Publisher"),
        (c, "Bravo Probe Publisher"),
        (D_ID, "Mike Probe Publisher"),
        (m, "AL Language"),
    ];
    assert_eq!(
        text(raise_order_published(apps, &publishers)),
        "A1;A2;F1;F2;B1;B2;C1;C2;M1;M2;D1;D2;"
    );
}

/// `raise_order` with the apps' publishers set (`(app id, publisher)`).
fn raise_order_published(apps: Vec<AppSource>, publishers: &[(&str, &str)]) -> Result<Value, Signal> {
    let mut l = al_testkit::compile_apps(apps);
    for app in &mut std::sync::Arc::make_mut(&mut l.program).apps {
        if let Some((_, p)) = publishers.iter().find(|(id, _)| app.id.eq_ignore_ascii_case(id)) {
            app.publisher = p.to_string();
        }
    }
    let mut b = al_testkit::Built::new(l);
    b.run_in("Order Pub", "Raise")
}

/// Two apps that depend on the same app only: ascending app id, whatever the order the apps are listed in.
#[test]
fn two_unrelated_apps_under_test_run_in_ascending_app_id() {
    let x = order_sub(61115, "X");
    let y = order_sub(61125, "Y");
    let r = raise_order(vec![
        order_app("a", &[], ORDER_PUBLISHER),
        order_app("y", &["a"], &y),
        order_app("x", &["a"], &x),
    ]);
    assert_eq!(text(r), "X;Y;");
    let r = raise_order(vec![
        order_app("a", &[], ORDER_PUBLISHER),
        order_app("x", &["a"], &x),
        order_app("w", &["a"], &y),
    ]);
    assert_eq!(text(r), "Y;X;");
}

/// The writer UI pin (corpus branch al-runtime-rs-staging-ui, bump PR 801, corpus:"LT BW Subscriber Order Tests"
/// SubscriberOrder_PlatformTableEvent_DependenciesVisitedInAppIdOrderNotDeclaredOrder and its install variant,
/// `A1;A2;F1;F2;B1;B2;D1;D2;C1;C2;M1;M2;`): the six apps above, with C now declaring B, A, D and B declaring F before A.
/// An app's dependencies are visited in ascending app id, not in declared order (A before F), and the publisher does not
/// order them (B, Zulu, before D, Mike: B has the lower app id).
#[test]
fn dependencies_are_visited_in_ascending_app_id_whatever_the_declared_order_and_publisher() {
    let p = "00000000-0000-0000-0000-00000000000p";
    let f = "f1e2d3c4-b5a6-7890-fedc-ba9876543210";
    let b = "c87ced6d-11a6-4ad2-87c7-ac10083d0a2f";
    let c = "0df0fadc-d339-4b0f-a1d5-51dc51f10900";
    let m = "a1b2c3d4-e5f6-7890-abcd-ef1234567890";
    let two = |x: u32, y: u32, tag: &str| {
        format!(
            "{}{}",
            order_sub(x, &format!("{tag}1")),
            order_sub(y, &format!("{tag}2"))
        )
    };
    let apps = vec![
        order_app(p, &[], ORDER_PUBLISHER),
        order_app(f, &[p], &two(61095, 61096, "F")),
        order_app(A_ID, &[p], &two(61107, 61136, "A")),
        order_app(D_ID, &[p, A_ID], &two(61161, 61162, "D")),
        order_app(b, &[p, f, A_ID], &two(61118, 61146, "B")),
        order_app(c, &[p, b, A_ID, D_ID], &two(61121, 61151, "C")),
        order_app(m, &[p, f, A_ID, b, c], &two(90241, 90242, "M")),
    ];
    let publishers = [
        (f, "AL Language"),
        (A_ID, "AL Language"),
        (b, "Zulu Probe Publisher"),
        (c, "Bravo Probe Publisher"),
        (D_ID, "Mike Probe Publisher"),
        (m, "AL Language"),
    ];
    assert_eq!(
        text(raise_order_published(apps, &publishers)),
        "A1;A2;F1;F2;B1;B2;D1;D2;C1;C2;M1;M2;"
    );
    // The lowest app id declares Y before X: X first (ascending app id).
    let x = order_sub(61115, "X");
    let y = order_sub(61125, "Y");
    let r = raise_order(vec![
        order_app("a", &[], ORDER_PUBLISHER),
        order_app("x", &["a"], &x),
        order_app("y", &["a"], &y),
        order_app("0t", &["a", "y", "x"], ""),
    ]);
    assert_eq!(text(r), "X;Y;");
}

/// Pinned (corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps, `N;A;M;T;` on every major; al-runner issue 6924): BC
/// walks from every app in ascending app id, not only from the apps no other app depends on, and does not sort those by
/// publisher first. X and Y have different publishers and nothing depends on either; L is a low app id that only R depends on,
/// and Q an app nothing depends on whose app id lies between L's and R's.
#[test]
fn unrelated_apps_run_in_the_every_app_walk_whatever_the_publisher() {
    let x = order_sub(61115, "X");
    let y = order_sub(61125, "Y");
    let r = raise_order_published(
        vec![
            order_app("a", &[], ORDER_PUBLISHER),
            order_app("x", &["a"], &x),
            order_app("y", &["a"], &y),
        ],
        &[("x", "Zulu"), ("y", "Alpha")],
    );
    assert_eq!(text(r), "X;Y;");
    let r = raise_order(vec![
        order_app("a", &[], ORDER_PUBLISHER),
        order_app("l", &["a"], &order_sub(61115, "L")),
        order_app("q", &["a"], &order_sub(61125, "Q")),
        order_app("r", &["a", "l"], ""),
    ]);
    assert_eq!(text(r), "L;Q;");
}

/// Measured pairs (an explicit list, not a rule): on Base Application's GlobalTriggerManagement
/// .OnAfterGetDatabaseTableTriggerSetup, Tests-TestLibraries (5d86850b-...) runs before the main corpus app
/// (a1b2c3d4-..., corpus PR 883, al-language-testlibraries/test-framework/setup-order/Y3SetupOrderTests.al:38-46, BC 27.5, 28.5,
/// 29.0) and before the corpus testlibraries app (a93b8636-..., the file header of corpus:"LT BI Trigger Setup"), and XApp D (e92be076-...) runs
/// before Tests-TestLibraries (Y3SetupOrderTests.al:38-46). The same apps on another event follow the every-app walk.
#[test]
fn measured_pairs_order_unrelated_apps_on_the_trigger_setup_event_only() {
    let base = "437dbf0e-84ff-417a-965d-ed2bb9650972";
    let ttl = "5d86850b-0d76-4eca-bd7b-951ad998e997";
    let m = "a1b2c3d4-e5f6-7890-abcd-ef1234567890";
    let t = "a93b8636-cd55-4966-b98c-98f1e70e13f9";
    let publisher = r#"
codeunit 61100 "Order Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin Log += S + ';'; end;
    procedure Get(): Text begin exit(Log); end;
}
codeunit 49 "GlobalTriggerManagement"
{
    procedure Raise(): Text var L: Codeunit "Order Log"; begin OnAfterGetDatabaseTableTriggerSetup(); OnOther(); exit(L.Get()); end;
    [IntegrationEvent(false, false)]
    procedure OnAfterGetDatabaseTableTriggerSetup() begin end;
    [IntegrationEvent(false, false)]
    procedure OnOther() begin end;
}
"#;
    let sub = |id: u32, tag: &str, event: &str| {
        format!(
            r#"codeunit {id} "Sub {tag}"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"GlobalTriggerManagement", '{event}', '', false, false)]
    local procedure H() var L: Codeunit "Order Log"; begin L.Add('{tag}'); end;
}}
"#
        )
    };
    let setup = "OnAfterGetDatabaseTableTriggerSetup";
    let run = |other: bool| {
        let ev = |_: &str| if other { "OnOther" } else { setup };
        let apps = vec![
            order_app(base, &[], publisher),
            order_app(ttl, &[base], &sub(130011, "TTL", ev("TTL"))),
            order_app(m, &[base], &sub(69100, "M", ev("M"))),
            order_app(t, &[base, m], &sub(81576, "T", ev("T"))),
        ];
        let mut l = al_testkit::compile_apps(apps);
        // The publishers as on BC: the order of Microsoft against "AL Language" is what the probes do not decide.
        for app in &mut std::sync::Arc::make_mut(&mut l.program).apps {
            app.publisher = if app.id == m || app.id == t {
                "AL Language"
            } else {
                "Microsoft"
            }
            .to_string();
        }
        let mut b = al_testkit::Built::new(l);
        b.run_in("GlobalTriggerManagement", "Raise")
    };
    assert_eq!(text(run(false)), "TTL;M;T;");
    // Another event of the same apps: the every-app walk decides (corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps), here the same order.
    assert_eq!(text(run(true)), "TTL;M;T;");
}

/// The XApps of the corpus TestLibraries job on Base Application's GlobalTriggerManagement.OnAfterGetDatabaseTableTriggerSetup:
/// XApp C (0df0fadc-...) runs before Tests-TestLibraries (corpus:"LT Y3 Setup Order"/SetupOrder_MicrosoftTestLibrariesAgainstPartnerApps,
/// `C: seq=2 in=NoNoNoNo | A: seq=1 in=NoNoNoNo`: neither saw 130011's flags). With the dependencies (D on A, C on A and D) and
/// XApp D before Tests-TestLibraries, every pair of A, D, C, Tests-TestLibraries and the main corpus app is ordered.
#[test]
fn measured_pairs_order_the_xapps_before_tests_testlibraries() {
    let base = "437dbf0e-84ff-417a-965d-ed2bb9650972";
    let ttl = "5d86850b-0d76-4eca-bd7b-951ad998e997";
    let a = "cd6a4292-f27b-4af9-89bc-15a5956f5c71";
    let c = "0df0fadc-d339-4b0f-a1d5-51dc51f10900";
    let d = "e92be076-de11-44ed-895e-17031341df29";
    let m = "a1b2c3d4-e5f6-7890-abcd-ef1234567890";
    let publisher = r#"
codeunit 61100 "Order Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin Log += S + ';'; end;
    procedure Get(): Text begin exit(Log); end;
}
codeunit 49 "GlobalTriggerManagement"
{
    procedure Raise(): Text var L: Codeunit "Order Log"; begin OnAfterGetDatabaseTableTriggerSetup(); exit(L.Get()); end;
    [IntegrationEvent(false, false)]
    procedure OnAfterGetDatabaseTableTriggerSetup() begin end;
}
"#;
    let sub = |id: u32, tag: &str| {
        format!(
            r#"codeunit {id} "Sub {tag}"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"GlobalTriggerManagement", 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure H() var L: Codeunit "Order Log"; begin L.Add('{tag}'); end;
}}
"#
        )
    };
    let apps = vec![
        order_app(base, &[], publisher),
        order_app(ttl, &[base], &sub(130011, "TTL")),
        order_app(a, &[base], &sub(61137, "A")),
        order_app(d, &[a, base], &sub(61154, "D")),
        order_app(c, &[a, d, base], &sub(61153, "C")),
        order_app(m, &[a, c, base], &sub(69100, "M")),
    ];
    let mut l = al_testkit::compile_apps(apps);
    for app in &mut std::sync::Arc::make_mut(&mut l.program).apps {
        app.publisher = if app.id == base || app.id == ttl {
            "Microsoft"
        } else {
            "AL Language"
        }
        .to_string();
    }
    let mut b = al_testkit::Built::new(l);
    assert_eq!(text(b.run_in("GlobalTriggerManagement", "Raise")), "A;D;C;TTL;M;");
}

/// Dependency apps (Microsoft's) that depend on each other run in dependency order too, whatever their lowest subscriber
/// ids (corpus:"LT BW Subscriber Order Tests"/SubscriberOrder_DependentAppsWithLowerSubscriberIds_AcrossFourApps pins dependency order over lower subscriber ids). Dependency apps that do not
/// depend on each other run in the pinned walk: every app in ascending app id, each app's dependencies before it
/// (corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps, `N;A;M;T;` on every major; al-runner issue 6924),
/// not in ascending codeunit id across them.
#[test]
fn dependency_apps_run_in_dependency_order_and_unrelated_ones_in_the_every_app_walk() {
    use al_sema::workspace::AppKind;
    let run_result = |apps: Vec<AppSource>| {
        let n = apps.len();
        let mut kinds = vec![AppKind::Dependency; n - 1];
        kinds.push(AppKind::Workspace);
        let (ws, l) = al_sema::lower::compile_apps_with(apps, kinds, &Default::default(), None, Default::default());
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        let mut b = al_testkit::Built::new(l);
        b.run_in("T", "Run")
    };
    let run = |apps: Vec<AppSource>| text(run_result(apps));
    let t = format!(
        "{}{}",
        r#"codeunit 50100 T { procedure Run(): Text var P: Codeunit "Order Pub"; begin exit(P.Raise()); end; }"#,
        order_sub(83960, "T")
    );
    // B depends on A and has the lower subscriber id.
    let a = format!("{ORDER_PUBLISHER}{}{}", order_sub(61135, "A1"), order_sub(61150, "A2"));
    let b = order_sub(61115, "B");
    let apps = vec![
        order_app("a", &[], &a),
        order_app("b", &["a"], &b),
        order_app("t", &["a", "b"], &t),
    ];
    assert_eq!(run(apps), "A1;A2;B;T;");
    // X and Y depend on A only.
    let x = format!("{}{}", order_sub(61140, "X1"), order_sub(61120, "X2"));
    let y = order_sub(61130, "Y");
    let apps = vec![
        order_app("a", &[], ORDER_PUBLISHER),
        order_app("x", &["a"], &x),
        order_app("y", &["a"], &y),
        order_app("t", &["a", "x", "y"], &t),
    ];
    // Ascending codeunit id across X and Y would give X2;Y;X1; the walk gives X2;X1;Y and is served.
    assert_eq!(run(apps), "X2;X1;Y;T;");
    // The same two apps where the codeunit id order and the walk agree (X before Y by app id and by codeunit id).
    let x = format!("{}{}", order_sub(61120, "X1"), order_sub(61125, "X2"));
    let y = order_sub(61130, "Y");
    let apps = vec![
        order_app("a", &[], ORDER_PUBLISHER),
        order_app("x", &["a"], &x),
        order_app("y", &["a"], &y),
        order_app("t", &["a", "x", "y"], &t),
    ];
    assert_eq!(run(apps), "X1;X2;Y;T;");
}

// A placeholder kept as written next to a wildcard (`%1*`) raises BC's error without subscribers (corpus:"W4 Filter Tests"/SetFilterPercent1_WildcardsAroundThePlaceholder_BQ); whether
// BC raises `MakeIntFilter` for it first is not pinned, so with a subscriber present it is refused.
#[test]
fn a_placeholder_next_to_a_wildcard_with_a_make_int_filter_subscriber_is_refused() {
    match run(INT_FILTER, "PlaceholderStar") {
        Err(Signal::Unsupported(m)) => assert!(m.contains("makeintfilter"), "{m}"),
        other => panic!("{other:?}"),
    }
}
