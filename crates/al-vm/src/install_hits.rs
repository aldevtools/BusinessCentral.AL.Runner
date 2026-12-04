//! The install scope and the assumptions the rows install code left rest on. `InstallFacts::assumed` holds those the
//! runner knows before the baseline runs (from the install plan); [`Session::carrying_install_hits`] adds those install
//! code hit while it ran, to each table that run wrote after the hit (`Session::install_hits`, carried in the `Baseline`). A test that
//! touches one of those tables outside install code carries both ([`Session::install_assumed`], the one reader), so a
//! pass that reads such rows is a flagged pass. Entry points: `Session::carrying_install_hits`,
//! `Session::install_assumed`, `Session::set_install_scope`.

use crate::Session;
use al_builtins::assumptions::{HitBits, add_hit_bits, take_hit_bits, with_first_hit_stamps};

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

    /// Runs install code `run` (the runner's call of one routine, subscriber or baseline root). When it ran to its end,
    /// every table whose rows it changed after it first hit an assumption (any company, rollbacks undone:
    /// `tables_changed_since` the store's stamp at that hit) rests on that assumption; a table it wrote only before the hit
    /// does not. The marks it made stay this thread's marks too.
    pub fn carrying_install_hits<T, E>(&mut self, run: impl FnOnce(&mut Session) -> Result<T, E>) -> Result<T, E> {
        let before = take_hit_bits();
        let (ran, first) = with_first_hit_stamps(al_data::memory::last_stamp, || run(self));
        let hits = take_hit_bits();
        add_hit_bits(before | hits);
        if ran.is_ok() {
            for (a, at) in first.into_iter().filter(|(a, _)| hits.has(*a)) {
                for table in self.store.tables_changed_since(at) {
                    let marks = self.install_hits.entry(table).or_insert(HitBits::EMPTY);
                    *marks = marks.with(a);
                }
            }
        }
        ran
    }

    /// Marks the assumptions the install rows of table `object` rest on (`InstallFacts::assumed` and
    /// [`Session::carrying_install_hits`]), outside install code.
    pub(crate) fn install_assumed(&self, object: u32) {
        if self.install_scope {
            return;
        }
        if let Some(&hits) = self.install_hits.get(&object) {
            add_hit_bits(hits);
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

    const SRC: &str = r#"
table 50100 "Written Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 50101 "Other Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50100 Writer
{
    procedure Write() var R: Record "Written Row"; begin R.Id := 1; R.Insert(); end;
    procedure WriteOther() var R: Record "Other Row"; begin R.Id := 1; R.Insert(); end;
    procedure ReadWritten(): Integer var R: Record "Written Row"; begin exit(R.Count()); end;
    procedure ReadOther(): Integer var R: Record "Other Row"; begin exit(R.Count()); end;
}
"#;

    fn session() -> Session {
        let l = al_testkit::compile(SRC);
        Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)))
    }

    fn call(s: &mut Session, name: &str) -> Result<(), al_builtins::native::Signal> {
        let ri = (s.engine.program.objects[2].routines.iter())
            .position(|r| r.name == name)
            .expect("routine");
        let inst = s.codeunit_instance(2);
        s.call(2, ri, inst, Vec::new()).map(|_| ())
    }

    /// The marks a test that runs `name` carries, in a session started from `s`'s baseline read back from bytes.
    fn marks_of_read(s: &mut Session, name: &str) -> Vec<Assumption> {
        let b = Baseline::from_bytes(&s.capture_baseline().to_bytes().expect("bytes")).expect("reads back");
        let mut t = session();
        t.restore_baseline(&b);
        a::clear_hits();
        call(&mut t, name).expect("runs");
        a::take_hits()
    }

    const HIT: Assumption = Assumption::ALL[0];

    // Install code that hit an assumption and wrote a table: a later read of that table carries it, through the
    // baseline's bytes; a read of a table it did not write does not, and the install run keeps its own mark.
    #[test]
    fn a_test_reading_rows_install_code_wrote_on_an_assumption_carries_it() {
        let mut s = session();
        a::clear_hits();
        s.carrying_install_hits(|s| {
            a::assume(HIT);
            call(s, "Write")
        })
        .expect("runs");
        assert_eq!(a::take_hits(), vec![HIT], "the install run keeps its mark");
        assert_eq!(marks_of_read(&mut s, "ReadWritten"), vec![HIT]);
        assert_eq!(marks_of_read(&mut s, "ReadOther"), Vec::<Assumption>::new());
    }

    // Install code that wrote a table before it hit an assumption: that table's rows do not rest on it, those it wrote
    // after do. A second routine that wrote without a hit carries nothing of the first.
    #[test]
    fn only_tables_written_after_the_hit_carry_it() {
        let mut s = session();
        s.carrying_install_hits(|s| {
            call(s, "Write")?;
            a::assume(HIT);
            call(s, "WriteOther")
        })
        .expect("runs");
        assert_eq!(marks_of_read(&mut s, "ReadWritten"), Vec::<Assumption>::new());
        assert_eq!(marks_of_read(&mut s, "ReadOther"), vec![HIT]);
        let mut s = session();
        s.carrying_install_hits(|_| {
            a::assume(HIT);
            Ok::<(), ()>(())
        })
        .expect("runs");
        s.carrying_install_hits(|s| call(s, "Write")).expect("runs");
        assert_eq!(marks_of_read(&mut s, "ReadWritten"), Vec::<Assumption>::new());
    }

    // Install code that did not run to its end leaves no mark on the tables: the caller rolls back what it wrote.
    #[test]
    fn install_code_that_stopped_marks_no_table() {
        let mut s = session();
        let r: Result<(), ()> = s.carrying_install_hits(|s| {
            a::assume(HIT);
            call(s, "Write").expect("runs");
            Err(())
        });
        assert!(r.is_err());
        assert_eq!(marks_of_read(&mut s, "ReadWritten"), Vec::<Assumption>::new());
    }

    // Install code that hit no assumption marks nothing; the marks the thread held before it are kept.
    #[test]
    fn install_code_without_a_hit_marks_no_table() {
        let mut s = session();
        a::clear_hits();
        a::assume(HIT);
        s.carrying_install_hits(|s| call(s, "Write")).expect("runs");
        assert_eq!(a::take_hits(), vec![HIT], "the mark before the run stays");
        assert_eq!(marks_of_read(&mut s, "ReadWritten"), Vec::<Assumption>::new());
    }
}
