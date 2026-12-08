//! The install scope and the assumptions the rows install code left rest on. `InstallFacts::assumed` holds those the
//! runner knows before the baseline runs (from the install plan, per table). [`Session::carrying_install_hits`] runs one
//! install routine as a scope whose writes carry the assumptions it has hit so far: each row it writes after a hit
//! holds that assumption (al-data `memory/row_writes.rs`), through the baseline, its bytes and the login image. A test
//! that reads such a row (returns, counts or meets it) carries the row's assumptions, so its pass is a flagged pass; a
//! read of another row of the same table does not. Entry points: `Session::carrying_install_hits`,
//! `Session::install_assumed`, `Session::set_install_scope`.

use crate::Session;

impl Session {
    /// The runner marks the time install codeunits run: `DataTransfer` is usable in it. Changes
    /// install code makes to rows the restored company holds are allowed and written down
    /// (ADR-020 amendment).
    pub fn set_install_scope(&mut self, on: bool) {
        self.install_scope = on;
        self.store.record_restored_changes(on);
    }

    /// Whether an install routine runs (`set_install_scope`).
    pub fn in_install_scope(&self) -> bool {
        self.install_scope
    }

    /// Runs install code `run` (the runner's call of one routine, subscriber or baseline root) as a carrying scope
    /// (`al_builtins::assumptions::carrying`): every row it writes rests on the assumptions it hit before the write, and
    /// on those of the routine it runs in. A routine that stops is rolled back by its caller, and its rows' marks with
    /// them. The marks it made stay this thread's marks too.
    pub fn carrying_install_hits<T>(&mut self, run: impl FnOnce(&mut Session) -> T) -> T {
        al_builtins::assumptions::carrying(|| run(self)).0
    }

    /// Marks the assumptions the install plan says the rows of table `object` rest on (`InstallFacts::assumed`), outside
    /// install code. The assumptions install code hit travel on the rows themselves.
    pub(crate) fn install_assumed(&self, object: u32) {
        if self.install_scope {
            return;
        }
        let Some(facts) = self.engine.install_facts.get() else {
            return;
        };
        for &a in facts.assumed.get(&(object as usize)).into_iter().flatten() {
            al_builtins::assumptions::assume(a);
        }
    }
}

#[cfg(test)]
mod tests {
    use crate::{Baseline, Engine, Session};
    use al_builtins::assumptions::{self as a, Assumption};
    use al_data::Store;

    const SRC: &str = r#"
table 50100 "Written Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50100 Writer
{
    procedure Write1() var R: Record "Written Row"; begin R.Id := 1; R.Insert(); end;
    procedure Write2() var R: Record "Written Row"; begin R.Id := 2; R.Insert(); end;
    procedure Get1() var R: Record "Written Row"; begin if R.Get(1) then; end;
    procedure Get2() var R: Record "Written Row"; begin if R.Get(2) then; end;
    procedure Modify2() var R: Record "Written Row"; begin R.Get(2); R.Modify(); end;
}
"#;

    fn session() -> Session {
        let l = al_testkit::compile(SRC);
        Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)))
    }

    fn call(s: &mut Session, name: &str) -> Result<(), al_builtins::native::Signal> {
        let ri = (s.engine.program.objects[1].routines.iter())
            .position(|r| r.name == name)
            .expect("routine");
        let inst = s.codeunit_instance(1);
        s.call(1, ri, inst, Vec::new()).map(|_| ())
    }

    /// The marks a test that runs `name` carries, in a session started from `b`.
    fn marks_from(b: &Baseline, name: &str) -> Vec<Assumption> {
        let mut t = session();
        t.restore_baseline(b);
        a::clear_hits();
        call(&mut t, name).expect("runs");
        a::take_hits()
    }

    /// [`marks_from`] `s`'s baseline read back from bytes.
    fn marks_of_read(s: &mut Session, name: &str) -> Vec<Assumption> {
        let b = Baseline::from_bytes(&s.capture_baseline().to_bytes().expect("bytes")).expect("reads back");
        marks_from(&b, name)
    }

    const HIT: Assumption = Assumption::ALL[0];

    /// A session whose install routine wrote row 1, hit `HIT`, then wrote row 2.
    fn written_around_the_hit() -> Session {
        let mut s = session();
        a::clear_hits();
        s.carrying_install_hits(|s| {
            call(s, "Write1")?;
            a::assume(HIT);
            call(s, "Write2")
        })
        .expect("runs");
        assert_eq!(a::take_hits(), vec![HIT], "the install run keeps its mark");
        s
    }

    // Install code that hit an assumption and then wrote a row: a later read of that row carries it, through the
    // baseline's bytes.
    #[test]
    fn a_test_reading_the_row_written_after_the_hit_carries_it() {
        let mut s = written_around_the_hit();
        assert_eq!(marks_of_read(&mut s, "Get2"), vec![HIT]);
    }

    // The row the same routine wrote before the hit, in the same table, does not rest on it.
    #[test]
    fn a_test_reading_another_row_of_the_same_table_carries_nothing() {
        let mut s = written_around_the_hit();
        assert_eq!(marks_of_read(&mut s, "Get1"), Vec::<Assumption>::new());
    }

    // Install code that stopped after it modified a row: its caller rolls back what it wrote, and the mark goes with it.
    #[test]
    fn install_code_that_stopped_marks_no_row() {
        let mut s = session();
        call(&mut s, "Write2").expect("runs");
        s.store.commit();
        let r: Result<(), ()> = s.carrying_install_hits(|s| {
            a::assume(HIT);
            call(s, "Modify2").expect("runs");
            Err(())
        });
        assert!(r.is_err());
        s.rollback_transaction();
        assert_eq!(marks_of_read(&mut s, "Get2"), Vec::<Assumption>::new());
    }

    // Install code that hit no assumption marks nothing; the marks the thread held before it are kept.
    #[test]
    fn install_code_without_a_hit_marks_no_row() {
        let mut s = session();
        a::clear_hits();
        a::assume(HIT);
        s.carrying_install_hits(|s| call(s, "Write2")).expect("runs");
        assert_eq!(a::take_hits(), vec![HIT], "the mark before the run stays");
        assert_eq!(marks_of_read(&mut s, "Get2"), Vec::<Assumption>::new());
    }

    // A routine that runs after the routine that hit carries none of its hits.
    #[test]
    fn a_routine_after_the_hit_routine_carries_nothing() {
        let mut s = session();
        s.carrying_install_hits(|_| a::assume(HIT));
        s.carrying_install_hits(|s| call(s, "Write2")).expect("runs");
        assert_eq!(marks_of_read(&mut s, "Get2"), Vec::<Assumption>::new());
    }

    // The baseline shared by the threads of a run keeps the marks.
    #[test]
    fn the_shared_baseline_keeps_the_marks() {
        let mut s = written_around_the_hit();
        let shared = s.capture_baseline().freeze().expect("plain rows");
        let b = shared.thaw(None);
        assert_eq!((marks_from(&b, "Get1"), marks_from(&b, "Get2")), (vec![], vec![HIT]));
    }
}
