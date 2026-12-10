//! The rows Microsoft's runner reads (ADR-066 decision 2), and the call that starts it the way BcContainerHelper and
//! AL-Go do.
//!
//! A runner codeunit with `TableNo = "Test Method Line"` (Microsoft's 130450 and 130451, and custom runners of that
//! shape such as the isolation-probe runners) reads its test codeunits and methods from the rows of table 130450 "Test
//! Method Line", and its suite from table 130451 "AL Test Suite" (Test Runner app, `TestRunnerMgt.Codeunit.al:25-58`).
//! BcContainerHelper fills them through page 130455 "Command Line Test Tool" and then calls its action `RunNextTest`
//! once per codeunit (`CommandLineTestTool.Page.al:353-375`), which calls `Test Suite Mgt.`.RunNextTest
//! (`TestSuiteMgt.Codeunit.al:97-121`): that picks the first codeunit line without a result and runs
//! `RunSelectedTests`, which calls `Codeunit.Run(ALTestSuite."Test Runner Id", Lines)` (`:218-253`, `:646-649`).
//!
//! The rows are written natively in the shape discovery writes them (`TestSuiteMgt.Codeunit.al:624-636` for the
//! codeunit line, `TestRunnerGetMethods.Codeunit.al:59-79` for a method line), with the methods a selection leaves out
//! at `Run = false`, as the procedure filter of page 130455 leaves them (ADR-066 decision 4). Discovery itself (codeunit
//! 130452, which runs the test codeunit's OnRun) is not run (owner decision 2 of ADR-066; probe P6).

use super::*;
use al_builtins::value::Value;
use al_sema::check::demand::TEST_SUITE_MGT;

/// Table 130450 "Test Method Line" of Microsoft's Test Runner app.
pub(crate) const TEST_METHOD_LINE: u32 = 130_450;
/// Table 130451 "AL Test Suite".
pub(crate) const AL_TEST_SUITE: u32 = 130_451;
/// The suite BcContainerHelper uses when none is named (`Run-TestsInBcContainer -testSuite`, default `DEFAULT`).
const SUITE: &str = "DEFAULT";
/// Discovery numbers the lines of a new suite in steps of 10000 (`TestRunnerGetMethods.Codeunit.al:64-67`).
const LINE_STEP: i32 = 10_000;

/// Whether runner codeunit `runner` reads its tests from "Test Method Line" rows (its TableNo is table 130450).
pub(crate) fn reads_rows(program: &al_ir::Program, runner: usize) -> bool {
    program.objects[runner]
        .rec_slot
        .and_then(|slot| match program.objects[runner].globals.get(slot).map(|g| &g.ty) {
            Some(al_builtins::value::RtType::Record(t, _)) => program.objects[*t as usize].id,
            _ => None,
        })
        == Some(TEST_METHOD_LINE)
}

/// The table objects (indices) of "Test Method Line" and "AL Test Suite" that the program holds.
pub(crate) fn tables(program: &al_ir::Program) -> std::collections::BTreeSet<u32> {
    [TEST_METHOD_LINE, AL_TEST_SUITE]
        .into_iter()
        .filter_map(|id| object_of(program, al_ir::ObjKind::Table, id))
        .map(|o| o as u32)
        .collect()
}

/// The Test Runner's tables that al-runner writes for runner codeunit `runner` ([`write`]): [`tables`] when it reads its
/// tests from their rows ([`reads_rows`]), else none.
pub(crate) fn tables_of_runner(program: &al_ir::Program, runner: Option<usize>) -> std::collections::BTreeSet<u32> {
    match runner.is_some_and(|r| reads_rows(program, r)) {
        true => tables(program),
        false => Default::default(),
    }
}

fn object_of(program: &al_ir::Program, kind: al_ir::ObjKind, id: u32) -> Option<usize> {
    program
        .objects
        .heads()
        .iter()
        .position(|o| o.kind == kind && o.id == Some(id))
}

/// Writes the suite row for runner `runner` and the lines of test codeunit `object`: one codeunit line and one line per
/// `[Test]` method in declaration order, `Run` true only for `selected` (routine indices). The value is a "Test Method
/// Line" record whose "Test Suite" names the suite, as page 130455 passes its record to `RunNextTest`. With it, every
/// assumption entry the step marked (a served read of a kept login cache, a read of an instance another entry marks, ...):
/// each test of the unit runs on what the step read, and the runner clears the marks before each test (`run.rs`), so the
/// caller hands them to every test (`al_runner.rs` `Steps::before`, runner issue 9740). The marks made before the step
/// stay.
pub(crate) fn write(
    session: &mut Session,
    runner: usize,
    object: usize,
    selected: &[usize],
) -> Result<(Value, Vec<al_builtins::assumptions::Assumption>), String> {
    use al_builtins::assumptions as a;
    let before = a::take_hit_bits();
    let written = write_rows(session, runner, object, selected);
    let marked = a::take_hits();
    a::add_hit_bits(before);
    marked.iter().copied().for_each(a::assume);
    written.map(|rec| (rec, marked))
}

/// [`write`] but for the marks.
fn write_rows(session: &mut Session, runner: usize, object: usize, selected: &[usize]) -> Result<Value, String> {
    let engine = session.engine.clone();
    let program = &engine.program;
    let (Some(lines), Some(suites)) = (
        object_of(program, al_ir::ObjKind::Table, TEST_METHOD_LINE),
        object_of(program, al_ir::ObjKind::Table, AL_TEST_SUITE),
    ) else {
        return Err(
            "the test runner reads its tests from the Test Runner app's tables, which this run does not have".into(),
        );
    };
    let refused = |e: Signal| format!("writing the test runner's rows was refused: {}", e.describe());
    // A unit that starts from what an earlier codeunit left (Disabled isolation, an OnRun under runner 130450) finds
    // that codeunit's rows: the suite starts over, one codeunit per suite (what earlier codeunits' rows hold on BC is
    // ADR-066 probe P7).
    //
    // The reset itself shows nothing of what they held to the SQL counters: the reset runs before any AL code of the unit
    // can read a counter, a read before it does not reach the unit, and AL sees only the difference of two reads
    // (al-builtins `sqlcount.rs`: an absolute value is refused, two reads of different epochs subtract to
    // `SqlForm::Unknown`), so no difference a test takes spans the reset. The commit below empties the insert buffer
    // either way (al-vm `sqlcount.rs` `SqlCounters::committed`). The runner's own AL reads only the current codeunit's
    // lines while its tests run, so it cannot see them either: Microsoft's Test Runner (BC 29, `Test Runner.Source.zip`)
    // calls `PlatformBeforeTestRun`/`PlatformAfterTestRun` from runner 130450's OnBeforeTestRun/OnAfterTestRun with the
    // suite and the codeunit's "Line No." filter (TestRunnerIsolCodeunit.Codeunit.al:28-40), and those read lines only
    // through `GetTestCodeunit`, `GetTestFunction` and `UpdateCodeunitLine`, each filtered on "Test Suite", "Test
    // Codeunit" and that filter (TestRunnerMgt.Codeunit.al:146-158, :215-241). The test's own code may not touch the
    // tables at all (`al_runner.rs` `Steps::rows_touched`, ADR-066 decision 4). A subscriber that turns on a database
    // event of either table gets the events of the reset and the inserts below (a DeleteAll with delete events deletes
    // row by row, `records/op_inner.rs`); how often BC's runner raises them is not pinned (al-runner issue 9723).
    //
    // A cache kept through entry `partner-login-wrapper-empty-cache` meets these tables twice, and the wrapper probe
    // measured neither (LwLoginWrapperTests.al W4 asks them at most once after the login, a count that depends on the
    // test runner, and measures no true answer and no event on the runner's rows): the setup ask of either table, and the
    // deletes and inserts of their rows. On main every read of that cache is refused. A read of a global of an instance
    // with that entry's mark in either refuses the unit: what the code does with the value depends on a count no probe
    // measured. One shape is served: a read in the ask that turns nothing on and leaves the session as it found it
    // ([`ask_left_nothing`]), so every count of asks gives the same session. A write of such a global with no read
    // changes what the cache holds by that count: the instance is refused from then on, as main refuses every read of it.
    // An ask or write that reads and writes no such global is main's.
    // The same holds for every entry of `partner_login::ROW_STEP_KEPT`. `Err` with the refusal of `what` when `uses` read
    // a global of an instance with the mark of such an entry; the instances whose global `uses` wrote lose that mark for
    // the refusal either way.
    let kept = |session: &mut Session, uses: &al_vm::MarkedUses, what: &dyn Fn() -> String| {
        let text = |did: &str, c: usize, a: al_builtins::assumptions::Assumption| {
            format!(
                "{} {did} the state of {}, a login cache kept through assumption {}, a shape no probe measured",
                what(),
                program.objects[c].name,
                a.info().id
            )
        };
        let read = (uses.read.iter()).find_map(|&c| entry_of(session, c).map(|a| (c, a)));
        for &c in &uses.wrote {
            if let Some(a) = entry_of(session, c) {
                session.refuse_single_assumed(c, a, text("wrote", c, a).into());
            }
        }
        match read {
            Some((c, a)) => Err(refused(Signal::unsupported(text("read", c, a)))),
            None => Ok(()),
        }
    };
    let held = crate::partner_login::row_step_held(session).next().is_some();
    for t in [lines, suites] {
        let name = &program.objects[t].name;
        let before = held.then(|| BeforeAsk::of(session, t));
        let asked = session.ask_database_triggers(t).map_err(refused)?;
        // A served read marked its entry when it ran ([`write`] hands the mark to the tests, also when a later write
        // refuses the cache).
        if !before.is_some_and(|before| ask_left_nothing(session, &asked, &before)) {
            kept(session, &asked.uses, &|| {
                format!("the Global Triggers setup of table \"{name}\"")
            })?;
        }
        let (deleted, uses) = session.marked_uses_in(|s| s.delete_all_rows(t));
        kept(session, &uses, &|| format!("the reset of table \"{name}\""))?;
        deleted.map_err(refused)?;
    }
    let (inserted, uses) = session.marked_uses_in(|s| insert_rows(s, (runner, object, selected), (lines, suites)));
    kept(session, &uses, &|| "the inserts of the test runner's rows".into())?;
    inserted.map_err(refused)?;
    // The page's record: blank but for the suite (`CommandLineTestTool.Page.al:353-375`).
    let rec = session.record_with(lines, &[(1, text(SUITE))]).map_err(refused)?;
    // The rows are there before the run starts, as BcContainerHelper's are.
    session.commit_transaction();
    Ok(rec)
}

/// The session before a setup ask of Test Runner table `table` (object index), for [`ask_left_nothing`]: what code left
/// (al-vm `stop_left.rs` `BeforeCode`), the store's change counter, whether the table's setup was asked already, the
/// setups of the other tables, the open transaction but for its count of database reads, and what the ends of
/// transactions and the transaction type left (al-vm `stop_left.rs` `tx_ends_line`).
pub(super) struct BeforeAsk {
    code: al_vm::stop_left::BeforeCode,
    since: u64,
    table: usize,
    cached: bool,
    setups: String,
    tx: String,
    ended: String,
}

impl BeforeAsk {
    pub(super) fn of(session: &mut Session, table: usize) -> Self {
        BeforeAsk {
            code: session.before_code(),
            since: session.store_mut().change_counter(),
            table,
            cached: session.global_setup_cached(table),
            setups: session.global_setups_line_without(table),
            tx: session.open_tx_line_but_reads(),
            ended: session.tx_ends_line(),
        }
    }

    /// Whether the row `field` of the session field table, changed by the ask or holding state before it, holds only the
    /// ask's own effect, which `write` gives no test code to read:
    /// - `events.global_setups`: the setup of the asked table was not cached before, and the setups of every other table
    ///   are as they were. The new entry is the ask's answer, which turns nothing on ([`ask_left_nothing`]), so a later
    ///   write of the table runs no global trigger with or without it (al-vm `globaltriggers.rs` `global_known_off`).
    /// - `tx.open`: the open transaction is as it was but for its count of database reads (al-vm `stop_left.rs`
    ///   `open_tx_line_but_reads`): the ask added no write, lock, locking read, read after a rollback or deferred error
    ///   (and ended no transaction, [`ask_left_nothing`]).
    ///   Before the second table's ask it holds the step's own reset of the first table. `write` ends with the runner's
    ///   own Commit, which clears it before any test code runs. Until then the step's deletes and inserts run on it; of
    ///   what the ask added, only the count of database reads is there, and its one reader, the locking read cell of the
    ///   stale-buffer rule, gives no cell and refuses with more than one read (al-vm `records/locking_read_cells.rs`
    ///   `locking_read_cell`, `records/stale_rule.rs` `stale_verdict`).
    ///
    /// Every other row is none.
    pub(super) fn own_effect(&self, session: &Session, field: &str) -> bool {
        match (field, self.cached) {
            ("events.global_setups", false) => session.global_setups_line_without(self.table) == self.setups,
            ("tx.open", _) => session.open_tx_line_but_reads() == self.tx,
            _ => false,
        }
    }
}

/// Whether a setup ask of a Test Runner table that read a kept login cache (`write`) is served: it turned on no database
/// event and no Rename bit; it wrote no global of any codeunit instance by an assignment, `Clear`/`ClearAll`, a record
/// assigned in place, a builtin's write-back or a `var` write-back (al-vm `MarkedUses::wrote_global`; a field write
/// `G.F := x` on a global record is none of these, and shows only in the stamp's SingleInstance globals); and it left
/// nothing (al-vm `stop_left.rs` `CodeLeft::is_nothing`, read against `before` without a set-back): every SingleInstance
/// codeunit and global, the session language, WorkDate, manual bindings, number sequences, isolated storage, Random
/// sequence and group 1 filters, and every row of the session field table (the last error, the notifications sent and
/// the rest of the UI state, ...) but the two rows of the ask's own effect ([`BeforeAsk::own_effect`]), the noted
/// isolated storage keys and the count of bound instances, hold what they held; besides, no row was written since the
/// store's change counter, no platform table write is pending, no manual binding is live, whose instance's temporary
/// rows no stamp takes, and the ask ended no transaction (no Commit, no rollback) and set no transaction type
/// (`BeforeAsk::ended`), which no row compares: a Commit on a clear transaction leaves every row as it was. NP Retail's
/// asks of 130450 and 130451 have this shape (measured on its suite, PR 9703 rounds 4 to 6: the two own rows change, no
/// other); every other shape is refused (`write`).
fn ask_left_nothing(session: &mut Session, asked: &al_vm::TriggersAsked, before: &BeforeAsk) -> bool {
    let al_vm::TriggersAsked {
        turns_on: false,
        uses: al_vm::MarkedUses {
            wrote_global: false, ..
        },
    } = asked
    else {
        return false;
    };
    let nothing = (session.code_left(&before.code, &|s, f| before.own_effect(s, f))).is_nothing();
    let unbound = session.bound_subscriptions().is_empty();
    let store = session.store_mut();
    let rows = (store.tables_changed_since(before.since), store.virtual_write_pending());
    let ended = session.tx_ends_line() == before.ended;
    nothing && rows == (Default::default(), false) && unbound && ended
}

/// The entry of `partner_login::ROW_STEP_KEPT` whose mark the single instance of codeunit `c` carries.
fn entry_of(session: &Session, c: usize) -> Option<al_builtins::assumptions::Assumption> {
    (crate::partner_login::ROW_STEP_KEPT.iter().copied()).find(|&a| session.single_holds_assumed(c, a))
}

/// Inserts the suite row of runner `runner` and the lines of test codeunit `object` ([`write`]).
fn insert_rows(
    session: &mut Session,
    (runner, object, selected): (usize, usize, &[usize]),
    (lines, suites): (usize, usize),
) -> Result<(), Signal> {
    let engine = session.engine.clone();
    let program = &engine.program;
    let obj = &program.objects[object];
    let id = obj.id.unwrap_or(0) as i32;
    session.insert_row(
        suites,
        &[
            (1, text(SUITE)),
            (8, Value::Integer(program.objects[runner].id.unwrap_or(0) as i32)),
        ],
    )?;
    session.insert_row(
        lines,
        &[
            (1, text(SUITE)),
            (2, Value::Integer(LINE_STEP)),
            (3, Value::Integer(0)),
            (4, Value::Integer(id)),
            (5, text(&obj.name)),
            (7, Value::Boolean(true)),
            (12, Value::Integer(0)),
        ],
    )?;
    let methods = (0..obj.routines.len()).filter(|&r| {
        obj.routines[r]
            .attributes
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("Test"))
    });
    for (n, r) in methods.enumerate() {
        let name = &obj.routines[r].name;
        session.insert_row(
            lines,
            &[
                (1, text(SUITE)),
                (2, Value::Integer(LINE_STEP * (n as i32 + 2))),
                (3, Value::Integer(1)),
                (4, Value::Integer(id)),
                (5, text(name)),
                (6, text(name)),
                (7, Value::Boolean(selected.contains(&r))),
                (12, Value::Integer(1)),
            ],
        )?;
    }
    Ok(())
}

/// A Text value of `s`.
fn text(s: &str) -> Value {
    Value::Text(s.to_string().into())
}

/// `Test Suite Mgt.`.RunNextTest(`rec`), as page 130455's action calls it.
pub(crate) fn run_next_test(session: &mut Session, rec: Value) -> Result<(), Signal> {
    let engine = session.engine.clone();
    let Some(object) = engine.compiled_codeunit(Some(TEST_SUITE_MGT)) else {
        return Err(Signal::unsupported(format!(
            "codeunit {TEST_SUITE_MGT} \"Test Suite Mgt.\" of the Test Runner app was not compiled"
        )));
    };
    let obj = &engine.program.objects[object];
    let Some(routine) = obj
        .routines
        .iter()
        .position(|r| !r.is_trigger && r.name.eq_ignore_ascii_case("RunNextTest"))
    else {
        return Err(Signal::unsupported(format!(
            "codeunit {TEST_SUITE_MGT} \"{}\" has no RunNextTest procedure",
            obj.name
        )));
    };
    let instance = session.codeunit_instance(object);
    session.call(object, routine, instance, vec![rec]).map(|_| ())
}
