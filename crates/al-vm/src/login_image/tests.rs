//! The session image: every test freezes a session, thaws the image into a new session of the same engine and compares
//! what the login replay check compares (`Session::state_lines`), plus direct asserts where the render cannot see.
//!
//! Conditions of the maintainer (al-runner issue 8211), kept in al-testrun `login_replay.rs`, not here: the key holds
//! content or SHA-256, never a 64-bit digest. The image does not hold `Session::test_object` (a target keeps its own);
//! the start's key holds the codeunit only when the login read it (ADR-073 amendment 2026-12-19), so an image is thawed
//! into a session of another test codeunit when the login never read it.

use super::*;
use crate::{Engine, Instance, Session};
use al_builtins::library_kind::LibraryKind;
use al_builtins::record_fields::ValueMark;
use al_builtins::value::{LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;
use std::sync::Arc;

const SRC: &str = r#"
table 50100 Row
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[50]) { } field(3; Data; Blob) { } }
    keys { key(PK; Id) { } }
    var Gv: Integer;
}
// A temporary table without a Blob field: an insert into one with a Blob field leaves an empty-Blob note on the temporary
// table's token, which is not an image of ids only.
table 50103 TRow
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[50]) { } }
    keys { key(PK; Id) { } }
}
// A second committed table, for what the login does not write (the row delta).
table 50104 Other
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 50101 Peer
{
    trigger OnRun() begin end;
    var Back: Codeunit Peer; N: Integer;
}
codeunit 50102 Sub
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Table, Database::Row, 'OnAfterInsertEvent', '', false, false)]
    local procedure H(var Rec: Record Row) begin end;
}
codeunit 50100 Keeper
{
    SingleInstance = true;
    var
        A: Codeunit Peer; B: Codeunit Peer; Sub1: Codeunit Sub;
        Rec: Record Row; T1: Record TRow temporary; T2: Record TRow temporary;
        Items: List of [Integer]; Dict: Dictionary of [Integer, Text]; Refs: array[3] of RecordRef;
        V1: Variant; V2: Variant; J: JsonObject; Strm: InStream; TB: Record Row temporary; RR: RecordRef;
        Builder: TextBuilder; Big: BigText; X: XmlDocument;

    procedure FillTemps()
    begin
        T1.Init(); T1.Id := 1; T1.Name := 'é'; T1.Insert();
        T1.Id := 2; T1.Insert();
        T1.Id := 3; T1.Insert();
        T2.Copy(T1, true);
    end;

    procedure FilterTemps()
    begin
        T1.SetRange(Id, 1, 3);
        T1.FilterGroup(2); T1.SetFilter(Name, '<>zz'); T1.FilterGroup(0);
        T1.SetCurrentKey(Id); T1.Ascending(false);
        T1.Get(2); T1.Mark(true);
    end;

    procedure InsertViaT2() begin T2.Id := 4; T2.Insert(); end;
    procedure CountT1(): Text begin exit(Format(T1.Count())); end;
    procedure DescribeT1(): Text
    begin
        exit(Format(T1.Count()) + '|' + T1.GetFilters() + '|' + Format(T1.Ascending()) + '|' + Format(T1.MarkedOnly()) + '|' + Format(T1.Id));
    end;
    // What a login writes into a base of committed rows: three new rows and one changed row of Row.
    procedure LoginWrites()
    var R: Record Row; i: Integer;
    begin
        for i := 100001 to 100003 do begin R.Init(); R.Id := i; R.Name := 'login'; R.Insert(); end;
        if R.Get(1) then begin R.Name := 'changed'; R.Modify(); end;
        Commit();
    end;
    procedure OtherDeleted() var O: Record Other; begin O.Id := 7; O.Insert(); O.Delete(); Commit(); end;
    procedure OtherEmptied() var O: Record Other; begin O.Id := 7; O.Insert(); O.DeleteAll(); Commit(); end;
    procedure FillDatabase() begin Rec.Id := 1; Rec.Name := 'é'; Rec.Insert(); Commit(); end;
    procedure Uncommitted() begin Rec.Id := 9; Rec.Insert(); end;
    procedure FillCollections() begin Items.Add(10); Items.Add(20); Dict.Add(1, 'a'); Dict.Add(2, 'é'); end;
    procedure ReadCollections(): Text
    begin
        exit(Format(Items.Count()) + Format(Items.Get(2)) + Format(Dict.Count()) + Dict.Get(2));
    end;
    procedure OpenRefs() begin Refs[1].GetTable(Rec); Refs[3].Open(50100, true); end;
    procedure Bind() begin BindSubscription(Sub1); end;
    procedure Fail() begin asserterror Error('boom'); end;
    procedure Draws(): Text
    begin
        exit(Format(Random(1000000)) + ',' + Format(Random(1000000)) + ',' + Format(Random(1000000)) + ',' + Format(CreateGuid()));
    end;
    procedure Reseed() begin Randomize(7); end;
    procedure MakeSequence() begin NumberSequence.Insert('S50', 5, 3); Commit(); end;
    procedure CommitAtSnapshot() begin CurrentTransactionType(TransactionType::Snapshot); Commit(); end;
    procedure Schedule() begin TaskScheduler.CreateTask(50101, 0, true); end;
    procedure ShareJson() var O: JsonObject; T: JsonToken; begin O.Add('k', 1); T := O.AsToken(); J.Add('o', O); V1 := O; V2 := T; end;
    procedure FillXml() begin XmlDocument.ReadFrom('<a/>', X); end;
    procedure InsertBlobTemp() begin TB.Id := 1; TB.Insert(); end;
    procedure WriteBlobTemp(): Text
    var O: OutStream; I: InStream; T: Text;
    begin
        TB.Data.CreateOutStream(O, TextEncoding::UTF8); O.WriteText('RT');
        TB.CalcFields(Data); TB.Data.CreateInStream(I, TextEncoding::UTF8); I.ReadText(T);
        exit(Format(TB.Data.HasValue()) + ':' + T);
    end;
    procedure NotedAndGone() var L: RecordRef; V: Variant; begin L.Open(50100); V := L; end;
    procedure NotedAndHeld() begin RR.Open(50100); V1 := RR; end;
    procedure WriteUtf16Byte() var O: OutStream; B: Byte; begin Rec.Id := 5; Rec.Data.CreateOutStream(O, TextEncoding::UTF16); B := 65; O.Write(B); Rec.Insert(); end;
    procedure ReadUtf16(): Text
    var R: Record Row; I: InStream; T: Text;
    begin
        R.Get(5); R.CalcFields(Data); R.Data.CreateInStream(I, TextEncoding::UTF16); I.Read(T); exit(T);
    end;
    // What a "System Initialization".OnAfterLogin subscriber of the corpus does in each session (G1sXaInstall.al:116-124,
    // G1sInstallSessionTests.al:87-105): a group 1 filter through a local record, which the session keeps.
    procedure SetGroup1() var R: Record Row; begin R.FilterGroup(1); R.SetFilter(Id, '>=3'); end;
    procedure CountGroup1(): Text var R: Record Row; begin exit(Format(R.Count())); end;
    procedure ReadAccent(): Text begin Rec.SetRange(Name, 'é'); T1.SetRange(Name, 'é'); exit(Format(Rec.Count()) + '|' + Format(T1.Count())); end;
}
// "CLS SI Arr" of ClearSharedCodeunitTempArrayShare.al (SIArrNever_ :736): a SingleInstance codeunit whose global array of
// temporary records shares element 1 through Copy(A[1], true), here with another SingleInstance codeunit's global.
codeunit 50104 ArrOwner
{
    SingleInstance = true;
    var A: array[2] of Record TRow temporary;
    procedure ShareA1(var R: Record TRow temporary) begin R.Copy(A[1], true); end;
    procedure ClearAllGlobals(): Text begin ClearAll(); exit('done'); end;
}
codeunit 50105 CopyKeeper
{
    SingleInstance = true;
    var Keep: Record TRow temporary;
    procedure Take() var O: Codeunit ArrOwner; begin O.ShareA1(Keep); end;
}
// An XmlNode global a login cleared, or that a SelectSingleNode found nothing for (al-builtins xml/emptied.rs).
codeunit 50106 XmlKeeper
{
    SingleInstance = true;
    var Cleared: XmlNode; Missing: XmlNode;
    procedure Leave()
    var D: XmlDocument;
    begin
        Clear(Cleared);
        XmlDocument.ReadFrom('<a/>', D);
        if D.SelectSingleNode('b', Missing) then;
    end;
    procedure ClearedIsText(): Boolean begin exit(Cleared.IsXmlText()); end;
    procedure ClearedIsDocument(): Boolean begin exit(Cleared.IsXmlDocument()); end;
    procedure MissingIsText(): Boolean begin exit(Missing.IsXmlText()); end;
    procedure MissingIsDocument(): Boolean begin exit(Missing.IsXmlDocument()); end;
}
"#;

/// A session on `SRC` and the indexes of its objects.
struct Fx {
    session: Session,
    keeper: usize,
    peer: usize,
    row: usize,
    other: usize,
}

fn fx() -> Fx {
    let l = al_testkit::compile(SRC);
    let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let at = |name: &str| engine.program.objects.iter().position(|o| o.name == name).expect(name);
    let (keeper, peer, row, other) = (at("Keeper"), at("Peer"), at("Row"), at("Other"));
    Fx {
        session: Session::new(engine),
        keeper,
        peer,
        row,
        other,
    }
}

impl Fx {
    /// Runs `routine` of Keeper on the session's single instance.
    fn run(&mut self, routine: &str) -> String {
        answer(&mut self.session, self.keeper, routine)
    }

    fn keeper_instance(&mut self) -> Rc<RefCell<Instance>> {
        self.session.codeunit_instance(self.keeper)
    }

    fn set(&mut self, global: &str, v: Value) {
        let at = slot(&self.session, self.keeper, global);
        self.keeper_instance().borrow_mut().globals[at] = v;
    }

    fn get(&mut self, global: &str) -> Value {
        get(&mut self.session, self.keeper, global)
    }

    /// A new Peer instance, held by nothing else.
    fn peer(&mut self) -> Rc<RefCell<Instance>> {
        self.session.instance(self.peer)
    }
}

fn slot(s: &Session, object: usize, name: &str) -> usize {
    s.engine.program.objects[object]
        .globals
        .iter()
        .position(|g| g.name == name)
        .unwrap_or_else(|| panic!("no global {name}"))
}

fn get(s: &mut Session, object: usize, name: &str) -> Value {
    let at = slot(s, object, name);
    s.codeunit_instance(object).borrow().globals[at].clone()
}

/// What `routine` answers, or what it refuses with (a read the notes refuse is an outcome to compare).
fn outcome(s: &mut Session, object: usize, routine: &str) -> String {
    match try_call(s, object, routine) {
        Ok(v) => format!("{v:?}"),
        Err(e) => format!("{e:?}"),
    }
}

/// What `routine` answers; a set-up routine that fails is a broken test.
fn answer(s: &mut Session, object: usize, routine: &str) -> String {
    match try_call(s, object, routine) {
        Ok(v) => format!("{v:?}"),
        Err(e) => panic!("{routine} failed: {e:?}"),
    }
}

fn try_call(s: &mut Session, object: usize, routine: &str) -> Result<Value, al_builtins::native::Signal> {
    let ri = s.engine.program.objects[object]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .unwrap_or_else(|| panic!("no routine {routine}"));
    let inst = s.codeunit_instance(object);
    s.call(object, ri, inst, vec![]).map(|(v, _)| v)
}

/// A new session of the engine: what a thaw is made into.
fn new_session(s: &Session) -> Session {
    Session::new(s.engine.clone())
}

/// The image of `s`, taken as the real caller does: after the company open's Commit (the SQL counters' "at rest" is the
/// last store operation being a Commit, `SqlCounters::left_inactive`).
fn image(s: &mut Session) -> LoginImage {
    s.commit_transaction();
    s.login_image(&crate::LoginBase::before_everything())
        .unwrap_or_else(|why| panic!("no image: {}", why.reason()))
}

fn thaw(s: &Session, image: &LoginImage) -> Session {
    let mut twin = new_session(s);
    twin.thaw_login_image(image).expect("a new session takes the image");
    twin
}

/// Freezes `s`, thaws into a twin and asserts the twin's state lines equal `s`'s, as `s` held them at the freeze: the
/// thaw puts the login's rows with a Commit on this thread, which moves the thread's store operation count that `s`'s SQL
/// counters compare with (`SqlCounters::left_inactive`); al-testrun thaws on a thread of its own.
fn round_trip(s: &mut Session) -> Session {
    let image = image(s);
    let ours = s.state_lines();
    let mut twin = thaw(s, &image);
    assert_eq!(ours, twin.state_lines());
    twin
}

/// The state lines without the SQL counters' line: whether they are comparable depends on the last store operation of the
/// thread, which another session of the test may have been.
fn lines_without_sql(s: &mut Session) -> Vec<String> {
    s.state_lines()
        .lines
        .into_iter()
        .filter(|l| !l.starts_with("sql "))
        .collect()
}

#[test]
fn a_new_session_round_trips_with_no_difference() {
    let mut f = fx();
    f.keeper_instance();
    round_trip(&mut f.session);
}

// The difference-only counters (`caught_errors`, `calls_made`) are no longer plain: the thaw keeps the target's own
// (`a_difference_only_counter_is_kept_from_the_target_and_not_rendered`).
#[test]
fn every_plain_field_the_login_may_change_comes_back() {
    let mut f = fx();
    f.run("Fail");
    f.run("MakeSequence");
    let s = &mut f.session;
    s.set_language(1031);
    s.work_date = Some(738_000);
    s.isolated_storage
        .insert(("a".into(), "k".into()), ("v".into(), true, false));
    s.isolated_committed
        .insert(("a".into(), "k".into()), ("v".into(), true, false));
    s.autoinc.insert(("t".into(), 3), crate::autoinc::Counter::new(17, 0));
    s.next_guid = 5;
    s.commits += 7;
    s.application_areas = "#All".into();
    s.next_row_version += 3;
    s.waited_ms = 1234;
    s.encrypted.insert("plain".into(), "cipher".into());
    s.tdd_reached.insert("stub".into());
    s.demo_written.note(18);
    let mut twin = round_trip(s);
    assert_eq!(twin.global_language(), 1031);
    assert_eq!(twin.work_date, Some(738_000));
    assert_eq!(twin.isolated_storage, s.isolated_storage);
    assert_eq!(twin.isolated_committed, s.isolated_committed);
    assert_eq!(twin.autoinc, s.autoinc);
    assert_eq!(twin.next_guid, 5);
    assert_eq!(twin.commits, s.commits);
    assert_eq!(twin.application_areas, "#All");
    assert_eq!(twin.next_row_version, s.next_row_version);
    assert_eq!(twin.waited_ms, 1234);
    assert_eq!(twin.encrypted, s.encrypted);
    assert_eq!(twin.tdd_reached, s.tdd_reached);
    assert_eq!(twin.demo_written, s.demo_written);
    assert_eq!(twin.sequences.len(), s.sequences.len());
    assert!(!s.sequences.is_empty());
    assert_eq!(format!("{:?}", twin.last_error), format!("{:?}", s.last_error));
    assert!(twin.last_error.message.contains("boom"));
    let _ = twin.state_lines();
}

#[test]
fn the_clock_and_the_random_sequence_go_on_as_in_the_original() {
    let mut f = fx();
    f.run("Reseed");
    f.run("Draws");
    let mut twin = round_trip(&mut f.session);
    let keeper = f.keeper;
    assert_eq!(
        (twin.clock_draws, twin.last_stamp, twin.clock_key),
        (f.session.clock_draws, f.session.last_stamp, f.session.clock_key)
    );
    let ours = outcome(&mut f.session, keeper, "Draws");
    let theirs = outcome(&mut twin, keeper, "Draws");
    assert_eq!(ours, theirs, "the next three Random draws and the next Guid");
    // `Randomize(n)` without a draw is kept too.
    let mut g = fx();
    g.run("Reseed");
    let mut twin = round_trip(&mut g.session);
    let ours = outcome(&mut g.session, g.keeper, "Draws");
    assert_eq!(ours, outcome(&mut twin, g.keeper, "Draws"));
}

#[test]
fn two_globals_holding_one_instance_thaw_as_one_instance() {
    let mut f = fx();
    let p = f.peer();
    f.set("A", Value::Codeunit(p.clone()));
    f.set("B", Value::Codeunit(p));
    let mut twin = round_trip(&mut f.session);
    let (Value::Codeunit(a), Value::Codeunit(b)) = (get(&mut twin, f.keeper, "A"), get(&mut twin, f.keeper, "B"))
    else {
        panic!("globals hold instances")
    };
    assert!(Rc::ptr_eq(&a, &b));
    let n = slot(&twin, f.peer, "N");
    a.borrow_mut().globals[n] = Value::Integer(9);
    assert!(matches!(b.borrow().globals[n], Value::Integer(9)));
}

#[test]
fn two_instances_that_hold_each_other_thaw_as_the_same_cycle() {
    let mut f = fx();
    let (p, q) = (f.peer(), f.peer());
    let back = slot(&f.session, f.peer, "Back");
    p.borrow_mut().globals[back] = Value::Codeunit(q.clone());
    q.borrow_mut().globals[back] = Value::Codeunit(p.clone());
    f.set("A", Value::Codeunit(p));
    drop(q);
    let mut twin = round_trip(&mut f.session);
    let Value::Codeunit(a) = get(&mut twin, f.keeper, "A") else {
        panic!("A holds an instance")
    };
    let Value::Codeunit(q) = a.borrow().globals[back].clone() else {
        panic!("Back holds an instance")
    };
    let Value::Codeunit(again) = q.borrow().globals[back].clone() else {
        panic!("Back holds an instance")
    };
    assert!(Rc::ptr_eq(&a, &again), "the cycle closes on the same instance");
}

fn record_of(v: Value) -> Rc<RefCell<al_builtins::value::RecordState>> {
    match v {
        Value::Record(r) => r,
        other => panic!("not a record: {other:?}"),
    }
}

#[test]
fn records_sharing_one_temporary_table_thaw_sharing_one_table() {
    let mut f = fx();
    f.run("FillTemps");
    let mut twin = round_trip(&mut f.session);
    assert_eq!(f.run("CountT1"), outcome(&mut twin, f.keeper, "CountT1"));
    answer(&mut twin, f.keeper, "InsertViaT2");
    let theirs = outcome(&mut twin, f.keeper, "CountT1");
    assert_ne!(
        theirs,
        f.run("CountT1"),
        "a row inserted through T2 of the twin is found through T1 of the twin"
    );
    assert_eq!(
        f.run("CountT1"),
        outcome(&mut new_twin_of_original(&mut f), f.keeper, "CountT1")
    );
}

/// A second thaw of a fresh image of `f`'s session (the original is not changed by what the twin did).
fn new_twin_of_original(f: &mut Fx) -> Session {
    let image = image(&mut f.session);
    thaw(&f.session, &image)
}

#[test]
fn a_temporary_table_keeps_its_rows_and_a_record_its_view() {
    let mut f = fx();
    f.run("FillTemps");
    f.run("FilterTemps");
    let mut twin = round_trip(&mut f.session);
    assert_eq!(f.run("DescribeT1"), outcome(&mut twin, f.keeper, "DescribeT1"));
    let (ours, theirs) = (record_of(f.get("T1")), record_of(get(&mut twin, f.keeper, "T1")));
    let (ours, theirs) = (ours.borrow(), theirs.borrow());
    assert_eq!(ours.filter_group, theirs.filter_group);
    assert_eq!(format!("{:?}", ours.filters), format!("{:?}", theirs.filters));
    assert_eq!(format!("{:?}", ours.marks), format!("{:?}", theirs.marks));
    assert_eq!(format!("{:?}", ours.position), format!("{:?}", theirs.position));
    assert_eq!(ours.key, theirs.key);
    assert_eq!(ours.ascending, theirs.ascending);
}

/// The SystemId of the row a buffer holds comes back with it, and the state lines tell two buffers apart that differ in it
/// only: the next Modify or Rename reads it (`records/changed_system_id.rs`).
#[test]
fn a_record_keeps_the_system_id_of_the_row_it_holds() {
    let mut f = fx();
    f.run("FillTemps");
    record_of(f.get("T1")).borrow_mut().row_id = None;
    let none = f.session.state_lines();
    record_of(f.get("T1")).borrow_mut().row_id = Some((3, [7; 16]));
    assert_ne!(none, f.session.state_lines());
    let mut twin = round_trip(&mut f.session);
    let theirs = record_of(get(&mut twin, f.keeper, "T1"));
    assert_eq!(theirs.borrow().row_id, Some((3, [7; 16])));
}

fn ref_array(v: Value) -> Rc<RefCell<Vec<Value>>> {
    match v {
        Value::Array(a) => a,
        other => panic!("not an array: {other:?}"),
    }
}

fn library_cell(v: &Value) -> &Rc<RefCell<LibraryValue>> {
    match v {
        Value::Library(_, c) => c,
        other => panic!("not a library value: {other:?}"),
    }
}

#[test]
fn a_recordref_array_round_trips_node_by_node() {
    let mut f = fx();
    f.run("FillDatabase");
    f.run("OpenRefs");
    // Two of the array's RecordRefs on one record.
    let arr = ref_array(f.get("Refs"));
    let first = arr.borrow()[0].clone();
    arr.borrow_mut()[1] = first;
    drop(arr);
    let mut twin = round_trip(&mut f.session);
    let arr = ref_array(get(&mut twin, f.keeper, "Refs"));
    let arr = arr.borrow();
    assert!(Rc::ptr_eq(library_cell(&arr[0]), library_cell(&arr[1])));
    assert!(!Rc::ptr_eq(library_cell(&arr[0]), library_cell(&arr[2])));
}

#[test]
fn a_binding_holds_the_thawn_instance_a_global_holds() {
    let mut f = fx();
    f.run("Bind");
    let mut twin = round_trip(&mut f.session);
    let Value::Codeunit(held) = get(&mut twin, f.keeper, "Sub1") else {
        panic!("Sub1 holds an instance")
    };
    let bound = twin
        .events
        .bindings
        .iter()
        .find_map(|b| b.instance.upgrade())
        .expect("a live binding");
    assert!(Rc::ptr_eq(&bound, &held));
}

#[test]
fn a_table_globals_set_two_records_share_stays_one_set() {
    let mut f = fx();
    let one = record_of(f.get("Rec"));
    let two = Rc::new(RefCell::new(one.borrow().working_copy()));
    let set = al_builtins::value::TableGlobals::new_shared();
    set.set_instance(f.row as u32, f.session.instance(f.row));
    one.borrow_mut().globals = set.share();
    two.borrow_mut().globals = set.share();
    drop(set);
    f.set("V1", Value::Record(one.clone()));
    f.set("V2", Value::Record(two));
    drop(one);
    let mut twin = round_trip(&mut f.session);
    let (a, b) = (
        record_of(get(&mut twin, f.keeper, "V1")),
        record_of(get(&mut twin, f.keeper, "V2")),
    );
    let (x, y) = (
        a.borrow().globals.instance(f.row as u32),
        b.borrow().globals.instance(f.row as u32),
    );
    assert!(Rc::ptr_eq(
        &x.expect("the set holds the table's instance"),
        &y.expect("and so does the other")
    ));
}

#[test]
fn two_slots_on_one_buffer_keep_their_own_saved_state() {
    let mut f = fx();
    let blob = al_builtins::stream::new_blob();
    let mut saved = blob.clone();
    saved.set_saved(true);
    f.set("V1", Value::Blob(saved));
    f.set("V2", Value::Blob(blob));
    let mut twin = round_trip(&mut f.session);
    let (Value::Blob(a), Value::Blob(b)) = (get(&mut twin, f.keeper, "V1"), get(&mut twin, f.keeper, "V2")) else {
        panic!("globals hold blobs")
    };
    assert!(Arc::ptr_eq(&a, &b));
    assert!(a.saved());
    assert!(!b.saved());
}

#[test]
fn a_blob_two_fields_share_stays_one_buffer() {
    let mut f = fx();
    let blob = al_builtins::stream::new_blob();
    blob.borrow_mut().bytes.push(7);
    f.set("V1", Value::Blob(blob.clone()));
    f.set("V2", Value::Blob(blob.clone()));
    // Only the two globals hold the buffer (a third owner is `HeldOutside`); a weak handle reads the original's later.
    let original = Arc::downgrade(&blob);
    drop(blob);
    let mut twin = round_trip(&mut f.session);
    let (Value::Blob(a), Value::Blob(b)) = (get(&mut twin, f.keeper, "V1"), get(&mut twin, f.keeper, "V2")) else {
        panic!("globals hold blobs")
    };
    assert!(Arc::ptr_eq(&a, &b));
    a.borrow_mut().bytes.push(8);
    assert_eq!(b.borrow().bytes, vec![7, 8]);
    let original = original.upgrade().expect("the session still holds its buffer");
    assert_eq!(
        original.borrow().bytes,
        vec![7],
        "the original's buffer is not the twin's"
    );
}

/// The globals V1 and V2 of the keeper, two Blobs.
fn blobs(s: &mut Session, keeper: usize) -> (al_builtins::stream::BlobRef, al_builtins::stream::BlobRef) {
    let (Value::Blob(a), Value::Blob(b)) = (get(s, keeper, "V1"), get(s, keeper, "V2")) else {
        panic!("globals hold blobs")
    };
    (a, b)
}

/// V2 has its own copy of V1's content, so a write into one flags the next look at the other (`blob_copies::own_content`):
/// inside one session, not across the original and its twins.
#[test]
fn a_write_into_a_blob_flags_only_the_copies_of_its_own_session() {
    use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
    let written = |b: &al_builtins::stream::BlobRef| b.borrow_mut().content_written();
    let looks = |s: &mut Session, keeper: usize| {
        clear_hits();
        let (a, b) = blobs(s, keeper);
        let _ = (a.borrow().bytes.len(), b.borrow().bytes.len());
        take_hits()
    };
    let mut f = fx();
    let blob = al_builtins::stream::new_blob();
    f.set("V2", Value::Blob(al_builtins::stream::own_content(&blob)));
    f.set("V1", Value::Blob(blob));
    let image = image(&mut f.session);
    written(&blobs(&mut f.session, f.keeper).0);
    let (mut first, mut second) = (thaw(&f.session, &image), thaw(&f.session, &image));
    assert_eq!(looks(&mut first, f.keeper), [], "after a write in the original");
    written(&blobs(&mut first, f.keeper).0);
    assert_eq!(looks(&mut second, f.keeper), [], "after a write in the other twin");
    assert_eq!(
        looks(&mut first, f.keeper),
        [Assumption::BlobCompareRecordStates],
        "after its own write"
    );
}

fn media_object() -> al_builtins::media::MediaObject {
    al_builtins::media::MediaObject {
        bytes: vec![1, 2, 3],
        mime: "image/png".into(),
        description: "d".into(),
        file_name: String::new(),
        file_column: None,
        width: 0,
        height: 0,
        pending: None,
        stream_call: None,
        logo_icon: None,
    }
}

/// A followed row whose new version is in doubt stays so, and the rows of the batch stay certain (al-runner issue 10598).
#[test]
fn a_rewritten_row_of_an_insert_batch_is_kept() {
    let mut f = fx();
    f.session.tx.followed = crate::records::FollowedRows::with_a_rewritten_row();
    let image = image(&mut f.session);
    let twin = thaw(&f.session, &image);
    let doubt = |version| twin.tx.followed.of(7, &None, version).map(|b| b.doubt);
    assert_eq!(doubt(12), Some(true));
    assert_eq!((doubt(6), doubt(8), doubt(9)), (Some(false), Some(false), None));
}

#[test]
fn media_and_event_counts_are_written_into_the_sessions_own_cells() {
    let mut f = fx();
    f.session.media.objects.borrow_mut().insert([1; 16], media_object());
    f.session.events.event_stats.calls.borrow_mut().insert((0, 0), 3);
    f.session.events.event_stats.active.borrow_mut().insert(1, 2);
    let image = image(&mut f.session);
    let mut twin = new_session(&f.session);
    let (objects, stats) = (Rc::as_ptr(&twin.media.objects), Rc::as_ptr(&twin.events.event_stats));
    let ours = f.session.state_lines();
    twin.thaw_login_image(&image).expect("a new session takes the image");
    assert_eq!(Rc::as_ptr(&twin.media.objects), objects, "the session's own cell");
    assert_eq!(Rc::as_ptr(&twin.events.event_stats), stats, "the session's own cell");
    assert_eq!(
        twin.media.objects.borrow().get(&[1; 16]).map(|m| m.bytes.clone()),
        Some(vec![1, 2, 3])
    );
    assert_eq!(twin.events.event_stats.calls.borrow().get(&(0, 0)), Some(&3));
    assert_eq!(twin.events.event_stats.active.borrow().get(&1), Some(&2));
    assert_eq!(ours, twin.state_lines());
}

#[test]
fn two_thaws_of_one_image_share_nothing() {
    let mut f = fx();
    let p = f.peer();
    f.set("A", Value::Codeunit(p));
    f.run("FillTemps");
    let image = image(&mut f.session);
    let mut one = thaw(&f.session, &image);
    let mut two = thaw(&f.session, &image);
    let before = lines_without_sql(&mut two);
    // A global, a temporary row and a media object change in the first twin only.
    let Value::Codeunit(a) = get(&mut one, f.keeper, "A") else {
        panic!("A holds an instance")
    };
    let n = slot(&one, f.peer, "N");
    a.borrow_mut().globals[n] = Value::Integer(5);
    answer(&mut one, f.keeper, "InsertViaT2");
    one.media.objects.borrow_mut().insert([2; 16], media_object());
    assert_ne!(lines_without_sql(&mut one), before);
    assert_eq!(lines_without_sql(&mut two), before);
    assert_eq!(lines_without_sql(&mut f.session), before);
}

#[test]
fn the_image_is_send_and_sync_and_thaws_on_another_thread() {
    let mut f = fx();
    let p = f.peer();
    f.set("A", Value::Codeunit(p));
    f.run("FillTemps");
    let image = Arc::new(image(&mut f.session));
    let (engine, expected) = (f.session.engine.clone(), f.session.state_lines().lines);
    let (got, noted) = std::thread::spawn(move || {
        let mut s = Session::new(engine);
        let before = al_builtins::instance_cycles::noted();
        s.thaw_login_image(&image).expect("a new session takes the image");
        (s.state_lines().lines, al_builtins::instance_cycles::noted() - before)
    })
    .join()
    .unwrap();
    assert_eq!(got, expected);
    assert!(noted > 0, "the thawn instances are noted on the thread that made them");
}

#[test]
fn a_text_outside_ascii_in_a_row_reads_the_same_after_the_thaw() {
    let mut f = fx();
    f.run("FillDatabase");
    f.run("FillTemps");
    let mut twin = round_trip(&mut f.session);
    // The same result or the same refusal, for a table and for a temporary table that hold `é`.
    let ours = outcome(&mut f.session, f.keeper, "ReadAccent");
    assert_eq!(ours, outcome(&mut twin, f.keeper, "ReadAccent"));
}

#[test]
fn a_shared_instance_thawn_as_two_is_caught() {
    let mut f = fx();
    let p = f.peer();
    f.set("A", Value::Codeunit(p.clone()));
    f.set("B", Value::Codeunit(p));
    let mut image = image(&mut f.session);
    assert!(image.split_first_shared_instance(), "an instance with two references");
    let (mut ours, mut theirs) = (f.session.state_lines(), thaw(&f.session, &image).state_lines());
    assert_ne!(ours, theirs);
    let at = ours
        .lines
        .iter()
        .zip(&theirs.lines)
        .position(|(a, b)| a != b)
        .expect("a differing line");
    assert!(
        ours.lines[at].contains("instance") || theirs.lines[at].contains("instance"),
        "{}",
        ours.lines[at]
    );
    ours.lines.clear();
    theirs.lines.clear();
}

#[test]
fn a_field_the_image_forgets_is_caught() {
    let mut f = fx();
    f.session.clock_draws = 4;
    let mut image = image(&mut f.session);
    image.forget_clock_draws();
    let (ours, theirs) = (f.session.state_lines(), thaw(&f.session, &image).state_lines());
    assert_ne!(ours, theirs);
    let at = ours
        .lines
        .iter()
        .zip(&theirs.lines)
        .position(|(a, b)| a != b)
        .expect("a differing line");
    assert!(ours.lines[at].starts_with("counters"), "{}", ours.lines[at]);
}

fn refused(f: &mut Fx) -> NotImaged {
    f.session.commit_transaction();
    refused_as_it_is(f)
}

/// [`refused`] without the Commit: what an uncommitted change does to the freeze.
fn refused_as_it_is(f: &mut Fx) -> NotImaged {
    match f.session.login_image(&crate::LoginBase::before_everything()) {
        Ok(_) => panic!("an image was made"),
        Err(why) => why,
    }
}

#[test]
fn a_value_with_no_exact_form_refuses_with_its_path() {
    let mut f = fx();
    let stream = Value::Library(
        LibraryKind::InStream,
        Rc::new(RefCell::new(LibraryValue::InStream(
            al_builtins::stream::InState::snapshot(b"zq9".to_vec(), Default::default()),
        ))),
    );
    f.set("Strm", stream);
    match refused(&mut f) {
        NotImaged::Value { path, what } => {
            assert!(path.starts_with("codeunit 50100 global "), "{path}");
            assert!(!path.contains("zq9") && !what.contains("zq9"), "no value in the reason");
        }
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_deferred_shape_refuses_with_its_own_reason() {
    let mut f = fx();
    f.run("FillXml");
    match refused(&mut f) {
        NotImaged::Value { what, .. } => assert!(what.contains("(deferred)"), "{what}"),
        other => panic!("{other:?}"),
    }
}

/// Two Json variable objects on one node, one of them never used, and an object whose node sits in another variable's tree
/// are imaged as they are: the twin's variables share what the original's shared.
#[test]
fn json_variables_on_one_node_are_imaged() {
    let mut f = fx();
    let empty = Value::Library(LibraryKind::JsonObject, Rc::new(RefCell::new(LibraryValue::Empty)));
    f.set("V1", al_builtins::json::array_element_copy(&empty));
    f.set("V2", empty);
    round_trip(&mut f.session);
    f.run("ShareJson");
    let mut twin = round_trip(&mut f.session);
    let node = |v: Value| match v {
        Value::Library(_, cell) => al_builtins::json::node_handle(&cell),
        other => panic!("{other:?}"),
    };
    let mut at = |g: &str| node(get(&mut twin, f.keeper, g));
    assert!(Rc::ptr_eq(&at("V1"), &at("V2")));
    let whole = at("J");
    let whole = whole.borrow();
    assert!(
        matches!(&*whole, LibraryValue::Json(c) if matches!(&c.node, al_builtins::json::JsonNode::Object(k) if Rc::ptr_eq(&k[0].1, &at("V1"))))
    );
}

#[test]
fn a_handle_held_outside_the_globals_refuses() {
    let mut f = fx();
    let held = f.get("Rec");
    assert!(matches!(refused(&mut f), NotImaged::HeldOutside { .. }));
    drop(held);
    f.session
        .login_image(&crate::LoginBase::before_everything())
        .unwrap_or_else(|why| panic!("{}", why.reason()));
}

// The run's one login on the TestRunnerHub sets a group 1 filter in the corpus (al-testrun runtime/held_login.rs `thaw_held`): the image
// carries it, and a later session reads it as the login's session does (here: the read another record's filter makes is
// refused in both, corpus:"REC FG1 Other Variable" measures no Count).
#[test]
fn a_group_1_filter_the_login_set_comes_back() {
    let mut f = fx();
    f.run("FillDatabase");
    f.run("SetGroup1");
    let mut twin = round_trip(&mut f.session);
    let ours = outcome(&mut f.session, f.keeper, "CountGroup1");
    let group1 = |s: &mut Session| s.state_lines().lines.into_iter().find(|l| l.starts_with("group1 "));
    assert_ne!(
        group1(&mut twin),
        group1(&mut new_session(&f.session)),
        "the twin holds the entry"
    );
    assert_eq!(outcome(&mut twin, f.keeper, "CountGroup1"), ours);
}

// What the image does not take of the group 1 state refuses it (a worker's session here), and a session with a group 1
// entry is no thaw target: the thaw writes the entries only.
#[test]
fn group_1_state_beyond_plain_entries_refuses_the_image_and_the_target() {
    let mut f = fx();
    let _parked = f.session.global_group1.enter_worker();
    assert_eq!(refused(&mut f), NotImaged::Field("global_group1"));
    let mut g = fx();
    g.run("SetGroup1");
    assert_eq!(g.session.thaw_target_why(), Some("global_group1"));
}

#[test]
fn a_session_that_is_not_at_rest_or_holds_refused_state_says_which() {
    let mut f = fx();
    f.keeper_instance();
    f.session.tx.try_depth = 1;
    assert!(matches!(
        refused(&mut f),
        NotImaged::NotAtRest(_) | NotImaged::Field("tx.try_depth")
    ));
    f.session.tx.try_depth = 0;
    f.run("Schedule");
    assert_eq!(refused(&mut f), NotImaged::Field("tasks"));
    let mut g = fx();
    g.run("Uncommitted");
    assert!(matches!(refused_as_it_is(&mut g), NotImaged::Rows(_)));
}

#[test]
fn the_render_takes_every_value_the_image_takes() {
    let mut f = fx();
    let (p, q) = (f.peer(), f.peer());
    let back = slot(&f.session, f.peer, "Back");
    p.borrow_mut().globals[back] = Value::Codeunit(q.clone());
    q.borrow_mut().globals[back] = Value::Codeunit(p.clone());
    f.set("A", Value::Codeunit(p));
    drop(q);
    f.run("FillDatabase");
    f.run("FillTemps");
    f.run("FilterTemps");
    f.run("FillCollections");
    f.run("OpenRefs");
    f.run("Bind");
    let blob = al_builtins::stream::new_blob();
    f.set("V1", Value::Blob(blob.clone()));
    f.set("V2", Value::Blob(blob));
    let image = image(&mut f.session);
    let lines = f.session.state_lines();
    assert!(
        lines.opaque.is_empty(),
        "the check compares what the image restores: {:?}",
        lines.opaque
    );
    let mut twin = thaw(&f.session, &image);
    assert_eq!(twin.state_lines(), lines);
    assert_eq!(
        f.run("ReadCollections"),
        outcome(&mut twin, f.keeper, "ReadCollections")
    );
}

// The starts' caps ask every kept image for its bytes on each session (`login_start.rs` `State::bytes`), so the walk over
// the nodes is made once: a node added after the first answer does not change it (an image is never changed after it is
// made; the test plants the node to show the answer is kept).
#[test]
fn the_kept_bytes_are_measured_once() {
    let mut f = fx();
    f.run("FillTemps");
    let mut image = image(&mut f.session);
    let first = image.kept_bytes();
    image.arena.nodes.push(arena::Node::Array(Vec::new()));
    assert_eq!(image.kept_bytes(), first);
}

#[test]
fn the_size_counts_what_the_image_holds() {
    let mut f = fx();
    let p = f.peer();
    f.set("A", Value::Codeunit(p));
    f.run("FillTemps");
    let size = image(&mut f.session).size();
    // Keeper, its three codeunit globals (A is the Peer set below, B and Sub1 are new instances) and the Peer's own `Back`.
    assert_eq!(size.instances, 5);
    // T1 and T2 share one table; TB, the temporary record of a table with a Blob field, is a second one (no rows).
    assert_eq!(size.temp_tables, 2);
    assert_eq!(size.temp_rows, 3);
    assert!(size.rows_bytes + size.state_bytes <= size.kept_bytes);
    assert!(size.nodes >= size.instances + size.temp_tables);
}

// A temporary record of a table with a Blob field, after an Insert from AL while its Blob is empty, is imaged: the token's
// empty-Blob insert note goes with the table, so the twin's next Blob write behaves as the original's.
#[test]
fn a_temporary_record_with_a_blob_field_inserted_from_al_round_trips() {
    let mut f = fx();
    f.run("InsertBlobTemp");
    let mut twin = round_trip(&mut f.session);
    let ours = f.run("WriteBlobTemp");
    assert_eq!(ours, outcome(&mut twin, f.keeper, "WriteBlobTemp"));
}

// RecordRef handles a Variant took are noted by the session; a session whose noted handles are all gone is imaged, and
// one whose noted handle a global still holds is not.
#[test]
fn noted_recordref_handles_that_are_gone_do_not_refuse_and_held_ones_do() {
    let mut f = fx();
    f.run("NotedAndGone");
    round_trip(&mut f.session);
    let mut g = fx();
    g.run("NotedAndHeld");
    assert_eq!(refused(&mut g), NotImaged::Field("variant_refs"));
}

#[test]
fn a_session_not_at_rest_names_the_first_field_of_the_rule_that_does_not_hold() {
    let mut f = fx();
    f.keeper_instance();
    f.session.company_build = true;
    let why = refused(&mut f);
    assert_eq!(why, NotImaged::NotAtRest("company_build"));
    assert_eq!(why.reason(), "not at rest: company_build");
    // Two fields: the first in the rule's order is named.
    f.session.install_scope = true;
    assert_eq!(refused(&mut f), NotImaged::NotAtRest("install_scope"));
}

/// The Blob buffer of field `Data` of the committed row `id` of table Row: the store's own buffer, not a copy.
fn committed_blob(s: &mut Session, row_table: usize, id: i32) -> al_builtins::stream::BlobRef {
    let tables = s.store_mut().export_committed().expect("plain rows");
    (tables.iter().filter(|t| t.object as usize == row_table))
        .flat_map(|t| &t.rows)
        .find_map(|(_, row)| match (&row[0], &row[2]) {
            (Value::Integer(i), Value::Blob(b)) if *i == id => Some(b.clone()),
            _ => None,
        })
        .expect("the committed row")
}

// A committed row's Blob that `write_bytes` filled on a new buffer (a test-data row, al-vm
// `testdata.rs`) holds `written_base = Some([])` and `content_edits = 1`, and the twin's row held `None` and 0. The image
// carries every field of the buffer exactly, so the round trip stays a proof; here each field the bytes form left out is
// set apart from its default.
#[test]
fn a_committed_row_blob_keeps_every_buffer_field() {
    use al_builtins::stream::{AssignedWrite, Encoding};
    let mut f = fx();
    f.run("FillDatabase");
    let blob = committed_blob(&mut f.session, f.row, 1);
    {
        let mut b = blob.borrow_mut();
        b.bytes = vec![b'x'; 168];
        b.write_pos = 168;
        b.loaded = false;
        b.fetched = false;
        b.refetch = true;
        b.persisted = true;
        b.temp_row = true;
        b.db_row = true;
        b.first_write_truncates = true;
        b.written = true;
        b.written_base = Some(Vec::new());
        b.content_edits = 1;
        b.uncompressed = true;
        b.render_pending = Some("a report".into());
        b.inserted = true;
        b.temp_inserted = true;
        b.file = true;
        b.dotnet_view = 3;
        b.assigned_unsaved = true;
        b.assigned_write = AssignedWrite::Unmeasured;
        b.unread_content = true;
        b.utf16_binary = true;
        b.unicode_read = Some(Encoding::Utf16);
        b.line_breaks = al_builtins::stream_line_breaks::LineBreakHistory::cleared(5);
        b.line_breaks.in_creates = 2;
        b.line_breaks.in_uses = 4;
    }
    let ours = format!("{:?}", *committed_blob(&mut f.session, f.row, 1).borrow());
    assert!(
        ours.contains("written_base: Some([])"),
        "the store's own buffer: {ours}"
    );
    let image = image(&mut f.session);
    let mut twin = thaw(&f.session, &image);
    assert_eq!(format!("{:?}", *committed_blob(&mut twin, f.row, 1).borrow()), ours);
}

// What AL sees of a field the bytes form left out: a UTF-16 Read(Text) of bytes a Write of a Byte put through a UTF-16
// OutStream is refused (`BlobBuf::utf16_binary`, stream_read_len.rs `utf16`; corpus:"LT PnE Stream Read"/TO_ReadText_NonAscii_NoTerminator); a Get hands
// out the row's mark with the copy (`copy_blob`), so the twin refuses as the original does.
#[test]
fn a_committed_row_blob_mark_refuses_in_the_twin_as_in_the_original() {
    let mut f = fx();
    f.run("WriteUtf16Byte");
    let image = image(&mut f.session);
    let mut twin = thaw(&f.session, &image);
    let ours = outcome(&mut f.session, f.keeper, "ReadUtf16");
    assert!(ours.contains("UTF-16"), "the original refuses: {ours}");
    assert_eq!(outcome(&mut twin, f.keeper, "ReadUtf16"), ours);
}

// Al-runner issue 8211: the rows of a start as a delta over the session's own starting store, the base shape, the target
// rule and the kept bytes.

/// Puts committed rows with ids `ids` into table `object` of `s`: the base a login starts from.
fn put_rows(s: &mut Session, object: usize, ids: std::ops::Range<i32>) {
    use al_data::Store;
    let table = s.engine.tables[object].clone().expect("a table");
    let cx = al_data::AccessContext {
        company: s.access_company().into(),
        user: s.user_id().into(),
    };
    for id in ids {
        let mut row: Vec<Value> = table.fields.iter().map(|f| Value::default_for(&f.ty)).collect();
        row[0] = Value::Integer(id);
        assert!(s.store_mut().insert(&cx, &table, row).is_ok());
    }
    s.commit_transaction();
}

/// Every committed row of table `object` of `s`, one line each, in key order.
fn table_rows(s: &mut Session, object: usize) -> Vec<String> {
    let tables = s.store_mut().export_committed().expect("plain rows");
    (tables.iter().filter(|t| t.object as usize == object))
        .flat_map(|t| &t.rows)
        .map(|(_, row)| format!("{row:?}"))
        .collect()
}

/// The image of `s` after its login, with the store the login started from taken before it as `base`.
fn image_after(s: &mut Session, base: &crate::LoginBase) -> LoginImage {
    s.commit_transaction();
    s.login_image(base)
        .unwrap_or_else(|why| panic!("no image: {}", why.reason()))
}

// A guard: a thaw into a session that holds the same starting store as the original
// did before its login (the replay's target) leaves it equal to the original: the state lines and the rows of the table
// The login wrote. The thaw puts the row delta over the target's own store.
#[test]
fn a_thaw_in_place_into_a_session_before_its_login_equals_the_original() {
    let mut f = fx();
    put_rows(&mut f.session, f.row, 1..6);
    let mut target = new_session(&f.session);
    put_rows(&mut target, f.row, 1..6);
    let base = f.session.login_base();
    f.run("LoginWrites");
    let image = image_after(&mut f.session, &base);
    target.thaw_login_image(&image).expect("a new session takes the image");
    assert_eq!(lines_without_sql(&mut f.session), lines_without_sql(&mut target));
    let (ours, theirs) = (table_rows(&mut f.session, f.row), table_rows(&mut target, f.row));
    assert_eq!(ours.len(), 5 + 3, "the base and the login's three new rows");
    assert_eq!(ours, theirs);
}

/// The `kept_bytes` of the image of a session whose base holds `n` committed rows of Row and whose login writes the same
/// three new rows and one changed row (`LoginWrites`) whatever `n` is.
fn kept_after_login(n: i32) -> u64 {
    let mut f = fx();
    put_rows(&mut f.session, f.row, 1..n + 1);
    let base = f.session.login_base();
    f.run("LoginWrites");
    image_after(&mut f.session, &base).kept_bytes()
}

// What a start keeps of the rows is the login's own, not the whole store: a base of 2,000 rows does not make the image
// Larger than a base of 20 (the row delta).
#[test]
fn the_image_keeps_only_the_rows_the_login_wrote() {
    let (small, big) = (kept_after_login(20), kept_after_login(2000));
    assert!(small > 0, "kept_bytes counts what the image holds: {small}");
    assert!(
        big.abs_diff(small) < 1024,
        "a base of 2,000 rows keeps {big} bytes, one of 20 keeps {small}: the rows of the base are not the image's"
    );
}

// A row of a table the login did not write stays as the target has it: the target holds a row the original never had, in
// A table the login did not touch, and the thaw does not remove it (better than the full store where the key is short).
#[test]
fn a_thaw_leaves_a_row_the_login_did_not_write_as_the_target_has_it() {
    let mut f = fx();
    put_rows(&mut f.session, f.row, 1..6);
    let mut target = new_session(&f.session);
    put_rows(&mut target, f.row, 1..6);
    put_rows(&mut target, f.other, 7..8);
    let base = f.session.login_base();
    f.run("LoginWrites");
    let image = image_after(&mut f.session, &base);
    target.thaw_login_image(&image).expect("a new session takes the image");
    assert_eq!(
        table_rows(&mut target, f.other).len(),
        1,
        "the target's row of a table the login did not write"
    );
    assert_eq!(table_rows(&mut target, f.row), table_rows(&mut f.session, f.row));
}

// Two stores that hold the same rows can still differ in what a row delta assumes: an empty table entry is not an absent
// Table, an emptied mark is a state of its own (`BaseShape`).
#[test]
fn the_base_shape_names_an_empty_entry_and_an_emptied_mark() {
    let mut deleted = fx();
    deleted.run("OtherDeleted");
    let mut emptied = fx();
    emptied.run("OtherEmptied");
    let absent = fx();
    assert_ne!(
        deleted.session.base_shape(),
        absent.session.base_shape(),
        "an empty table entry is not an absent table"
    );
    assert_ne!(
        deleted.session.base_shape(),
        emptied.session.base_shape(),
        "a table emptied by DeleteAll is marked"
    );
    assert!(!emptied.session.base_shape().marks.emptied.is_empty());
}

// A company deleted with its rows takes the rows the database holds in it (`MemStore::drop_company`), which no row shows:
// two stores with the same rows differ in it, and a row delta put on the one assumes the other's reads (maintainer's
// review of al-runner PR 8665).
#[test]
fn the_base_shape_names_a_deleted_company() {
    let mut deleted = fx();
    deleted.session.store.drop_company("Other");
    deleted.session.commit_transaction();
    let fresh = fx();
    assert_ne!(deleted.session.base_shape(), fresh.session.base_shape());
}

// The image keeps the shape of the store its login started from, so a replay can compare it with the target's.
#[test]
fn the_image_keeps_the_base_shape_it_started_from() {
    let mut f = fx();
    put_rows(&mut f.session, f.row, 1..4);
    let before = f.session.base_shape();
    assert!(!before.tables.is_empty(), "a base with rows has a shape: {before:?}");
    let base = f.session.login_base();
    f.run("LoginWrites");
    let image = image_after(&mut f.session, &base);
    assert_eq!(image.base_shape(), &before);
}

// The thaw's target rule, with the name of what keeps a session from taking a start: the first field of the `at_rest`
// Rule or of the `refuse` class that does not hold a new session's value.
#[test]
fn thaw_target_why_names_what_keeps_a_session_from_a_start() {
    let f = fx();
    assert_eq!(f.session.thaw_target_why(), None, "a new session is a target");
    let mut s = new_session(&f.session);
    s.enable_coverage();
    assert_eq!(s.thaw_target_why(), Some("coverage"));
    // The impact trace (`--affected`): a held login is not thawed, so the login runs in the session and its trace
    // lands in the record of the session's codeunit.
    let mut s = new_session(&f.session);
    s.enable_impact_trace();
    assert_eq!(s.thaw_target_why(), Some("coverage"));
    let mut s = new_session(&f.session);
    s.trace_faults(true);
    assert_eq!(s.thaw_target_why(), Some("fault_trace"));
    // An uncaught test-ending error: `error_finals`, a field of the `at_rest` rule.
    let mut s = new_session(&f.session);
    s.error_finals = Some(Vec::new());
    assert_eq!(s.thaw_target_why(), Some("error_finals"));
    let mut s = new_session(&f.session);
    s.company_build = true;
    assert_eq!(s.thaw_target_why(), Some("company_build"));
    // An access watch on the store would see the thaw's writes.
    let mut s = new_session(&f.session);
    s.store_mut().watch(std::collections::BTreeSet::from([f.row as u32]));
    assert!(
        s.thaw_target_why().is_some(),
        "a store watch keeps a session from a start"
    );
}

// The cell tap (`--junit`, `--cell-report`) is report only and set from the run's flags: a login whose tap recorded
// nothing is imaged, a target with the tap on takes the image and keeps its own tap. A tap that recorded a cell still
// refuses the image, and install code is still held to a tap that is off (`install_left`).
#[test]
fn a_cell_tap_that_recorded_nothing_is_imaged_and_the_target_keeps_its_own() {
    let mut f = fx();
    f.run("FillDatabase");
    f.session.enable_cell_tap();
    let image = image(&mut f.session);
    let mut target = new_session(&f.session);
    target.enable_cell_tap();
    assert_eq!(target.thaw_target_why(), None);
    target
        .thaw_login_image(&image)
        .expect("a target with the tap on takes the image");
    assert!(target.coverage.cells.is_some(), "the target keeps its tap");
    assert_eq!(target.install_refused_field(), Some("coverage"));
    let mut g = fx();
    g.session.enable_cell_tap();
    g.session.coverage.cells.as_mut().expect("on").record.expected = 1;
    assert_eq!(refused(&mut g), NotImaged::Field("coverage"));
}

// A record node's vectors (its field values, its filters) count in the image's kept bytes, so the number is no longer a
// Lower bound: a record whose field holds a 10 KB text keeps more than 10,000 bytes.
#[test]
fn the_kept_bytes_count_a_record_nodes_vectors() {
    let mut f = fx();
    f.keeper_instance();
    record_of(f.get("Rec")).borrow_mut().fields[1] = Value::Text("x".repeat(10_000).into());
    let size = image(&mut f.session).size();
    assert!(size.kept_bytes > 10_000, "kept_bytes {}", size.kept_bytes);
}

// The size counts the nodes per kind (names from `NODE_KINDS`, no value).
#[test]
fn the_size_counts_nodes_per_kind() {
    let mut f = fx();
    let p = f.peer();
    f.set("A", Value::Codeunit(p));
    f.run("FillTemps");
    let size = image(&mut f.session).size();
    let of = |kind: &str| {
        let at = crate::login_image::NODE_KINDS
            .iter()
            .position(|k| *k == kind)
            .expect(kind);
        size.kinds[at].count
    };
    assert_eq!(of("instance"), size.instances);
    assert_eq!(of("temporary table"), size.temp_tables);
    assert!(of("record") >= 2, "T1 and T2 are record nodes: {size:?}");
    assert_eq!(size.kinds.iter().map(|k| k.count).sum::<usize>(), size.nodes);
}

// A count read only as a difference around one call (`counter` class: `calls_made`,
// `caught_errors`, `writes`, `rollbacks`) is not imaged: the thaw keeps the target's own, and no state line renders it.
#[test]
fn a_difference_only_counter_is_kept_from_the_target_and_not_rendered() {
    let mut f = fx();
    f.session.calls_made = 9;
    f.session.writes.delete();
    let image = image(&mut f.session);
    let mut target = new_session(&f.session);
    target.calls_made = 5;
    target.writes.write();
    target.thaw_login_image(&image).expect("a new session takes the image");
    assert_eq!((target.calls_made, target.writes.mark()), (5, (1, 0)));
    let lines = target.state_lines().lines;
    for name in ["calls_made", "caught_errors", "writes", "rollbacks"] {
        assert!(
            !lines.iter().any(|l| l.starts_with(&format!("field.{name} "))),
            "{name}"
        );
    }
}

// A thaw into a session that is not a new one at rest (a call runs in it, it holds state the image requires as new, or
// it is of another engine) is refused, not a panic, and leaves the session as it was: its caller runs the login in it
// instead (issue 8211).
#[test]
fn a_thaw_into_a_session_that_is_not_new_refuses_and_leaves_it_as_it_was() {
    let mut f = fx();
    f.run("FillDatabase");
    f.run("FillCollections");
    let image = image(&mut f.session);
    let rec = record_of(f.get("Rec"));
    type Plant = Box<dyn Fn(&mut Session)>;
    let plants: [(Plant, &str); 7] = [
        (Box::new(|s| s.depth = 1), "depth"),
        (Box::new(|s| s.sessions_started = 1), "sessions_started"),
        (Box::new(|s| s.fault_trace = true), "fault_trace"),
        // The transaction, event and UI facts and the Temp Blob fields, which the thaw does not write.
        (Box::new(|s| s.tx.try_depth = 1), "tx.try_depth"),
        (
            Box::new(|s| s.events.next_var_codeunits.push(None)),
            "events.next_var_codeunits",
        ),
        (Box::new(|s| s.ui_state.page_handler_depth = 1), "ui_state"),
        (
            Box::new(move |s| s.temp_blob_impl_fields.note_all(&[(rec.clone(), 1)])),
            "temp_blob_impl_fields",
        ),
    ];
    for (plant, field) in plants {
        let mut target = new_session(&f.session);
        plant(&mut target);
        let rows = |s: &mut Session| format!("{:?}", s.store_mut().export_committed());
        let before = (target.state_lines().lines, rows(&mut target));
        assert_eq!(target.thaw_login_image(&image), Err(NotThawed::Target(field)));
        assert_eq!((target.state_lines().lines, rows(&mut target)), before, "{field}");
    }
    let mut other = fx().session;
    let before = other.state_lines().lines;
    assert_eq!(other.thaw_login_image(&image), Err(NotThawed::Engine));
    assert_eq!(other.state_lines().lines, before);
}

// A target whose store does not hold a table the login changed row by row (another base than the start's; the replay's
// gate compares the base shapes first) does not take the image: the thaw refuses before it changes anything, and the
// target runs its login instead (issue 8211).
#[test]
fn a_thaw_onto_a_store_without_the_tables_the_login_changed_refuses() {
    let mut f = fx();
    put_rows(&mut f.session, f.row, 1..6);
    let base = f.session.login_base();
    f.run("LoginWrites");
    let image = image_after(&mut f.session, &base);
    let mut target = new_session(&f.session);
    let before = (lines_without_sql(&mut target), table_rows(&mut target, f.row));
    assert_eq!(target.thaw_login_image(&image), Err(NotThawed::Rows));
    assert_eq!((lines_without_sql(&mut target), table_rows(&mut target, f.row)), before);
}

/// The image's own data, broken one way per entry: an xRec chain that is a cycle, a set that is the xRec set of two
/// sets, a singleton that names a node of another kind, and one that names no node.
fn broken_images(f: &mut Fx) -> Vec<(LoginImage, &'static str)> {
    use arena::{Node, NodeId};
    let kinds: [&'static str; 4] = ["xRec cycle", "xRec of two", "kind", "range"];
    (kinds.into_iter())
        .map(|how| {
            let mut image = image(&mut f.session);
            assert!(
                !image.singletons.is_empty(),
                "the image holds a SingleInstance codeunit"
            );
            let nodes = &mut image.arena.nodes;
            let next = |nodes: &Vec<Node>, k: u32| NodeId(nodes.len() as u32 + k);
            match how {
                "xRec cycle" => {
                    let (a, b) = (next(nodes, 0), next(nodes, 1));
                    nodes.push(Node::Globals {
                        instances: Vec::new(),
                        xrec: Some(b),
                    });
                    nodes.push(Node::Globals {
                        instances: Vec::new(),
                        xrec: Some(a),
                    });
                }
                "xRec of two" => {
                    let child = next(nodes, 0);
                    nodes.push(Node::Globals {
                        instances: Vec::new(),
                        xrec: None,
                    });
                    nodes.push(Node::Globals {
                        instances: Vec::new(),
                        xrec: Some(child),
                    });
                    nodes.push(Node::Globals {
                        instances: Vec::new(),
                        xrec: Some(child),
                    });
                }
                "kind" => {
                    let array = next(nodes, 0);
                    nodes.push(Node::Array(Vec::new()));
                    image.singletons[0].1 = array;
                }
                _ => image.singletons[0].1 = next(nodes, 5),
            }
            (image, how)
        })
        .collect()
}

// An image whose own data is broken (its arena, issue 9016) is not thawn: the thaw answers `NotThawed::Image` before it
// changes anything, so the replay's target runs its login instead of a test thread panicking; the same target then takes
// an image that is whole.
#[test]
fn a_thaw_of_an_image_with_broken_data_refuses_and_leaves_the_target_as_it_was() {
    let mut f = fx();
    f.run("FillDatabase");
    f.run("FillCollections");
    for (broken, how) in broken_images(&mut f) {
        let mut target = new_session(&f.session);
        let rows = |s: &mut Session| format!("{:?}", s.store_mut().export_committed());
        let before = (lines_without_sql(&mut target), rows(&mut target), target.temps.len());
        assert!(
            matches!(target.thaw_login_image(&broken), Err(NotThawed::Image(_))),
            "{how}"
        );
        assert_eq!(
            (lines_without_sql(&mut target), rows(&mut target), target.temps.len()),
            before,
            "{how}"
        );
        let whole = image(&mut f.session);
        target
            .thaw_login_image(&whole)
            .unwrap_or_else(|why| panic!("{how}: {}", why.reason()));
        assert_eq!(
            lines_without_sql(&mut target),
            lines_without_sql(&mut f.session),
            "{how}"
        );
    }
}

/// The image of Keeper's run with a node of `kind` named in a field value place (`place`), where the freezer writes only
/// plain values, Blobs and RecordIds (`Walker::field_values`).
fn image_with_field_node(f: &mut Fx, place: &str, blob: bool) -> LoginImage {
    use arena::{Frozen, Node, NodeId};
    let mut image = image(&mut f.session);
    let at = NodeId(image.arena.nodes.len() as u32);
    image.arena.nodes.push(if blob {
        Node::Blob(Default::default())
    } else {
        Node::Array(Vec::new())
    });
    let named = Frozen::Node(at);
    match place {
        "fetched row" => image.arena.nodes.push(Node::Row(vec![named])),
        "temporary row" => image.arena.nodes.push(Node::TempTable(temps::TempImage {
            tables: vec![temps::TempTableRows {
                company: String::new(),
                object: 0,
                pk_storage: Default::default(),
                rows: vec![(Vec::new(), vec![named])],
            }],
            empty_blob_insert: None,
            copy_targets: Vec::new(),
        })),
        _ => {
            let record = (image.arena.nodes.iter_mut())
                .find_map(|n| match n {
                    Node::Record(r) => Some(r),
                    _ => None,
                })
                .expect("the image holds a record");
            record.plant(place, named);
        }
    }
    image
}

// A field value place of the image names only what the freezer writes there (a Blob, a RecordId, plain values): a node
// of another kind refuses the thaw (`NotThawed::Image`) in each place, and a Blob is taken in each (reviewer bot, PR
// 9497, round 1).
#[test]
fn a_node_of_the_wrong_kind_in_a_field_value_place_refuses_the_thaw() {
    let mut f = fx();
    f.run("FillDatabase");
    f.run("FillCollections");
    for place in [
        "field",
        "mark",
        "position",
        "saved system id",
        "fetched row",
        "temporary row",
    ] {
        let mut target = new_session(&f.session);
        let wrong = image_with_field_node(&mut f, place, false);
        assert!(
            matches!(target.thaw_login_image(&wrong), Err(NotThawed::Image(_))),
            "an array in a {place}"
        );
        let mut target = new_session(&f.session);
        let blob = image_with_field_node(&mut f, place, true);
        target
            .thaw_login_image(&blob)
            .unwrap_or_else(|why| panic!("a Blob in a {place}: {}", why.reason()));
    }
}

// A refused thaw leaves the SQL counters as they were: the rows go on a copy of the store, and its rollback and commit
// are store operations of this thread that the counters compare (`sqlcount.rs`, `left_inactive`). A target at rest after
// a Commit stays at rest (reviewer bot, PR 9497, round 1).
#[test]
fn a_refused_thaw_leaves_the_sql_counters_of_a_committed_target_at_rest() {
    let mut f = fx();
    f.run("FillDatabase");
    f.run("FillCollections");
    for (broken, how) in broken_images(&mut f) {
        let mut target = new_session(&f.session);
        target.commit_transaction();
        let before = target.state_lines();
        assert!(!before.lines.iter().all(|l| !l.starts_with("sql ")), "{how}: at rest");
        assert!(matches!(target.thaw_login_image(&broken), Err(NotThawed::Image(_))));
        let after = target.state_lines();
        assert_eq!(after.lines, before.lines, "{how}");
        assert_eq!(after.opaque.len(), before.opaque.len(), "{how}");
    }
}

// An image that marks emptied a table the target holds no entry for (its own rows broken, issue 9016) is not thawn: the
// thaw answers `NotThawed::Rows` before it changes anything.
#[test]
fn a_thaw_of_an_image_that_marks_emptied_a_table_with_no_entry_refuses() {
    let mut f = fx();
    f.run("FillDatabase");
    let mut broken = image(&mut f.session);
    broken.rows.plant_emptied(("No such company".into(), 50199));
    let mut target = new_session(&f.session);
    let rows = |s: &mut Session| format!("{:?}", s.store_mut().export_committed());
    let before = (lines_without_sql(&mut target), rows(&mut target));
    assert_eq!(target.thaw_login_image(&broken), Err(NotThawed::Rows));
    assert_eq!((lines_without_sql(&mut target), rows(&mut target)), before);
}

// A Commit at a type other than Update keeps the type and marks it `commit-keeps-transaction-type`
// (`Session::keep_type_at_commit`). Code that reads CurrentTransactionType before the first test method starts is flagged
// through that mark, so the twin must carry it.
#[test]
fn a_login_that_commits_at_snapshot_gives_the_same_type_origin_in_the_twin() {
    let mut f = fx();
    f.run("CommitAtSnapshot");
    assert_ne!(
        f.session.tx.type_origin,
        Default::default(),
        "the Commit marks the type"
    );
    let image = image(&mut f.session);
    let mut twin = thaw(&f.session, &image);
    assert_eq!(twin.tx.type_origin, f.session.tx.type_origin);
    assert_eq!(lines_without_sql(&mut f.session), lines_without_sql(&mut twin));
}

// `Record.Copy(x, true)` notes its target on the table's token (al-builtins `TempId::note_copy_target`), and ClearAll of a
// SingleInstance codeunit's array whose element 1 one record outside shares that way keeps the table (al-vm
// `clear_shared_codeunit.rs` `measured_array`, ClearSharedCodeunitTempArrayShare.al SIArrNever_ :736). Without the note
// the same ClearAll refuses, so the twin must carry it.
#[test]
fn a_table_shared_by_copy_keeps_its_copy_target_in_the_twin() {
    let mut f = fx();
    let at = |s: &Session, name: &str| {
        s.engine
            .program
            .objects
            .iter()
            .position(|o| o.name == name)
            .expect(name)
    };
    let (owner, keeper) = (at(&f.session, "ArrOwner"), at(&f.session, "CopyKeeper"));
    answer(&mut f.session, keeper, "Take");
    let image = image(&mut f.session);
    let mut twin = thaw(&f.session, &image);
    let ours = outcome(&mut f.session, owner, "ClearAllGlobals");
    assert!(ours.contains("done"), "{ours}");
    assert_eq!(outcome(&mut twin, owner, "ClearAllGlobals"), ours);
}

// Main's state of issue 8912 (the var Codeunit parameters of the call being made) holds a new session's value only when
// empty: a session holding it is not imaged, and the reason names the field.
#[test]
fn a_calls_var_codeunits_refuses_the_image() {
    let mut f = fx();
    f.keeper_instance();
    f.session.events.next_var_codeunits.push(None);
    assert_eq!(refused(&mut f), NotImaged::Field("events.next_var_codeunits"));
}

/// The UTF-16 units of the text a TextBuilder or BigText global holds, and its capacity when it has one.
fn text_handle(v: &Value) -> (Vec<u16>, Option<i32>) {
    match &*library_cell(v).borrow() {
        LibraryValue::Text(t) => (t.units(), None),
        LibraryValue::TextCap(t, n) => (t.units(), Some(*n)),
        other => panic!("not a text handle: {other:?}"),
    }
}

// Issue 9202: a TextBuilder the login left holding half of a surrogate pair (corpus PR 1605, LtSurrogateHalves.al
// Ops_tb_1: Append keeps the half) read back U+FFFD in every replayed session, because the image held its text as a
// String. A BigText holds its text in the same variant of the cell; both are checked with and without a capacity.
fn a_lone_half_in(global: &str, kind: LibraryKind) {
    let lone = |units: &[u16]| al_builtins::text::Txt::from_units(units);
    for units in [
        &[0xD83D][..],
        &[0x78, 0xDE01, 0x79],
        &[0xD83D, 0xFFFD, 0xDE01, 0xD83D, 0xDE00],
    ] {
        for (cell, cap) in [
            (LibraryValue::Text(lone(units)), None),
            (LibraryValue::TextCap(lone(units), 32), Some(32)),
        ] {
            let mut f = fx();
            f.set(global, Value::Library(kind.clone(), Rc::new(RefCell::new(cell))));
            let image = image(&mut f.session);
            let mut twin = thaw(&f.session, &image);
            let back = text_handle(&get(&mut twin, f.keeper, global));
            assert_eq!(back, (units.to_vec(), cap), "{global} holding {units:x?}");
        }
    }
}

#[test]
fn a_text_builder_keeps_a_lone_half_through_the_image() {
    a_lone_half_in("Builder", LibraryKind::TextBuilder);
}

#[test]
fn a_big_text_keeps_a_lone_half_through_the_image() {
    a_lone_half_in("Big", LibraryKind::BigText);
}

/// A cleared XmlNode and one a SelectSingleNode found nothing for keep their marks through the image: IsXmlText and
/// IsXmlDocument answer after the thaw what they answered before it (copilot review of train 9671, comment 1).
#[test]
fn an_emptied_xml_node_keeps_its_mark_through_the_image() {
    let mut f = fx();
    let at = f
        .session
        .engine
        .program
        .objects
        .iter()
        .position(|o| o.name == "XmlKeeper")
        .unwrap();
    answer(&mut f.session, at, "Leave");
    let asks = [
        "ClearedIsText",
        "ClearedIsDocument",
        "MissingIsText",
        "MissingIsDocument",
    ];
    let mut twin = round_trip(&mut f.session);
    // The login replay check sees the marks: a thaw that dropped one would differ.
    let lines = f.session.state_lines().lines;
    let before: Vec<String> = asks.iter().map(|r| outcome(&mut f.session, at, r)).collect();
    let after: Vec<String> = asks.iter().map(|r| outcome(&mut twin, at, r)).collect();
    assert!(before[0].contains("Unsupported"), "{before:?}");
    assert_eq!(before, after);
    assert!(lines.iter().any(|l| l.contains("XmlNode (empty) Cleared")), "{lines:?}");
    assert!(
        lines.iter().any(|l| l.contains("XmlNode (empty) NotFound")),
        "{lines:?}"
    );
}

// A saved SystemId of a record's read is a field value: the image's own read names a node of another kind there and the
// thaw refuses (`NotThawed::Image`); a saved Guid is taken (reviewer bot, PR 9497, round 3).
#[test]
fn a_saved_system_id_of_the_wrong_kind_refuses_the_thaw_and_a_guid_is_taken() {
    use arena::Frozen;
    let mut f = fx();
    f.run("FillDatabase");
    f.run("FillCollections");
    fn record(image: &mut LoginImage) -> &mut record::RecordNode {
        (image.arena.nodes.iter_mut())
            .find_map(|n| match n {
                arena::Node::Record(r) => Some(&mut **r),
                _ => None,
            })
            .expect("the image holds a record")
    }
    let mut wrong = image(&mut f.session);
    let at = arena::NodeId(wrong.arena.nodes.len() as u32);
    wrong.arena.nodes.push(arena::Node::Array(Vec::new()));
    record(&mut wrong).plant("saved system id", Frozen::Node(at));
    let mut target = new_session(&f.session);
    assert!(matches!(target.thaw_login_image(&wrong), Err(NotThawed::Image(_))));
    let mut guid = image(&mut f.session);
    record(&mut guid).plant("saved system id", Frozen::Plain(plain::Plain::Guid([7; 16])));
    let mut taken = new_session(&f.session);
    taken
        .thaw_login_image(&guid)
        .unwrap_or_else(|why| panic!("a saved Guid: {}", why.reason()));
    // The installed record's own read kept the Guid the image saved, not a Null in its place.
    let kept = taken.codeunit_instance(f.keeper).borrow().globals.iter().any(|g| {
        matches!(g, Value::Record(r) if matches!(
            &r.borrow().own_read.0, Some(m) if matches!(m.system_id, Value::Guid(id) if id == [7; 16])))
    });
    assert!(kept, "a record of the keeper holds the saved Guid in its own read");
}

/// The image of Keeper's run with a JSON tree planted in its arena: a JsonObject cell under which `child` is the one
/// child (an `"object"` or an `"array"` entry), or whose parent is `child` (`"parent"`). `child` is a JsonToken cell
/// whose payload is a RecordId when `payload_is_json` is false.
fn image_with_json_link(f: &mut Fx, place: &str, payload_is_json: bool) -> LoginImage {
    use arena::{Node, NodeId};
    use library::LibraryNode;
    let mut image = image(&mut f.session);
    let tree = NodeId(image.arena.nodes.len() as u32);
    let child = NodeId(tree.0 + 1);
    let (kids, parent, how) = match place {
        "parent" => (Vec::new(), Some(child), "object"),
        "array" => (vec![child], None, "array"),
        _ => (vec![child], None, "object"),
    };
    let json = |kids, parent, how| LibraryNode::Json(Box::new(json::JsonFrozen::plant(how, kids, parent)));
    image
        .arena
        .nodes
        .push(Node::Library(LibraryKind::JsonObject, json(kids, parent, how)));
    image.arena.nodes.push(Node::Library(
        LibraryKind::JsonToken,
        if payload_is_json {
            json(Vec::new(), None, "array")
        } else {
            LibraryNode::RecordId {
                table: 0,
                table_no: 0,
                name: String::new(),
                key: Vec::new(),
            }
        },
    ));
    image
}

// A JSON child link or parent link that leads back to its own node is a broken image, in each direction: a self-link and
// a two-cell cycle are refused (`NotThawed::Image`) before the thaw builds a cell, where the JSON writer and `Path()` would
// recurse without end; a tree whose child names its parent weakly thaws (reviewer bot, PR 9497, round 5).
#[test]
fn json_links_that_lead_back_to_their_own_node_refuse_the_thaw() {
    use arena::{Node, NodeId};
    use library::LibraryNode;
    let mut f = fx();
    f.run("FillDatabase");
    f.run("FillCollections");
    type Cell = (Vec<usize>, Option<usize>);
    let cases: [(&str, [Cell; 2]); 5] = [
        ("a tree with a weak parent", [(vec![1], None), (vec![], Some(0))]),
        ("a child that is its own cell", [(vec![0], None), (vec![], None)]),
        ("two cells that hold each other", [(vec![1], None), (vec![0], None)]),
        ("a parent that is its own cell", [(vec![], Some(0)), (vec![], None)]),
        (
            "two cells that are each other's parent",
            [(vec![], Some(1)), (vec![], Some(0))],
        ),
    ];
    for (name, cells) in cases {
        let mut image = image(&mut f.session);
        let first = image.arena.nodes.len();
        for (kids, parent) in cells {
            let plant = |i: usize| NodeId((first + i) as u32);
            image.arena.nodes.push(Node::Library(
                LibraryKind::JsonToken,
                LibraryNode::Json(Box::new(json::JsonFrozen::plant(
                    "array",
                    kids.into_iter().map(plant).collect(),
                    parent.map(plant),
                ))),
            ));
        }
        let refused = new_session(&f.session).thaw_login_image(&image);
        assert_eq!(
            refused.is_ok(),
            name == "a tree with a weak parent",
            "{name}: {refused:?}"
        );
        if let Err(why) = refused {
            assert!(matches!(why, NotThawed::Image(_)), "{name}: {why:?}");
        }
    }
}

// A JSON tree names its children and its parent by node: the thaw takes a cell that is a JSON one by its tag and by its
// payload, and refuses (`NotThawed::Image`) a JSON-tagged cell filled from another payload, where the JSON writer would
// panic on it later (reviewer bot, PR 9497, round 3).
#[test]
fn a_json_link_to_a_cell_with_another_payload_refuses_the_thaw() {
    let mut f = fx();
    f.run("FillDatabase");
    f.run("FillCollections");
    for place in ["object", "array", "parent"] {
        let wrong = image_with_json_link(&mut f, place, false);
        assert!(
            matches!(
                new_session(&f.session).thaw_login_image(&wrong),
                Err(NotThawed::Image(_))
            ),
            "a {place} link to a JSON-tagged cell with a RecordId payload"
        );
        let whole = image_with_json_link(&mut f, place, true);
        new_session(&f.session)
            .thaw_login_image(&whole)
            .unwrap_or_else(|why| panic!("a {place} link to a JSON cell: {}", why.reason()));
    }
}

// The check's twin starts from the bytes of the session's data before its login (`LoginBase::portable`), which do not hold
// the flag "the data is what a test codeunit left": the twin of such a session lacked it, and the check named
// `field.codeunit_left` as a difference of the round trip and of the replay against the run (BC 29 testlibraries pass).
#[test]
fn the_twin_of_a_session_that_starts_from_what_a_codeunit_left_starts_from_it_too() {
    let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
    let mut s = Session::new(engine.clone());
    s.codeunit_left = true;
    let base = s.login_base().portable().expect("a base with bytes");
    let mut twin = Session::new(engine);
    twin.start_from(&base);
    assert!(twin.starts_from_what_a_codeunit_left());
}

// The session's data before its login says "a codeunit left it" also while the session runs inside its test codeunit
// (`Session::data_now`); the twin starts as the session did, with the session's own flag: a session that did not start
// from what a codeunit left has a twin that did not either (every round trip of the BC 27, 28 and 29 main passes named
// `field.codeunit_left`).
#[test]
fn the_twin_of_a_session_inside_its_test_codeunit_keeps_the_flag_the_session_had() {
    let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
    let mut s = Session::new(engine.clone());
    s.in_test_codeunit = true;
    let base = s.login_base().portable().expect("a base with bytes");
    let mut twin = Session::new(engine);
    twin.start_from(&base);
    assert!(!twin.starts_from_what_a_codeunit_left());
}

// A subscriber of the login can get a known wrong value (`Session::known_wrong_read`) and keep it in a row or a
// SingleInstance global the image holds: a session that takes the image starts none in another company either. An image of
// a login without such a read clears none the target has.
#[test]
fn a_known_wrong_read_of_the_login_goes_with_its_image() {
    let read = "a wrong value was read";
    for (login, target) in [(true, false), (false, true), (false, false)] {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        let session = |reads: bool| {
            let mut s = Session::new(engine.clone());
            s.in_test_codeunit = true;
            s.hub_disabled = true;
            if reads {
                s.known_wrong_read(read).unwrap();
            }
            s
        };
        let image = image(&mut session(login));
        let mut twin = session(target);
        twin.thaw_login_image(&image).expect("a new session takes the image");
        twin.started_open.started_elsewhere = true;
        assert_eq!(
            twin.no_wrong_read_beside_it().is_err(),
            login || target,
            "login {login}, target {target}"
        );
    }
}

// A login-created SingleInstance codeunit that holds a declared TestPage no call touched (corpus
// FailedInsertDatabaseHookEffects.al:89, :98; corpus:"LGN RF Hub"/RF_Hub_Rows, LgnRunnerSessionsFill.al:392-393): the image
// holds a closed page of the same object. A page a call opened, trapped, shared or changed stays refused.
const PAGE_SRC: &str = r#"
table 50100 Row
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
page 50110 CardPg
{
    PageType = Card;
    SourceTable = Row;
    layout { area(content) { field(Id; Rec.Id) { } } }
}
codeunit 50111 Holder
{
    SingleInstance = true;
    var
        Tp: TestPage CardPg; Tp2: TestPage CardPg; Pg: Page CardPg; R: Record Row;
    procedure OpenIt() begin Tp.OpenView(); end;
    procedure OpenAndClose() begin Tp.OpenView(); Tp.Close(); end;
    procedure TrapIt() begin Tp.Trap(); end;
    procedure LookupIt() begin Pg.LookupMode(true); end;
    procedure SetRecordIt() begin Pg.SetRecord(R); end;
    procedure SetViewIt() begin Pg.SetTableView(R); end;
    procedure SetViewLocal() var P: Page CardPg; begin P.SetTableView(R); end;
}
"#;

fn page_session() -> (Session, usize, usize) {
    let l = al_testkit::compile(PAGE_SRC);
    let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let at = |name: &str| engine.program.objects.iter().position(|o| o.name == name).expect(name);
    let (holder, page) = (at("Holder"), at("CardPg"));
    let mut s = Session::new(engine);
    s.codeunit_instance(holder);
    (s, holder, page)
}

#[test]
fn a_declared_test_page_a_login_single_holds_is_imaged_as_a_closed_page() {
    let (mut s, holder, page) = page_session();
    let image = image(&mut s);
    let mut twin = thaw(&s, &image);
    // Read in place: a clone of the handle is a second holder.
    let single = twin.codeunit_instance(holder);
    let mut pages = Vec::new();
    for global in ["Tp", "Tp2", "Pg"] {
        let at = slot(&twin, holder, global);
        let Value::TestPage(h) = &single.borrow().globals[at] else {
            panic!("{global} holds no TestPage")
        };
        assert_eq!(crate::pages::state::never_opened(h), Some(page as u32), "{global}");
        pages.push(h.get::<Rc<RefCell<crate::pages::state::PageState>>>().unwrap().clone());
    }
    drop(single);
    // Each global holds its own page.
    assert!(!Rc::ptr_eq(&pages[0], &pages[1]));
    drop(pages);
    // The thawed page opens as a declared one does.
    answer(&mut twin, holder, "OpenIt");
}

// Without an OnInit nothing observes the page of `SetTableView`, so none is built, and a login that left no such variable
// behind is imaged (al-runner issue 12825).
#[test]
fn a_view_given_to_a_local_page_variable_without_on_init_leaves_the_login_imaged() {
    let (mut s, holder, _) = page_session();
    answer(&mut s, holder, "SetViewLocal");
    s.commit_transaction();
    let why = s.login_image(&crate::LoginBase::before_everything()).map(|_| ());
    assert_eq!(why.map_err(|w| w.reason()), Ok(()));
}

#[test]
fn a_test_page_a_call_touched_or_another_value_shares_is_refused_as_before() {
    // The page client's own state (`field pages`, `events.pages_with_instance`) refuses the session first when a page was opened,
    // trapped or given a record; the page value refuses the others.
    let page = "TestPage (outside the session)";
    for (routine, reason) in [
        ("OpenIt", "field pages"),
        ("OpenAndClose", "field pages"),
        ("TrapIt", "field pages"),
        ("LookupIt", page),
        ("SetRecordIt", "field events.pages_with_instance"),
        ("SetViewIt", page),
        ("share", page),
    ] {
        let (mut s, holder, _) = page_session();
        if routine == "share" {
            let tp = get(&mut s, holder, "Tp");
            let at = slot(&s, holder, "Tp2");
            s.codeunit_instance(holder).borrow_mut().globals[at] = tp;
        } else {
            answer(&mut s, holder, routine);
        }
        s.commit_transaction();
        let why = s.login_image(&crate::LoginBase::before_everything()).map(|_| ());
        assert_eq!(why.map_err(|w| w.reason()), Err(reason.to_string()), "{routine}");
    }
}

// A login-created SingleInstance codeunit whose query variable has a run-time filter (al-runner issue 11363): what a removal
// and a getter rest on depends on the calls made before, so the image keeps them.
const QUERY_SRC: &str = r#"
table 50110 Row
{
    fields { field(1; Id; Integer) { } field(2; Contact; Code[10]) { } }
    keys { key(PK; Id) { } }
}
query 50111 ConstQ
{
    elements { dataitem(R; Row) { column(Id; Id) { } column(Contact; Contact) { ColumnFilter = Contact = const('C1'); } } }
}
codeunit 50112 Holder
{
    SingleInstance = true;
    var Q: Query ConstQ;
    procedure Filter() begin Q.SetRange(Id, 1); Q.SetFilter(Contact, 'C1|C2'); end;
    procedure FilterRange() begin Q.SetRange(Id, 1); Q.SetRange(Contact, 'C1', 'C2'); end;
    procedure RemoveAndRead(): Text begin Q.SetRange(Contact); exit(Q.GetFilters()); end;
}
"#;

#[test]
fn a_query_filter_keeps_the_call_that_set_it() {
    use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
    for (set_up, assumed) in [("Filter", false), ("FilterRange", true)] {
        let l = al_testkit::compile(QUERY_SRC);
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let holder = engine
            .program
            .objects
            .iter()
            .position(|o| o.name == "Holder")
            .expect("Holder");
        let mut s = Session::new(engine);
        answer(&mut s, holder, set_up);
        let mut twin = round_trip(&mut s);
        for (session, name) in [(&mut s, "login"), (&mut twin, "image")] {
            clear_hits();
            assert_eq!(
                answer(session, holder, "RemoveAndRead"),
                "Text(\"Id: 1\")",
                "{set_up}, {name}"
            );
            let marked = take_hits().contains(&Assumption::QueryColumnFilterRemoval);
            assert_eq!(marked, assumed, "{set_up}, {name}");
        }
    }
}

#[test]
fn a_held_record_with_a_value_that_rests_on_an_assumption_refuses_the_image() {
    let mut f = fx();
    f.run("FillTemps");
    record_of(f.get("T1")).borrow_mut().fields.set_value_mark(ValueMark::on(
        [0],
        al_builtins::assumptions::Assumption::CdsTableObjectSubtype,
    ));
    match refused(&mut f) {
        NotImaged::Value { what, .. } => assert_eq!(what, "Record holding a value that rests on an assumption"),
        other => panic!("{other:?}"),
    }
}
