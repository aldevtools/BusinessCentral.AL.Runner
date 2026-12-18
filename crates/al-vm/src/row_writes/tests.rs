//! The write marks page code reads (`row_writes.rs`): a row a write stamped after a mark reads as written since it, also
//! when its values are the ones it had; a row nothing wrote does not.

use crate::{Engine, Session};
use al_builtins::value::Value;

const SRC: &str = r#"
table 50100 Line
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[50]) { } }
    keys { key(PK; Id) { } }
}
codeunit 50100 Keeper
{
    SingleInstance = true;
    var Temp: Record Line temporary; Db: Record Line; Tally: Record Line;

    procedure FillTemp()
    begin
        Temp.Id := 1; Temp.Name := 'a'; Temp.Insert();
        Temp.Id := 2; Temp.Name := 'b'; Temp.Insert();
    end;
    // What an OnValidate that refills a temporary source does: every row deleted and inserted again with the values it had.
    procedure RefillTemp()
    begin
        Temp.DeleteAll();
        Temp.Id := 1; Temp.Name := 'a'; Temp.Insert();
        Temp.Id := 2; Temp.Name := 'b'; Temp.Insert();
    end;
    procedure GetTemp(Id: Integer) begin Temp.Get(Id); end;
    procedure FillDb() begin Db.Id := 1; Db.Name := 'a'; Db.Insert(); Commit(); end;
    // An Insert without a Commit: the row waits to be sent.
    procedure InsertTally() begin Tally.Id := 7; Tally.Name := 'new'; Tally.Insert(); end;
    procedure ModifyTally() begin Tally.Name := 'landed'; Tally.Modify(); end;
    procedure GetDb(Id: Integer) begin Db.Get(Id); end;
}
"#;

struct Fx {
    s: Session,
    keeper: usize,
}

fn fx() -> Fx {
    let l = al_testkit::compile(SRC);
    let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let keeper = engine
        .program
        .objects
        .iter()
        .position(|o| o.name == "Keeper")
        .expect("Keeper");
    Fx {
        s: Session::new(engine),
        keeper,
    }
}

impl Fx {
    /// A new session of the same program, as the runner opens for the next test codeunit.
    fn next_session(&self) -> Fx {
        Fx {
            s: Session::new(self.s.engine.clone()),
            keeper: self.keeper,
        }
    }
}

impl Fx {
    fn run(&mut self, routine: &str, args: Vec<Value>) {
        let ri = self.s.engine.program.objects[self.keeper]
            .routines
            .iter()
            .position(|r| r.name == routine)
            .unwrap_or_else(|| panic!("no routine {routine}"));
        let inst = self.s.codeunit_instance(self.keeper);
        if let Err(e) = self.s.call(self.keeper, ri, inst, args) {
            panic!("{routine} failed: {e:?}");
        }
    }

    /// The write mark of the row the global record `name` holds.
    fn written_at(&mut self, name: &str) -> Option<i64> {
        let at = (self.s.engine.program.objects[self.keeper].globals.iter())
            .position(|g| g.name == name)
            .unwrap_or_else(|| panic!("no global {name}"));
        let Value::Record(rec) = self.s.codeunit_instance(self.keeper).borrow().globals[at].clone() else {
            panic!("{name} is no record");
        };
        let t = self.s.table(&rec).expect("table");
        let fields = rec.borrow().fields.to_vec();
        self.s.row_written_at(&rec, &t, &fields).expect("mark")
    }
}

// `held_rows_changed` (pages/refill.rs) after an OnValidate that refilled a temporary source: each row the refill inserted
// again reads as written since the mark taken before the trigger, though its values are the ones the client holds.
#[test]
fn a_temporary_refill_with_the_same_values_is_written_since_the_mark() {
    let mut f = fx();
    f.run("FillTemp", vec![]);
    let mark = f.s.writes.mark().0;
    f.run("GetTemp", vec![Value::Integer(1)]);
    assert!(
        f.written_at("Temp").is_some_and(|m| m <= mark),
        "a row filled before the mark"
    );
    f.run("RefillTemp", vec![]);
    for id in [1, 2] {
        f.run("GetTemp", vec![Value::Integer(id)]);
        assert!(
            f.written_at("Temp").is_some_and(|m| m > mark),
            "row {id} inserted again after the mark"
        );
    }
}

// The page sites of `code_inserted_extra.rs` and `code_inserted_new_line.rs`: a Modify of a row an Insert without a Commit
// left waiting reads as written since the mark taken before it; a committed row nothing wrote since does not.
#[test]
fn a_write_while_inserted_rows_wait_is_written_since_the_mark() {
    let mut f = fx();
    f.run("FillDb", vec![]);
    f.run("InsertTally", vec![]);
    let mark = f.s.writes.mark().0;
    assert!(
        f.written_at("Tally").is_some_and(|m| m <= mark),
        "the Insert before the mark"
    );
    f.run("ModifyTally", vec![]);
    assert!(
        f.written_at("Tally").is_some_and(|m| m > mark),
        "the Modify after the mark"
    );
    f.run("GetDb", vec![Value::Integer(1)]);
    assert!(
        f.written_at("Db").is_some_and(|m| m <= mark),
        "a committed row nothing wrote since"
    );
}

// A rollback puts back the marks of the committed rows, as it puts back the rows.
#[test]
fn a_rollback_puts_back_the_committed_marks() {
    let mut f = fx();
    f.run("FillDb", vec![]);
    f.run("GetDb", vec![Value::Integer(1)]);
    let committed = f.written_at("Db");
    assert!(committed.is_some_and(|m| m > 0), "the committed Insert marks its row");
    f.run("InsertTally", vec![]);
    f.run("ModifyTally", vec![]);
    al_data::Store::rollback(&mut f.s.store);
    f.run("GetDb", vec![Value::Integer(1)]);
    assert_eq!(f.written_at("Db"), committed);
}

// The marks come from the session's write clock, not from the SystemRowVersion counter (al-runner issue 10020): a row
// written after a mark reads as written since it whatever that counter hands out, here a value below the mark's.
#[test]
fn a_mark_does_not_follow_the_row_version_counter() {
    let mut f = fx();
    f.run("FillTemp", vec![]);
    let mark = f.s.writes.mark().0;
    f.s.next_row_version -= 1000;
    f.run("RefillTemp", vec![]);
    f.run("GetTemp", vec![Value::Integer(2)]);
    assert!(
        f.written_at("Temp").is_some_and(|m| m > mark),
        "a row inserted after the mark"
    );
}

// A store carried into a new session (the TestIsolation Disabled carry from one test codeunit to the next: al-testrun
// `session_from`, `restore_baseline`) holds rows the earlier session wrote: none of them reads as written since a mark of
// the new session, whose write clock starts again (review of runner pull request 10036, H1).
#[test]
fn a_row_carried_by_a_baseline_is_not_written_since_a_mark_of_the_new_session() {
    let mut a = fx();
    a.run("FillDb", vec![]);
    let carried = a.s.capture_baseline();
    let mut b = a.next_session();
    b.s.restore_baseline(&carried);
    let mark = b.s.writes.mark().0;
    b.run("GetDb", vec![Value::Integer(1)]);
    assert!(
        b.written_at("Db").is_some_and(|m| m <= mark),
        "a row the earlier session wrote"
    );
}

// The temporary tables of a SingleInstance codeunit moved to the next test codeunit's session (`take_single_instances`,
// `continue_temp_ids`, `adopt_single_instances`) keep rows the earlier session wrote: none reads as written since a mark
// of the new session.
#[test]
fn a_moved_single_instance_temporary_row_is_not_written_since_a_mark_of_the_new_session() {
    let mut a = fx();
    a.run("FillTemp", vec![]);
    let moved = a.s.take_single_instances(false);
    let mut b = a.next_session();
    b.s.continue_temp_ids(&moved);
    b.s.adopt_single_instances(moved);
    let mark = b.s.writes.mark().0;
    b.run("GetTemp", vec![Value::Integer(2)]);
    assert!(
        b.written_at("Temp").is_some_and(|m| m <= mark),
        "a row the earlier session wrote"
    );
}
