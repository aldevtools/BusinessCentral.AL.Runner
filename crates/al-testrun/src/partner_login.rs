//! The login subscribers of the partner dependency apps in the test session (al-runner issue 8115, scenario s09).
//!
//! BC raises "System Initialization".`OnAfterLogin` in every session, the test session too, and a dependency app's
//! subscriber runs there: a group 1 filter its body sets is there in the test (corpus:"LT G1S Install Session Tests"/G1S_LoginFilter_ClearedInInstallCode, the
//! subscriber at corpus:"LT G1S XA Log"/OnAfterLogin, a dependency app whose publisher is "AL Language"), and so are the globals it
//! sets on a SingleInstance codeunit of its own app, an Integer, a List of [Text] and a Text (corpus:"LT PL XA Singles";
//! the first test reads them, corpus:"LT PL Login Singles A"/PlA_T1_FirstRead_ThenCntPlusOne, the next test reads what the first left, corpus:"LT PL Login Singles A"/PlA_T2_AfterCntPlusOne, and the
//! session-open code after the login reads them, corpus:"LT PL Login Singles A"/PlA_T1_FirstRead_ThenCntPlusOne). Where the test session raises the login through Microsoft's
//! code (`login::Login::Raise`) that code runs them. Otherwise ([`subscribers`]) they run here, at the place
//! "System Initialization Impl." raises the login, together with the apps under test's own (`install::own_login`, in the
//! order the event reaches them, [`steps`]), and what they leave is watched ([`raise`]): the measured filter and globals
//! stay, and so do the SingleInstance codeunits of the measured shapes (some through an assumption entry, [`kept`]); a
//! SingleInstance codeunit of another shape refuses every read of its globals; rows refuse their readers; other session
//! state refuses the codeunit or its readers. In the default order each test codeunit starts with fresh SingleInstance
//! state and its own login (ADR-066 amendment 12); in BC's order the single instances moved in from the codeunit before
//! replace the ones this login made (`Session::adopt_single_instances`; corpus:"LT PL Login Singles B"/PlB_T1_FirstRead_SecondCodeunit).
//!
//! The partner dependency apps' "System Initialization" `OnAfterLogin` subscribers in the test
//! session (al-runner issue 8115; pinned corpus:"LT G1S Install Session Tests", corpus:"LT PL Login Singles A", corpus:"LT PL Login Singles B"): which run
//! (`subscribers`: off the Raise path, a session with a client and Codeunit isolation, a dependency
//! app whose publisher is not Microsoft), merged with the apps under test's own in the event's order
//! (`steps`, run by `install::own_login`), and what they leave (`raise`: tables they wrote refuse
//! their readers, a group 1 filter stays, the partner subscribers run one at a time in the event's
//! order (`Session::subscriber_order`) and each SingleInstance codeunit one changed is judged by
//! `kept`: pinned when it is the one codeunit of the one subscriber's app with the pinned globals
//! (two Integer, a List of [Text], a Text), kept through assumption `partner-login-memo-kept` (corpus
//! PR 1490) for the measured shapes (a dependency app's codeunit of the subscriber's app or one it
//! depends on, measured global types or Microsoft's 3702/3703, at most two subscribers of different
//! apps that change different globals), through the entries of corpus PR 1571 for Microsoft's
//! measured caches and 3702 filled by two subscribers of one app (`login_memo.rs`), through entry
//! `partner-login-setup-ask-cache` for a partner codeunit filled only in the setup ask of a subscriber's write by a
//! setup-ask subscriber of its own app (`login_ask_cache.rs`; each subscriber
//! runs under al-vm's watch of the `Global Triggers` raises that changed a global of those codeunits); the own subscribers' changes are noted by `own_step` and
//! refuse a codeunit a partner subscriber changed too), otherwise marked so that every read of one of
//! its globals is refused, from any code (al-vm `single_unmeasured.rs`; al-runner issue 8239), the
//! session language and WorkDate refuse the codeunit, and so do the manual bindings, except new ones of instances that a
//! SingleInstance codeunit keeps (al-vm `partner_bindings.rs`), session-open code after them that
//! reads a table they wrote or filtered refuses it (`watch_after`, `after_open`; a read of the holder itself is served
//! only in the pinned shape of `binding_holder`), number sequences and Random (al-vm `LeftChange`) refuse a test codeunit
//! whose reach can see them (`seen_by_test` through `login::ask_test_reach`), and isolated storage is kept as they left it:
//! a test that reads an entry they changed is flagged. Where what the earlier logins left is unsure, every read of a key
//! the test codeunit has not written is refused, and the codeunit is not run where the login code can change more than
//! isolated storage, nor where install code read isolated storage after one of the other logins
//! ([`PartnerLogin::made_from_unsure_storage`]; al-vm `login_left_storage.rs`, `runtime/login_settled.rs`). Entry points:
//! `subscribers`, `steps`, `raise`, `PartnerLogin`.

use crate::login::OwnEvent;
use al_builtins::assumptions::Assumption;
use al_sema::lower::Lowered;
use al_vm::Session;
use std::collections::BTreeMap;
use std::collections::BTreeSet;

/// The assumption entries of [`kept`] whose kept login cache the test runner's row step meets (runtime `suite_rows::write`
/// refuses a read of such a cache there, but in a setup ask that turns nothing on and leaves nothing, and refuses the
/// cache after a write there; runtime `al_runner.rs` `Steps::before` marks the entry on a unit whose rows were written
/// while such a cache was held).
pub(crate) const ROW_STEP_KEPT: &[Assumption] = &[
    Assumption::PartnerLoginWrapperEmptyCache,
    Assumption::PartnerLoginEnumListCache,
];

/// The assumption entries of [`kept`] whose probe measured reads from test methods, the code they reach and session-open
/// code only (al-vm `Session::mark_single_assumed_in_test`: a read in a handler function or a runner step is refused).
const TEST_READS_ONLY: &[Assumption] = &[Assumption::PartnerLoginEnumListCache];

/// The entries of [`ROW_STEP_KEPT`] whose mark a single instance of `session` carries.
pub(crate) fn row_step_held(session: &Session) -> impl Iterator<Item = Assumption> + '_ {
    ROW_STEP_KEPT
        .iter()
        .copied()
        .filter(|&a| session.holds_single_assumed(a))
}

/// What the partner dependency apps' login subscribers left in the test session ([`raise`]).
#[derive(Debug, Default, Clone)]
pub(crate) struct PartnerLogin {
    /// The tables they wrote: a test or an OnRun that reads or writes one is not run.
    pub tables: BTreeSet<u32>,
    /// The tables whose group 1 filters they changed: the filter stays for the session (corpus:"LT G1S Install Session Tests"/G1S_LoginFilter_ClearedInInstallCode).
    pub group1: BTreeSet<u32>,
    /// The first of `tables` and `group1` that code after them in the session open read or wrote, while the window
    /// ([`PartnerLogin::watch_after`]) was open on fewer tables than now.
    window_hit: Option<u32>,
    /// SingleInstance codeunit -> the login subscribers that changed it so far, in the order they ran ([`kept`]).
    changed_by: BTreeMap<usize, Vec<Change>>,
    /// The manual bindings they left, at the end of the session open (al-vm `partner_bindings.rs`).
    bound: Vec<al_vm::PartnerBindingPlace>,
}

/// SingleInstance codeunit -> the globals (index) of it that a run of code changed (al-vm `LeftChange::singles`).
type Singles = BTreeMap<usize, BTreeSet<usize>>;

/// One login subscriber's change of a SingleInstance codeunit ([`PartnerLogin::changed_by`]).
#[derive(Debug, Clone)]
struct Change {
    /// The partner subscriber's app; `None` for a subscriber of an app under test.
    app: Option<u32>,
    /// The globals (index) it changed.
    globals: BTreeSet<usize>,
    /// It changed each of them outside any `Global Triggers` raise only ([`By::outside_raises_only`]).
    outside_only: bool,
    /// [`kept`] judged it a setup-ask cache fill (`login_ask_cache::changed_in_own_ask`).
    in_ask: bool,
}

/// One partner login subscriber's change of a SingleInstance codeunit, as [`kept`] judges it.
pub(crate) struct By<'a> {
    /// The subscriber's app.
    pub app: u32,
    /// The globals (index) it changed.
    pub globals: &'a BTreeSet<usize>,
    /// Global -> where it changed (al-vm `RaiseChanges`: the `Global Triggers` raises running there, or the empty name
    /// outside any raise); `None` for a codeunit the watch did not stamp, no entry for a global it did not stamp
    /// (`login_memo::raise_watched`).
    pub raises: Option<&'a BTreeMap<usize, BTreeSet<String>>>,
    /// Global -> the setup-ask subscriber routines that changed it (al-vm `WatchNotes::askers`); `None` when it changed
    /// in no setup ask.
    pub askers: Option<&'a BTreeMap<usize, BTreeSet<(usize, usize)>>>,
    /// Global -> the subscriber routines whose write made the nested setup ask it changed in (al-vm
    /// `WatchNotes::nested_by`); `None` when it changed in no nested ask.
    pub nested_by: Option<&'a BTreeMap<usize, BTreeSet<(usize, usize)>>>,
    /// Global -> the insert-event subscriber routines that changed it (al-vm `WatchNotes::inserters`); `None` when it
    /// changed in no insert raise.
    pub inserters: Option<&'a BTreeMap<usize, BTreeSet<(usize, usize)>>>,
    /// Where the watch first saw the codeunit's instance and the subscriber running there (al-vm `WatchNotes::made`);
    /// `None` when the session held it before this subscriber ran.
    pub made: Option<&'a (String, Option<(usize, usize)>)>,
}

/// The routines `notes` holds for global `g`.
fn routines(notes: Option<&BTreeMap<usize, BTreeSet<(usize, usize)>>>, g: usize) -> Vec<(usize, usize)> {
    (notes.and_then(|a| a.get(&g)).into_iter().flatten()).copied().collect()
}

impl By<'_> {
    /// Where global `g` changed; empty for a codeunit or global the watch did not stamp.
    pub fn raised(&self, g: usize) -> Vec<&str> {
        (self.raises.and_then(|r| r.get(&g)).into_iter().flatten())
            .map(String::as_str)
            .collect()
    }

    /// The setup-ask subscriber routines that changed global `g`; empty when none did.
    pub fn asked_by(&self, g: usize) -> Vec<(usize, usize)> {
        routines(self.askers, g)
    }

    /// The subscriber routines whose write made a nested setup ask that changed global `g`; empty when none did.
    pub fn nested_by(&self, g: usize) -> Vec<(usize, usize)> {
        routines(self.nested_by, g)
    }

    /// The insert-event subscriber routines that changed global `g`; empty when none did.
    pub fn inserted_by(&self, g: usize) -> Vec<(usize, usize)> {
        routines(self.inserters, g)
    }

    /// Whether the watch stamped each changed global and each changed outside any raise only.
    pub fn outside_raises_only(&self) -> bool {
        self.globals.iter().all(|&g| self.raised(g) == [""])
    }
}

impl PartnerLogin {
    /// The manual bindings they left (al-vm `Session::note_login_end`).
    pub fn bound(&self) -> &[al_vm::PartnerBindingPlace] {
        &self.bound
    }

    /// What the earlier logins left in isolated storage is unsure (`runtime/login_settled.rs`), and so are `tables`: they
    /// refuse their readers from now on, and where a partner subscriber read isolated storage, so does each SingleInstance
    /// codeunit one changed (one the walk of [`changes_more_than_storage`] does not reach). Returns whether more than that
    /// may differ with the earlier logins: the login code can change more than isolated storage, session-open code read
    /// it, or a subscriber that may have read it left a binding or a group 1 filter.
    pub fn made_from_unsure_storage(
        &mut self,
        lowered: &Lowered,
        session: &mut Session,
        tables: BTreeSet<u32>,
    ) -> bool {
        let read = session.login_read_storage();
        if session.storage_read_outside_login()
            || (read && !(self.bound.is_empty() && self.group1.is_empty()))
            || changes_more_than_storage(lowered, &session.engine)
        {
            return true;
        }
        self.tables.extend(tables);
        for &changed in self.changed_by.keys().filter(|_| read) {
            refuse_reads(
                lowered,
                session,
                changed,
                "may have made it from isolated storage that an earlier login wrote",
            );
        }
        false
    }

    /// The tables a test is watched for.
    pub fn watched(&self) -> impl Iterator<Item = &u32> {
        self.tables.iter().chain(&self.group1)
    }

    /// After a test that began, of the tables it touched other than by an append (`read`, al-data `append_watch.rs`), the
    /// first one they wrote. An append is an Insert whose key the AutoIncrement counter gave
    /// (corpus record/TestAutoIncrementContracts.al:20-28) and that inserted its row: it reads none of their rows, since the
    /// counter is the same whether BC kept their rows or rolled them back (a rollback does not set it back,
    /// IsolProbeAfterRollback.Codeunit.al:82-92). The key value it took counts the login's inserts, which no pin measures:
    /// the Insert leaves that key unmeasured on the record (al-vm `records/appended_key.rs`): a read of the field and every
    /// method of a Record, RecordRef or FieldRef whose buffer holds it refuses, unless the method reads neither the key nor
    /// the buffer. What runs around the Insert (its triggers and events, a later read of the table) touches the table through
    /// accesses of its own.
    pub fn test_hit(&self, read: &BTreeSet<u32>) -> Option<u32> {
        read.iter().find(|t| self.tables.contains(t)).copied()
    }

    /// After a step of theirs: the code that runs after it in the session open reads what they left. Opens the store's
    /// window on the tables they wrote or filtered ([`PartnerLogin::after_open`] refuses on a hit).
    fn watch_after(&mut self, session: &mut Session) {
        let store = session.store_mut();
        if let Some(t) = store.watch_window_end() {
            self.window_hit.get_or_insert(t);
        }
        let tables: BTreeSet<u32> = self.watched().copied().collect();
        if !tables.is_empty() {
            store.watch_window(tables);
        }
    }

    /// At the end of the session open (`install::test_session_company_open`), with `end` what closing the store's window
    /// of [`PartnerLogin::watch_after`] gave: why the codeunit is not run when code after them read or wrote a table they
    /// wrote or filtered (what it found there is not measured). Notes the manual bindings they left.
    pub fn after_open(&mut self, session: &Session, end: Option<u32>, lowered: &Lowered) -> Option<String> {
        let pinned = |(o, changes): (&usize, &Vec<Change>)| {
            let holder = matches!(&changes[..], [c] if c.app == Some(lowered.program.objects[*o].app)
                && binding_holder(lowered, session, *o, &c.globals));
            holder.then_some(*o)
        };
        let pinned: Vec<usize> = self.changed_by.iter().filter_map(pinned).collect();
        self.bound = session.partner_bindings_left(&pinned);
        let why = self.window_hit.or(end).and_then(|t| self.touched(t, lowered))?;
        Some(format!("session open, code after the partner login subscribers: {why}"))
    }

    /// After the test codeunit's OnRun, which touched the tables `hits`: `Err` why the codeunit is not run when one of
    /// them is a table they wrote or set a group 1 filter on (what an OnRun finds there is not measured).
    pub fn after_on_run(&self, hits: &BTreeSet<u32>, lowered: &Lowered) -> Result<(), String> {
        let hit = hits.iter().find(|t| self.tables.contains(t) || self.group1.contains(t));
        match hit.and_then(|&t| self.touched(t, lowered)) {
            Some(why) => Err(why),
            None => Ok(()),
        }
    }

    /// Why code that read or wrote table `t` is not run: `None` when they did not write or filter `t`.
    pub fn touched(&self, t: u32, lowered: &Lowered) -> Option<String> {
        (self.tables.contains(&t) || self.group1.contains(&t)).then(|| {
            format!(
                "the login subscribers of the partner dependency apps ran before the first test and wrote or filtered \
                 table {}, which this code read or wrote: what BC leaves there is not pinned",
                lowered.program.objects.get(t as usize).map_or("?", |o| o.name.as_str())
            )
        })
    }
}

/// The partner dependency apps' login subscribers the test session runs itself, or none. Every fact the probe measured,
/// by equality: the login is not raised through Microsoft's code (`raised` false, `own_watched` none: no login subscriber
/// of an app under test, or `Login::Own` in the measured session); a session with a client and Codeunit isolation
/// (`session_watched` none: not `--no-client`, not Disabled; the corpus test session, corpus:"LT G1S Install Session Tests");
/// the automatic subscribers to "System Initialization".`OnAfterLogin` of a dependency app whose publisher is known and is
/// not Microsoft (`install_orders::is_partner`; corpus:"LT G1S XA Log"/OnAfterLogin, the app "AL Language"). A subscriber the compile left
/// out is not in the registry: it is not run, as on main.
pub(crate) fn subscribers(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    raised: bool,
    session_watched: Option<&'static str>,
) -> Vec<(usize, usize)> {
    if raised || session_watched.is_some() {
        return Vec::new();
    }
    let objs = &lowered.program.objects;
    (crate::login::after_login_subscribers(lowered, events).iter().copied())
        .filter(|&(o, _)| lowered.dependency[o] && crate::install_orders::is_partner(lowered, objs[o].app))
        .collect()
}

/// Whether the code of the partner apps' `OnAfterLogin` subscribers, the apps under test too, may change anything that lasts
/// but isolated storage, in whichever login. It does not only where all of its reach is known
/// (`written::login_reach_with_every_event`: its calls, the objects it runs, the table triggers and every subscriber of the
/// events it raises) and that writes no table, number sequence, binding, group 1 filter or other session state, and runs no
/// procedure of a SingleInstance codeunit whose globals hold state ([`holds_state`]): what such a global holds can change
/// behind a reference (a list, another codeunit) that no write of the global shows. The session language does not count where only
/// Microsoft's code sets it (`Feature Telemetry` sets it and sets it back).
fn changes_more_than_storage(lowered: &Lowered, engine: &al_vm::Engine) -> bool {
    use crate::runtime::written::{self, state};
    /// The answer, which depends on the program only.
    struct ChangesMore(bool);
    let objs = &lowered.program.objects;
    let partner = |o: usize| crate::install_orders::is_partner(lowered, objs.heads()[o].app);
    // Made before the answer: `Engine::derived` holds its lock while it makes one.
    let index = engine.derived(|| written::ReachIndex::new(&engine.events, lowered));
    let bodies = engine.derived(crate::write_reach::Bodies::default);
    let made = engine.derived(|| {
        let roots = walked_subscribers(lowered, engine);
        let reach =
            |skip: &[usize]| written::login_reach_with_every_event(&engine.events, lowered, &index, &roots, skip);
        let mut held = BTreeMap::new();
        let mut keeps_state =
            |o: usize| crate::login::single_instance(lowered, o) && holds_state(lowered, o, &mut held);
        let (all, visited) = reach(&[]);
        let more = all.unknown.is_some()
            || all.writes_any
            || !all.writes.is_empty()
            || all.state_writes & !(state::ISOLATED_STORAGE | state::LANGUAGE) != 0
            || (visited.iter()).any(|&at| keeps_state(at.0) || crate::write_reach::enters_group1(&bodies, lowered, at));
        ChangesMore(
            more || {
                let microsoft: Vec<usize> = (0..objs.len()).filter(|&o| !partner(o)).collect();
                reach(&microsoft).0.state_writes & state::LANGUAGE != 0
            },
        )
    });
    made.0
}

/// Whether an instance of object `o` holds anything that code can change. It does not only where `o` is a compiled codeunit
/// and each global is a label, which no code assigns, or a codeunit that holds nothing either. Codeunits that hold each
/// other in a circle hold state. `known` keeps the answers.
fn holds_state(lowered: &Lowered, o: usize, known: &mut BTreeMap<usize, bool>) -> bool {
    if let Some(&holds) = known.get(&o) {
        return holds;
    }
    // Met again below itself: a circle.
    known.insert(o, true);
    let object = &lowered.program.objects[o];
    // A global the compile gave no slot is a reason of every routine of its object, so one routine without a reason shows
    // that `globals` has them all.
    let complete = lowered.unsupported[o].iter().any(|reasons| reasons.is_empty());
    let holds = !complete
        || !object.is_kind(al_ir::ObjKind::Codeunit)
        || (object.globals.iter()).any(|global| match &global.ty {
            _ if global.label => false,
            al_builtins::value::RtType::Codeunit(c) => holds_state(lowered, *c as usize, known),
            _ => true,
        });
    known.insert(o, holds);
    holds
}

/// The `OnAfterLogin` subscribers whose code [`changes_more_than_storage`] walks: every partner app's, the apps under test too.
pub(crate) fn walked_subscribers(lowered: &Lowered, engine: &al_vm::Engine) -> Vec<(usize, usize)> {
    let objs = &lowered.program.objects;
    (crate::login::after_login_subscribers(lowered, &engine.events)
        .iter()
        .copied())
    .filter(|&(o, _)| crate::install_orders::is_partner(lowered, objs.heads()[o].app))
    .collect()
}

/// One raise of a login event to some of its subscribers (`install::own_login`).
pub(crate) struct Step {
    /// The publisher routine (object, routine).
    pub publisher: (usize, usize),
    /// Lower-case event name.
    pub event: &'static str,
    /// The subscribers, in the order the event reaches them.
    pub subscribers: Vec<(usize, usize)>,
    /// The subscribers are the partner dependency apps' ([`raise`]), else the apps under test's own.
    pub partner: bool,
}

/// The raises of the login: the apps under test's own events `own` in their order, and `OnAfterLogin` raised to the
/// apps' own subscribers and the partner subscribers `partner` in the order the event reaches them (the registry's), one
/// step per run of subscribers of the same side, so that what each side wrote is told apart.
pub(crate) fn steps(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    own: &[OwnEvent],
    partner: &[(usize, usize)],
) -> Vec<Step> {
    let after_login = "onafterlogin";
    let mut out: Vec<Step> = (own.iter())
        .filter(|e| e.event != after_login || partner.is_empty())
        .map(|e| Step {
            publisher: e.publisher,
            event: e.event,
            subscribers: e.subscribers.clone(),
            partner: false,
        })
        .collect();
    if partner.is_empty() {
        return out;
    }
    let own_after: &[(usize, usize)] = (own.iter().find(|e| e.event == after_login)).map_or(&[], |e| &e.subscribers);
    let Some(publisher) = crate::login::after_login_publisher(lowered, events) else {
        return out;
    };
    let order = events
        .subscribers
        .get(&(publisher.0, after_login.to_string()))
        .into_iter()
        .flatten();
    for s in order {
        let sub = (s.object, s.routine);
        let side = if partner.contains(&sub) {
            true
        } else if own_after.contains(&sub) {
            false
        } else {
            continue;
        };
        match out.last_mut() {
            Some(last) if last.event == after_login && last.partner == side => last.subscribers.push(sub),
            _ => out.push(Step {
                publisher,
                event: after_login,
                subscribers: vec![sub],
                partner: side,
            }),
        }
    }
    out
}

/// Raises step `step` of the partner subscribers, one subscriber at a time in the order the event runs them, and notes
/// what they left in `left`: the tables they wrote, the tables whose group 1 filters they changed; each changed
/// SingleInstance codeunit keeps its state or is marked ([`kept`]). `Err`: why the codeunit is not run (a subscriber that
/// cannot run, an error, a change of the session state besides rows that the probe does not measure and the watch cannot
/// follow: of the session language, WorkDate or the bindings, or of other state the test codeunit can see,
/// [`seen_by_test`]).
pub(crate) fn raise(
    lowered: &Lowered,
    session: &mut Session,
    step: &Step,
    left: &mut PartnerLogin,
) -> Result<(), crate::install::NotOpened> {
    let who = "OnAfterLogin raised to the login subscribers of the partner dependency apps";
    for &(o, r) in &step.subscribers {
        if let Some(reason) = crate::runtime::blocked_reason(lowered, o, r) {
            let why = format!(
                "{who}: {} before the first test: {reason}",
                crate::install::label(lowered, o, r)
            );
            return Err(crate::install::NotOpened::refused_at_lowering(why, o, r));
        }
    }
    let before = session.left_stamp();
    let since = session.store_mut().change_counter();
    let (po, pr) = step.publisher;
    // The SingleInstance codeunits each subscriber changed, with the globals it changed, in the order they ran.
    session.watch_login_calls();
    // With the `Global Triggers` events whose raise changed each global (al-vm `RaiseChanges`).
    let mut singles_by: Vec<((usize, usize), Singles, al_vm::WatchNotes)> = Vec::new();
    let mut watched = crate::login_memo::raise_watched(lowered);
    // Every watch below stamps all globals of its codeunits, so a codeunit two of them name is stamped the same either way.
    watched.extend(crate::login_enum_list_cache::watched(lowered));
    watched.extend(crate::login_ask_cache::ask_watched(lowered, &session.engine));
    watched.extend(crate::login_wrapper_cache::wrapper_watched(lowered, &session.engine));
    crate::install::call_before_first_test(lowered, session, who, |s| {
        let order = s.subscriber_order(po, step.event, &step.subscribers)?;
        // What one subscriber left is where the next one starts: nothing runs between them.
        let mut at = s.left_stamp();
        for sub in order {
            s.watch_global_trigger_changes(watched.clone());
            // What it writes to isolated storage stays; a test, or a later subscriber, that reads a change is flagged
            // (al-vm `login_left_storage.rs`).
            s.begin_login_storage();
            let raised = s.raise_to(po, pr, &[sub]);
            s.watch_login_storage();
            let raises = s.take_global_trigger_changes();
            raised?;
            let end = s.left_stamp();
            singles_by.push((sub, at.changed(&end).singles, raises));
            at = end;
        }
        Ok(())
    })?;
    let store = session.store_mut();
    if store.virtual_write_pending() {
        return Err(format!(
            "{who} changed a platform table in the test session before the first test: what the test runner does with the change is not pinned"
        )
        .into());
    }
    left.tables.extend(store.tables_changed_since(since));
    let after = session.left_stamp();
    let change = before.changed(&after);
    if let Some(what) = change.session {
        if !(change.bindings_only() && session.keep_partner_bindings(&before)) {
            return Err(format!(
                "{who} ran before the first test and changed {what}, which is not a row the run can watch: what BC leaves there is not pinned"
            )
            .into());
        }
    }
    if let Some(what) = seen_by_test(lowered, session, &change) {
        return Err(format!(
            "{who} ran before the first test and changed {what}, which this test codeunit can read and which is not a row the run can watch: what BC leaves there is not pinned"
        )
        .into());
    }
    for (sub, singles, raises) in singles_by {
        let app = lowered.program.objects[sub.0].app;
        for (o, globals) in singles.iter() {
            let earlier = left.changed_by.entry(*o).or_default();
            let by = By {
                app,
                globals,
                raises: raises.places.get(o),
                askers: raises.askers.get(o),
                nested_by: raises.nested_by.get(o),
                inserters: raises.inserters.get(o),
                made: raises.made.get(o),
            };
            let verdict = kept(lowered, session, step, *o, &by, singles.len(), earlier);
            earlier.push(Change {
                app: Some(app),
                globals: globals.clone(),
                outside_only: by.outside_raises_only(),
                in_ask: verdict == Kept::Assumed(Assumption::PartnerLoginSetupAskCache),
            });
            match verdict {
                Kept::Pinned => {}
                Kept::Assumed(a) if TEST_READS_ONLY.contains(&a) => session.mark_single_assumed_in_test(*o, a),
                Kept::Assumed(a) => session.mark_single_assumed(*o, a),
                // The first subscriber's change was kept through the 3702/3703 arm; the pair's entry covers both.
                Kept::Again(a) => session.replace_single_assumed(*o, Assumption::PartnerLoginMemoKept, a),
                Kept::Refused(what) => refuse_reads(lowered, session, *o, &what),
            }
        }
    }
    session.mark_declared_form(&change);
    left.group1.extend(before.group1_changed(&after));
    left.watch_after(session);
    Ok(())
}

/// Marks SingleInstance codeunit `memo`, which a partner login subscriber changed, so that every read of one of its
/// globals refuses, for `what`, the fact no probe measured.
fn refuse_reads(lowered: &Lowered, session: &mut Session, memo: usize, what: &str) {
    let why = format!(
        "a read of a global of SingleInstance codeunit {}: OnAfterLogin raised to the login subscribers of the partner dependency apps changed it before the first test, and {what}: what BC leaves there is not pinned",
        lowered.program.objects[memo].name
    );
    session.mark_single_unmeasured(memo, why.into());
}

/// After a login step of the apps under test's own subscribers (`install::own_login`) that changed `singles` (codeunit ->
/// globals): notes the changes in `left`, for the partner subscribers after it ([`kept`] refuses), and refuses the reads
/// of each codeunit a partner subscriber changed before it. No probe has an own subscriber next to a partner one that
/// changes the same codeunit (corpus PR 1490 has none). With `memo_alone` (`login::Login::Own`, used because
/// Microsoft's login code refused), a login memo of System Application (`login_memo::microsoft_login_memo`) they
/// changed marks `login-own-memo-alone` at every read of its globals.
pub(crate) fn own_step(
    lowered: &Lowered,
    session: &mut Session,
    singles: Singles,
    left: &mut PartnerLogin,
    memo_alone: bool,
) {
    for (o, globals) in singles {
        let earlier = left.changed_by.entry(o).or_default();
        // A setup-ask fill before it keeps its mark (`partner-login-setup-ask-cache`).
        let partner_before = earlier.iter().any(|c| c.app.is_some() && !c.in_ask);
        earlier.push(Change {
            app: None,
            globals,
            outside_only: false,
            in_ask: false,
        });
        if partner_before {
            let what = "a subscriber of an app under test changed it after a partner subscriber did";
            refuse_reads(lowered, session, o, what);
        } else if memo_alone && crate::login_memo::microsoft_login_memo(lowered, o) {
            session.mark_single_assumed(o, Assumption::LoginOwnMemoAlone);
        }
    }
}

/// What a read of a SingleInstance codeunit a partner login subscriber changed gets ([`kept`]).
#[derive(Debug, PartialEq)]
enum Kept {
    /// What the subscriber left, pinned.
    Pinned,
    /// What the subscribers left, through this assumption entry.
    Assumed(Assumption),
    /// What both subscribers left, through this entry, which replaces the `partner-login-memo-kept` mark of the first.
    Again(Assumption),
    /// Refused: the fact no probe measured, for the reason text.
    Refused(String),
}

/// What the test session gives a read of a global of SingleInstance codeunit `memo` after a partner subscriber of step
/// `step`, of app `by.app`, changed its globals `by.globals` and `changed` codeunits in all; `earlier` are the changes of the
/// login subscribers that ran before it, partner and own ([`own_step`]). The facts, by equality:
/// - Pinned (corpus:"LT PL XA Singles", the subscriber at corpus:"LT PL XA Login Subs"; read at corpus:"LT PL Login Singles A"/PlA_T1_FirstRead_ThenCntPlusOne, corpus:"LT PL Login Singles A"/PlA_T2_AfterCntPlusOne): the step has one
///   subscriber, it changes one SingleInstance codeunit, of its own app, no subscriber changed it before, and that
///   codeunit's globals are two Integers, one List of [Text] and one Text.
/// - Pinned ([`binding_holder`]; corpus:"LT LW Login Wrapper A"/ManualWrappers_AfterLogin): the holder of a manual binding
///   the subscriber made, of the subscriber's own dependency app, that no subscriber changed before.
/// - Assumed (`partner-login-memo-kept`, corpus PR 1490, P2LoginMemoTests.al P2A_02 to P2A_14 and P2B_01): the codeunit
///   is of a dependency app (P2XaLoginMemos.al: XApp A), the subscriber's own app (P2A_02) or an app the subscriber's
///   app depends on (P2A_03, P2A_04: XApp B's subscriber, P2XbLoginMemos.al); no subscriber changed it before, or one
///   partner subscriber of another app did, one of the two is of the codeunit's own app, and they changed other globals
///   (P2A_05: XApp A sets FromA, XApp B sets FromB); and it is codeunit 3702 or 3703 of an app published by Microsoft
///   (Environment Information Impl. and Server Setting Impl., filled by the XApp A subscriber's IsSaaS() call, P2A_06,
///   P2A_11), or of an app of another publisher with globals that are all Boolean, Integer, Text or List of [Text]
///   (P2XaLoginMemos.al codeunits 98490 to 98494).
/// - Assumed through the entries of corpus PR 1571 (al-runner issue 8945, LmLoginCacheTests.al, LmLoginCacheTlTests.al):
///   `partner-login-env-info-pair`, 3702 changed by two subscribers of the same app, IsSandbox() first and IsSaaS() second,
///   both outside any `Global Triggers` raise (`login_memo::env_info_pair`, cell E1); `partner-login-microsoft-cache`, a
///   Microsoft cache codeunit other than 3702 and 3703 that no subscriber changed before, by id, exactly the changed globals
///   and the raise each changed in (`login_memo::microsoft_cache_measured`, cells M1 to M4).
/// - Assumed (`partner-login-azure-ad-subscribers`, open corpus PR 1738; al-runner issue 9699): Azure AD User
///   Subscribers 9034 that no subscriber changed before, its `Initialized` only, outside any raise (the same row table,
///   `login_memo::microsoft_cache_measured`).
/// - Assumed (`partner-login-setup-ask-cache`, open corpus PR 1662; al-runner issue 8945): a codeunit of a partner app,
///   dependency or under test, whose every changed global changed only in the outermost setup ask of the subscriber's write
///   or in the ask nested in its insert raise that an insert subscriber of the codeunit's app made (cell E4), by a setup-ask
///   subscriber of the codeunit's own app, every earlier change of it such a fill or a change by a login
///   subscriber of an app under test (`login_ask_cache::changed_in_own_ask`). A later change of another kind is judged by the other facts as if the fills
///   had not happened, and the fills' mark stays.
/// - Assumed (`partner-login-enum-list-cache`, probe branch `probe-login-cache-unchanged-list-9699`; al-runner issue
///   9699): a partner dependency codeunit of the subscriber's own app that no subscriber changed before, whose globals
///   are Booleans, locked Labels and List of [Enum] of its own app's unextended enums, each changed global changed
///   outside any raise (`login_enum_list_cache::measured`).
fn kept(
    lowered: &Lowered,
    session: &mut Session,
    step: &Step,
    memo: usize,
    by: &By,
    changed: usize,
    earlier: &[Change],
) -> Kept {
    use al_builtins::value::RtType;
    let objs = &lowered.program.objects;
    let (sub_app, memo_app) = (by.app, objs[memo].app);
    let globals = &objs[memo].globals;
    let count = |ty: &RtType| globals.iter().filter(|g| g.ty == *ty).count();
    let list_of_text = RtType::List(Box::new(RtType::Text(None)));
    let shape = (
        globals.len(),
        count(&RtType::Integer),
        count(&list_of_text),
        count(&RtType::Text(None)),
    );
    if step.subscribers.len() == 1 && changed == 1 && earlier.is_empty() && memo_app == sub_app && shape == (4, 2, 1, 1)
    {
        return Kept::Pinned;
    }
    if earlier.is_empty() && memo_app == sub_app && binding_holder(lowered, session, memo, by.globals) {
        return Kept::Pinned;
    }
    let events = &session.engine.events;
    // Every earlier change a fill, or a change by a login subscriber of an app under test (`own_step`).
    let fill_or_own = |c: &Change| c.in_ask || c.app.is_none();
    if earlier.iter().all(fill_or_own) && crate::login_ask_cache::changed_in_own_ask(lowered, events, memo, by) {
        return Kept::Assumed(Assumption::PartnerLoginSetupAskCache);
    }
    if earlier.is_empty() && crate::login_wrapper_cache::empty_fill(lowered, session, memo, by) {
        return Kept::Assumed(Assumption::PartnerLoginWrapperEmptyCache);
    }
    // After setup-ask fills, the facts below judge this change as if the fills had not happened; their mark stays. The
    // enum-list arm reads `all_earlier`: its probe measured no change before the subscriber's.
    let all_earlier = earlier;
    let earlier: Vec<Change> = earlier.iter().filter(|c| !c.in_ask).cloned().collect();
    let earlier = &earlier[..];
    if !lowered.dependency[memo] {
        return Kept::Refused("it is a codeunit of an app under test".into());
    }
    let depends = |a: u32, b: u32| (session.engine.events.apps).answer(|graph| graph.depends(a as usize, b as usize));
    if !(memo_app == sub_app || depends(sub_app, memo_app)) {
        return Kept::Refused(
            "its app is neither the subscriber's app nor an app the subscriber's app depends on".into(),
        );
    }
    if earlier.iter().any(|c| c.app.is_none()) {
        return Kept::Refused("a subscriber of an app under test changed it too".into());
    }
    // P2A_05: XApp A's subscriber and XApp B's change other globals of XApp A's memo.
    match earlier {
        [] => {}
        [
            Change {
                app: Some(a),
                globals: first,
                outside_only,
                ..
            },
        ] if *a == sub_app => {
            let pair = *outside_only && by.outside_raises_only();
            return if pair && crate::login_memo::env_info_pair(lowered, memo, first, by.globals) {
                Kept::Again(Assumption::PartnerLoginEnvInfoPair)
            } else {
                Kept::Refused("two subscribers of the same app changed it".into())
            };
        }
        [e @ Change { app: Some(a), .. }] if *a == memo_app || sub_app == memo_app => {
            if let Some(&g) = e.globals.intersection(by.globals).next() {
                let name = globals.get(g).map_or("?", |g| g.name.as_str());
                return Kept::Refused(format!(
                    "two subscribers changed its global {name}: the order of two subscribers whose changes do not commute is not measured"
                ));
            }
        }
        [_] => return Kept::Refused("two subscribers changed it, neither of them of its own app".into()),
        _ => return Kept::Refused("more than two subscribers changed it".into()),
    }
    let microsoft = (lowered.program.apps.get(memo_app as usize)).is_some_and(|a| a.publisher.trim() == "Microsoft");
    if microsoft {
        return if crate::login_memo::microsoft_login_memo(lowered, memo) {
            Kept::Assumed(Assumption::PartnerLoginMemoKept)
        } else if earlier.is_empty()
            && let Some(entry) = crate::login_memo::microsoft_cache_measured(lowered, memo, by)
        {
            Kept::Assumed(entry)
        } else {
            Kept::Refused(
                "it is a codeunit of an app published by Microsoft other than 3702 and 3703 and not one of the caches \
                 changed as measured"
                    .into(),
            )
        };
    }
    let measured_type =
        |ty: &RtType| matches!(ty, RtType::Boolean | RtType::Integer | RtType::Text(None)) || *ty == list_of_text;
    match globals.iter().find(|g| !measured_type(&g.ty)) {
        None => Kept::Assumed(Assumption::PartnerLoginMemoKept),
        Some(_) if all_earlier.is_empty() && crate::login_enum_list_cache::measured(lowered, memo, by) => {
            Kept::Assumed(Assumption::PartnerLoginEnumListCache)
        }
        Some(other) => Kept::Refused(format!(
            "its global {} is of a type other than Boolean, Integer, Text and List of [Text]",
            other.name
        )),
    }
}

/// Whether SingleInstance codeunit `memo` of a dependency app is in the state of corpus:"LT LW XA Kept Holder" after its
/// login: its globals are one manual subscriber codeunit of its own app, without globals and bound now, and one Boolean,
/// now true, the only one of `changed`, the globals the login subscriber changed.
fn binding_holder(lowered: &Lowered, session: &Session, memo: usize, changed: &BTreeSet<usize>) -> bool {
    use al_builtins::value::RtType;
    let objs = &session.engine.program.objects;
    let globals = &objs[memo].globals;
    let one = |is: &dyn Fn(&RtType) -> bool| match globals.iter().filter(|g| is(&g.ty)).count() {
        1 => globals.iter().position(|g| is(&g.ty)),
        _ => None,
    };
    let subscriber = one(&|ty| match ty {
        RtType::Codeunit(c) => objs[*c as usize].globals.is_empty() && objs[*c as usize].app == objs[memo].app,
        _ => false,
    });
    let bound = one(&|ty| *ty == RtType::Boolean);
    lowered.dependency[memo]
        && globals.len() == 2
        && subscriber.is_some()
        && bound.is_some_and(|g| changed.iter().eq([&g]))
        && session.single_holds_binding(memo)
}

/// One kind of session state other than rows that the partner subscribers changed ([`seen_by_test`]).
#[derive(Clone, Copy)]
enum Left {
    NumberSequences,
    Random,
}

impl Left {
    /// The kinds `change` holds.
    fn of(change: &al_vm::LeftChange) -> Vec<Left> {
        (change.number_sequences.then_some(Left::NumberSequences).into_iter())
            .chain(change.random.then_some(Left::Random))
            .collect()
    }

    /// Whether a test codeunit whose whole static reach is `mine` can see this state.
    fn seen_by(self, mine: &crate::runtime::written::JoinedReach) -> bool {
        use crate::runtime::written::state;
        match self {
            Left::NumberSequences => mine.uses_state(state::NUMBER_SEQUENCE),
            Left::Random => mine.random(),
        }
    }

    /// For a reason text.
    fn what(self) -> String {
        match self {
            Left::NumberSequences => "a number sequence".into(),
            Left::Random => "the Random sequence".into(),
        }
    }
}

/// What of `change` other than SingleInstance globals ([`kept`]) the static reach of the session's test
/// codeunit can see, for a reason text ([`Left::seen_by`]). When part of the reach is not known, or the session has
/// no test codeunit, every change counts, one of isolated storage too. Changed state no test of the codeunit can see stays
/// as the subscribers left it.
fn seen_by_test(lowered: &Lowered, session: &Session, change: &al_vm::LeftChange) -> Option<String> {
    let left = Left::of(change);
    // In a test codeunit's session a change of isolated storage alone is none, whichever the codeunit is: it is not asked,
    // so the logins one codeunit's session ran aside count for the others (`runtime/login_settled.rs`).
    if left.is_empty() && (!change.isolated_storage || session.in_test_codeunit) {
        return None;
    }
    let Some(test) = session.test_object() else {
        return Some(left.first().map_or_else(|| "isolated storage".into(), |l| l.what()));
    };
    let first = *left.first()?;
    crate::login::ask_test_reach(&session.engine, lowered, test, |mine| {
        if let Some(why) = mine.unknown() {
            return Some(format!("{} (part of its reach is not known: {why})", first.what()));
        }
        (left.iter()).find(|l| l.seen_by(mine)).map(|l| l.what())
    })
}

/// Whether the login is to run again aside (`runtime/login_settled.rs`): a partner login subscriber changed an isolated
/// storage entry, and the static reach of the session's codeunit is not known or uses isolated storage. Another codeunit
/// runs on what the one login left, unmarked: it reads a copy as any stored value (corpus PR 3147, codeunit 98180).
pub(crate) fn login_storage_unsettled(lowered: &Lowered, session: &Session) -> bool {
    use crate::runtime::written::state;
    session.login_storage_unsettled()
        && session.test_object().is_none_or(|test| {
            crate::login::ask_test_reach(&session.engine, lowered, test, |mine| {
                mine.unknown().is_some() || mine.uses_state(state::ISOLATED_STORAGE)
            })
        })
}
