//! What the run's one login on the TestRunnerHub left in a session whose data a codeunit with RequiredTestIsolation =
//! Disabled then carried ([`HeldLogin`], al-testrun runtime/held_login.rs `login_once_on_hub`), and what the login of the
//! one session runner 130450 runs its codeunits in after it left ([`OwnLogin`], [`Session::hold_runner_login`]; corpus PR
//! 1657): the session image of that login, the SingleInstance codeunits it left an instance of, and what the runner noted
//! of the opening. A later session of the same run starts from the carried data with that login's session state thawed
//! in place of a second login ([`Session::thaw_held_login`]), or, where that is not possible, runs its login and has its
//! writes undone ([`Session::undo_login_writes`]). In that runner session a read of the session's identity carries the
//! held login's marks ([`Session::mark_identity_reads`]). Entry points: [`Session::hold_login`], [`Session::login_held`],
//! [`Session::hold_runner_login`], [`Session::runner_login`].

use crate::globaltriggers::GlobalSetup;
use crate::{Baseline, LoginImage, Session};
use al_builtins::native::Signal;
use std::sync::Arc;

/// The run's one login, as a Disabled codeunit on the hub carries it (see the module comment). Kept by the session
/// (`Session::login_held`) and by the baselines captured from it (`Baseline::login_held`, not part of the bytes).
pub struct HeldLogin {
    /// The session after the login ([`Session::login_image`]); `Err`: why no image was made.
    pub image: Result<LoginImage, String>,
    /// The SingleInstance codeunits (object index, ascending) the session held an instance of after the login.
    pub singles: Vec<usize>,
    /// What the runner noted of the opening and the assumption marks it relied on (al-testrun `CompanyOpenWrites`,
    /// `HitBits`): a session that thaws the image takes them in place of its own login's.
    pub opened: Box<dyn std::any::Any + Send + Sync>,
    /// The background sessions that the session runner 130450 runs its codeunits in after this login ([`OwnLogin`])
    /// started, over all those codeunits, each a new `Session`: their ids stay apart (`Session::next_background_session_id`).
    pub own_session_starts: std::sync::atomic::AtomicI32,
    /// The data the login ran on, kept only for the login of the session runner 130450 runs its codeunits in after the
    /// held login when it left no image ([`Session::hold_runner_login`]): a later codeunit of that session runs the login
    /// again on it (al-testrun runtime/held_login.rs `runner_login_data`).
    pub ran_on: Option<crate::SharedBaseline>,
}

/// The logins whose writes a session's data holds, each with its image: the run's one login on the hub (`hub`,
/// [`Session::hold_login`]) and the login of the session runner 130450 runs its codeunits in after it (`runner`,
/// [`Session::hold_runner_login`]). Kept by the session and by the baselines captured from it, not by their bytes.
#[derive(Clone, Debug, Default)]
pub struct HeldLogins {
    pub hub: Option<Arc<HeldLogin>>,
    pub runner: Option<Arc<HeldLogin>>,
    /// The Global Triggers setups the codeunits asked that ran in the hub's session before ([`Session::held_logins_left`]).
    pub(crate) asked: FirstAnswers,
}

/// Per table (object index) of an asked Global Triggers setup what the first ask answered (`GlobalSetup::for_later_codeunits`).
pub(crate) type FirstAnswers = Arc<std::collections::BTreeMap<usize, GlobalSetup>>;

impl HeldLogins {
    /// `later`, asked in the hub's session after these, are asked too. The first answer of a table stays.
    pub(crate) fn asked_too(&mut self, later: &FirstAnswers) {
        if self.hub.is_some() && later.keys().any(|t| !self.asked.contains_key(t)) {
            let asked = Arc::make_mut(&mut self.asked);
            for (t, answer) in later.iter() {
                asked.entry(*t).or_insert_with(|| answer.clone());
            }
        }
    }
}

/// An ask of a Global Triggers setup that BC does not make ([`Session::second_ask`]): the first ask's answer, which the
/// session takes ([`GlobalSetup::stands`]), and, where a test carries marks of its own, the marks of who reads what this ask
/// left and the session before it.
pub(crate) struct SecondAsk {
    pub(crate) first: GlobalSetup,
    left: Option<(al_builtins::assumptions::HitBits, crate::setup_ask_left::BeforeAsk)>,
}

/// BC asks the subscribers for a table's setup once per session, and every codeunit on the hub runs in one, while each has
/// a session of its own here that takes only the login's answers (assumption `hub-disabled-login-once`). A later codeunit's
/// ask of a table an earlier one asked is an ask BC does not make: it runs for what the subscribers set in this session's
/// SingleInstance codeunits, which start fresh, but the first answer stands ([`GlobalSetup::stands`]), and a test that can read
/// what it left carries the marks.
impl Session {
    /// The held logins as the later codeunits take them, with the setups this session holds an answer of.
    pub(crate) fn held_logins_left(&self) -> HeldLogins {
        let mut left = self.held_logins.clone();
        if left.hub.is_some() {
            let setups = self.events.global_setups.iter().filter(|(_, s)| s.answered);
            let asked = setups.map(|(&t, s)| (t, s.for_later_codeunits())).collect();
            left.asked_too(&Arc::new(asked));
        }
        left
    }

    /// Notes in `left`, what the codeunit that started from `start` leaves, the setups it asked in the hub's session. Whether
    /// that is one `start` does not hold: the later codeunits must then start from `left`.
    pub fn hand_asked_on(&self, left: &mut Baseline, start: Option<&Baseline>) -> bool {
        if self.own_login().is_some() {
            return false;
        }
        left.held_logins.asked_too(&self.held_logins_left().asked);
        let asked = &left.held_logins.asked;
        start.is_some_and(|s| asked.keys().any(|t| !s.held_logins.asked.contains_key(t)))
    }

    /// Whether an earlier codeunit of the hub's session asked a setup this session holds no answer of.
    pub fn asks_again(&self) -> bool {
        let held = &self.events.global_setups;
        self.held_logins.asked.keys().any(|t| !held.contains_key(t))
    }

    /// Every later ask of a setup an earlier codeunit of the hub's session asked marks what it left with `marks`
    /// ([`Session::second_ask_left`]). Each session starts without.
    pub fn mark_second_asks(&self, marks: al_builtins::assumptions::HitBits) {
        self.events.event_stats.second_ask_marks.set(marks);
    }

    /// The ask of the setup of `table` that starts now, if BC does not make it: an earlier codeunit of the hub's session asked.
    /// The codeunits of runner 130450 run in a session of their own ([`Session::own_login`]).
    pub(crate) fn second_ask(&mut self, table: usize) -> Option<SecondAsk> {
        let first = self
            .held_logins
            .asked
            .get(&table)
            .filter(|_| self.own_login().is_none())?;
        let first = first.clone();
        let marks = self.events.event_stats.second_ask_marks.get();
        let marked = marks != al_builtins::assumptions::HitBits::EMPTY;
        let left = marked.then(|| (marks, crate::setup_ask_left::BeforeAsk::of(self, table)));
        Some(SecondAsk { first, left })
    }

    /// The ask `again` ended with the answer `own` (`None`: it raised an error) and read `uses`. A SingleInstance codeunit it
    /// changed marks its readers; anything else it left, or an error, marks the test that asked, which hands the marks on
    /// (al-testrun runtime/held_login.rs `handed_on`). Returned are the marks of a take of the first answer: none where `own`
    /// is equal; that the first one stands where it is not, only corpus PR 2755 measures (`GlobalSetup::stands`).
    pub(crate) fn second_ask_left(
        &mut self,
        again: &SecondAsk,
        own: Option<&GlobalSetup>,
        uses: &crate::MarkedUses,
    ) -> al_builtins::assumptions::HitBits {
        let Some((marks, before)) = &again.left else {
            return Default::default();
        };
        let (singles, more) = before.left_apart(self, uses, |_| true);
        let unmarked = (singles.into_iter()).filter(|&o| !self.mark_single_asked_again(o, *marks));
        if unmarked.count() > 0 || more || own.is_none() {
            al_builtins::assumptions::add_hit_bits(*marks);
        }
        match own.is_some_and(|own| own.answer() == again.first.answer()) {
            true => Default::default(),
            false => *marks,
        }
    }
}

impl Session {
    /// The session is the one runner 130450 runs its codeunits in after the held login (`None`: it is not). Kept where
    /// the readers of the session's id see it (`EventStats::own_login`); each session starts without.
    pub fn set_own_login(&self, own: Option<OwnLogin>) {
        self.events.event_stats.own_login.set(own);
    }

    /// The session runner 130450 runs its codeunits in after the held login ([`Session::set_own_login`]).
    pub fn own_login(&self) -> Option<OwnLogin> {
        self.events.event_stats.own_login.get()
    }

    /// Every later read of the session's identity in this session adds `marks` to the marks of the code that reads it
    /// (al-testrun runtime/held_login.rs `held_marks`, for the session runner 130450 runs its codeunits in after the held
    /// login, whose id is its own): `SessionId()`, `Session.IsSessionActive`, the id `Session.StartSession` hands out, and a
    /// read of the Session or Active Session table, by Record or RecordRef (platform/mod.rs `session_table_read`). Each
    /// session starts without.
    pub fn mark_identity_reads(&self, marks: al_builtins::assumptions::HitBits) {
        self.events.event_stats.identity_marks.set(marks);
    }

    /// Every later read of the manual event bindings in this session (a question whether a subscriber codeunit is bound, the
    /// bound instances of one) adds `marks` (al-testrun `company_open_marks.rs`: the step that opened the company read a
    /// marked install table and changed the bindings, which any event raised to a manual subscriber reads).
    pub fn mark_binding_reads(&self, marks: al_builtins::assumptions::HitBits) {
        self.events.event_stats.binding_marks.set(marks);
    }

    /// A read of the manual event bindings ([`Session::mark_binding_reads`]).
    pub(crate) fn binding_read(&self) {
        al_builtins::assumptions::add_hit_bits(self.events.event_stats.binding_marks.get());
    }

    /// A read of the session's identity ([`Session::mark_identity_reads`]).
    pub(crate) fn identity_read(&self) {
        self.events.event_stats.identity_read();
    }

    /// The SingleInstance codeunits (object index, ascending) the session holds an instance of.
    pub fn single_instances(&self) -> Vec<usize> {
        let mut singles: Vec<usize> = self.singletons.keys().copied().collect();
        singles.sort_unstable();
        singles
    }

    /// Per SingleInstance codeunit the session holds (object index), what its instance holds as lines that compare across
    /// sessions (`state_render::Render`, each instance numbered on its own); `Err`: why it has no comparable form (a
    /// value with none, or a mark on the instance). al-testrun runtime/held_login.rs `against_fresh` compares a held
    /// login's with a fresh login's.
    pub fn single_states(&self) -> std::collections::BTreeMap<usize, Result<Vec<String>, String>> {
        (self.singletons.iter())
            .map(|(&o, inst)| (o, self.single_state(inst.clone())))
            .collect()
    }

    /// The lines of [`Session::single_states`] for one instance.
    fn single_state(
        &self,
        inst: std::rc::Rc<std::cell::RefCell<al_builtins::value::Instance>>,
    ) -> Result<Vec<String>, String> {
        let mut render = crate::state_render::Render::new(self);
        render
            .value(&al_builtins::value::Value::Codeunit(inst), 0)
            .map(|_| render.lines)
    }

    /// What a new instance of the SingleInstance codeunit `object` holds, as [`Session::single_states`] gives it: what a
    /// read in a session that holds none of it finds. The instance is not kept.
    pub fn single_new_state(&mut self, object: usize) -> Result<Vec<String>, String> {
        let inst = self.instance(object);
        self.single_state(inst)
    }

    /// The tables (object index) whose Global Triggers setup this session holds and `other` answers otherwise or holds
    /// none of (the trigger bits only, `GlobalSetup::answer`). al-testrun runtime/held_login.rs `against_fresh` compares a
    /// session that thawed the held login, whose setups the login image carries (login_image/session_parts.rs
    /// `EventsPart`), with a fresh login's: there a take of the held answer reads the held login (runner issue 10078).
    pub fn setups_differing_from(&self, other: &Session) -> std::collections::BTreeSet<usize> {
        let theirs = &other.events.global_setups;
        (self.events.global_setups.iter())
            .filter(|(t, s)| theirs.get(t).is_none_or(|o| o.answer() != s.answer()))
            .map(|(&t, _)| t)
            .collect()
    }

    /// Adds `marks` to what each held setup of `tables` read ([`setups_differing_from`](Session::setups_differing_from)):
    /// a take of it then carries them ([`Session::reads_again`]).
    pub fn mark_setups_held(
        &mut self,
        tables: &std::collections::BTreeSet<usize>,
        marks: al_builtins::assumptions::HitBits,
    ) {
        for t in tables {
            if let Some(s) = self.events.global_setups.get_mut(t) {
                s.held.add_marks(marks);
            }
        }
    }

    /// `Session.StopSession(n)` in the session runner 130450 runs its codeunits in after the held login: refused when `n`
    /// is the hub session's id, whose stop from there is not measured (assumption `hub-login-later-runners`; the probe
    /// measures only that the hub session is not active there, corpus PR 1657, LgnRunnerSessions.al:439).
    pub(crate) fn stop_of_hub_session(&self, n: i32) -> Result<(), Signal> {
        match self.events.event_stats.own_login.get() {
            Some(own) if n == own.hub_id => Err(Signal::unsupported(
                "Session.StopSession of the hub session, from the session runner 130450 runs its codeunits in after the held login: not measured (assumption `hub-login-later-runners`)",
            )),
            _ => Ok(()),
        }
    }

    /// The session's data now holds what the run's one login wrote, and `image` (taken right after that login) is its
    /// session state. A session that already holds a login keeps the first.
    pub fn hold_login(&mut self, image: Result<LoginImage, String>, opened: Box<dyn std::any::Any + Send + Sync>) {
        if self.held_logins.hub.is_some() {
            return;
        }
        let image = held_image(image);
        self.held_logins.hub = Some(self.held_now(image, opened, None));
    }

    /// The session runner 130450 runs its codeunits in after the held login ran its own login, the first of those
    /// codeunits (al-testrun runtime/held_login.rs `own_session_id`): the session's data now holds what that login wrote,
    /// and `image` (taken right after it) is its session state, which the later codeunits of that session take in place
    /// of a second login (corpus PR 1657, LgnRunnerSessions.al:424, :426, :433). `base`: the session before the login
    /// ([`Session::login_base`]); when the login left no image, the data it ran on is kept from it (frozen, `HeldLogin`
    /// crosses threads with the baselines) where that data has a bytes form. A session that already holds one keeps the
    /// first.
    pub fn hold_runner_login(
        &mut self,
        image: Result<LoginImage, String>,
        opened: Box<dyn std::any::Any + Send + Sync>,
        base: &crate::LoginBase,
    ) {
        if self.held_logins.runner.is_some() {
            return;
        }
        let image = held_image(image);
        let ran_on = (base.data().filter(|_| image.is_err())).and_then(|b| b.freeze().ok());
        self.held_logins.runner = Some(self.held_now(image, opened, ran_on));
    }

    /// The login the session just ran, with its image and the SingleInstance codeunits it holds now.
    fn held_now(
        &self,
        image: Result<LoginImage, String>,
        opened: Box<dyn std::any::Any + Send + Sync>,
        ran_on: Option<crate::SharedBaseline>,
    ) -> Arc<HeldLogin> {
        Arc::new(HeldLogin {
            image,
            singles: self.single_instances(),
            opened,
            own_session_starts: Default::default(),
            ran_on,
        })
    }

    /// See [`Session::hold_runner_login`].
    pub fn runner_login(&self) -> Option<Arc<HeldLogin>> {
        self.held_logins.runner.clone()
    }

    /// The session's data is what a test codeunit left, not the suite's install baseline (`Baseline::codeunit_left`).
    pub fn starts_from_what_a_codeunit_left(&self) -> bool {
        self.codeunit_left
    }

    /// See [`Session::hold_login`].
    pub fn login_held(&self) -> Option<Arc<HeldLogin>> {
        self.held_logins.hub.clone()
    }

    /// Makes this session, which starts from data that holds the login `held` ran ([`Session::login_held`],
    /// [`Session::runner_login`]), hold that login's session state in place of running a second one: the image is
    /// thawed, then the data put back as it was before. The marks the session's start data put on number sequences stay
    /// (`Session::without_start_marks`). `Err`: why not (no image, or the session is not a thaw target); nothing of the
    /// session changed then.
    pub fn thaw_held_login(&mut self, held: &HeldLogin) -> Result<(), String> {
        let image = held.image.as_ref().map_err(Clone::clone)?;
        let before = self.capture_baseline();
        self.without_start_marks(|s| {
            s.thaw_login_image(image).map_err(|not| not.reason())?;
            s.undo_login_writes(&before);
            Ok(())
        })
    }

    /// The image of the login the session just ran, which later codeunits take in its place ([`Session::hold_login`],
    /// [`Session::hold_runner_login`]). The marks the session's start data put on number sequences are not part of it: a
    /// later session has those of its own start data.
    pub fn held_login_image(&mut self, base: &crate::LoginBase) -> Result<LoginImage, String> {
        self.without_start_marks(|s| s.login_image(base).map_err(|not| not.reason()))
    }

    /// Puts back the data of `before`, a capture taken before the session's login ran (or its image was thawed), so
    /// that what the login wrote is gone again; the marks the login left on isolated storage and number sequences stay,
    /// and so does its session state (al-testrun `run.rs` `open_company`).
    pub fn undo_login_writes(&mut self, before: &Baseline) {
        let marks = std::mem::take(&mut self.unmeasured);
        self.restore_baseline(before);
        self.unmeasured = marks;
    }
}

/// The image a later codeunit of the session may thaw ([`Session::thaw_held_login`]): not one that holds a JSON tree.
/// SingleInstance state lasts for the session, so a later codeunit sees what the codeunits before it left
/// (corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft), and the image holds the state right after the
/// login: a JSON value is kept from the login (corpus PR 1869) only for the replay of a login
/// (`login_start.rs`); a later codeunit keeps main's answer for it, its SingleInstance codeunits refused
/// (al-testrun runtime/held_login.rs `held_reads`).
fn held_image(image: Result<LoginImage, String>) -> Result<LoginImage, String> {
    match image {
        Ok(i) if i.holds_json() => Err(
            "the login left a JSON value in a SingleInstance codeunit, which an earlier codeunit may have changed"
                .into(),
        ),
        other => other,
    }
}

/// How far the id of the session runner 130450 runs its codeunits in after the held login is from the hub session's, so
/// that it is none of the ids install sessions (2 + k, al-testrun `install.rs`) and background sessions (the starting
/// session's id plus a count, `bgsession.rs`) take.
const OWN_SESSION_STRIDE: i32 = 1000;

/// The session runner 130450 runs its codeunits in after the held login: one session for all of them, not the hub
/// session (corpus PR 1657, LgnRunnerSessions.al:423 not the hub's; :436 every earlier such codeunit had the same id).
/// Its `SessionId()` and the hub session's id. Set by al-testrun ([`Session::set_own_login`]) on each session of such a
/// codeunit.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct OwnLogin {
    pub id: i32,
    hub_id: i32,
}

impl OwnLogin {
    /// The session runner 130450 runs its codeunits in after the hub session `hub_id`.
    pub fn after(hub_id: i32) -> Self {
        OwnLogin {
            id: hub_id.saturating_add(OWN_SESSION_STRIDE),
            hub_id,
        }
    }
}

/// The marks of the held login. The first two a test carries only where it sees what that login did (al-testrun
/// runtime/held_login.rs `held_marks`); the last one every test of the codeunit carries, so run.rs `open_company` adds it
/// after `held_marks` moved the others.
pub const HELD_LOGIN_MARKS: [al_builtins::assumptions::Assumption; 3] = [
    al_builtins::assumptions::Assumption::HubDisabledLoginOnce,
    al_builtins::assumptions::Assumption::HubLoginLaterRunners,
    al_builtins::assumptions::Assumption::HeldLoginRestState,
];

/// What code whose answer the session keeps read of the held login ([`Session::held_reads_in`]): the marks of
/// [`HELD_LOGIN_MARKS`] it carried (a held single instance's global, the session's identity) and the watched tables it
/// read or wrote (al-data `MemStore::watch_record_begin`; the runner watches the tables the held login wrote). Code that
/// takes the answer again reads them again ([`AskReads::again`]).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct AskReads {
    marks: al_builtins::assumptions::HitBits,
    tables: std::collections::BTreeSet<u32>,
}

impl AskReads {
    /// The marks of [`HELD_LOGIN_MARKS`] the ask carried.
    pub(crate) fn marks(&self) -> al_builtins::assumptions::HitBits {
        self.marks
    }

    /// The marks without the tables.
    pub(crate) fn marks_only(&self) -> AskReads {
        AskReads {
            marks: self.marks,
            ..AskReads::default()
        }
    }

    /// A take of the answer carries `marks` too.
    pub(crate) fn add_marks(&mut self, marks: al_builtins::assumptions::HitBits) {
        self.marks = self.marks | marks;
    }

    /// The answer is taken again: its marks are this test's, and its tables are noted as read again (al-data
    /// `MemStore::note_again`, al-testrun `CompanyOpenWrites::held_hit`).
    pub(crate) fn again(&self, store: &mut al_data::memory::MemStore) {
        al_builtins::assumptions::add_hit_bits(self.marks);
        store.note_again(&self.tables);
    }
}

impl Session {
    /// Runs `f` and gives what it read of the held login ([`AskReads`]). The marks of [`HELD_LOGIN_MARKS`] it made are the
    /// answer's, not this thread's: the caller adds them where the answer is used ([`AskReads::marks`], [`AskReads::again`]);
    /// every other mark it made stays this thread's.
    pub(crate) fn held_reads_in<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> (T, AskReads) {
        use al_builtins::assumptions::{HitBits, add_hit_bits, take_hit_bits};
        let before = take_hit_bits();
        self.store.watch_record_begin();
        let r = f(self);
        let tables = self.store.watch_record_end();
        let made = take_hit_bits();
        let marks = (HELD_LOGIN_MARKS.into_iter())
            .filter(|a| made.has(*a))
            .fold(HitBits::EMPTY, HitBits::with);
        // Every other mark the ask made stays this thread's; the held login's are the answer's.
        add_hit_bits(before | made.without(marks));
        (r, AskReads { marks, tables })
    }
}

/// The thread-locals of al-builtins and al-data a session keeps in step with its own state (session_fields.rs, the
/// "follows" owners: the filter language and the Turkic case rule, `BORN_RESTRICTED`, the store operation count the SQL
/// counters compare), as a second session run on the same thread left them otherwise: al-testrun runtime/run.rs
/// `fresh_login` runs a login in the middle of the session's open, after its thaw set them, and before any code of the
/// session runs. [`ThreadFollows::put_back`] gives them back the values [`ThreadFollows::now`] took.
pub struct ThreadFollows {
    language: i32,
    turkic: bool,
    born_restricted: bool,
    store_ops: u64,
}

impl ThreadFollows {
    /// The values now.
    pub fn now() -> ThreadFollows {
        ThreadFollows {
            language: al_builtins::filter::filter_language(),
            turkic: al_builtins::ops::turkic_code(),
            born_restricted: al_builtins::value::Born::default().0,
            store_ops: al_data::memory::store_ops(),
        }
    }

    /// Sets them back to the values [`ThreadFollows::now`] took.
    pub fn put_back(self) {
        al_builtins::filter::set_filter_language(self.language);
        al_builtins::ops::set_turkic_code(self.turkic);
        al_builtins::value::set_born_restricted(self.born_restricted);
        al_data::memory::set_store_ops(self.store_ops);
    }
}

impl crate::platform::EventStats {
    /// A read of the session's identity: adds the marks [`Session::mark_identity_reads`] set.
    pub(crate) fn identity_read(&self) {
        al_builtins::assumptions::add_hit_bits(self.identity_marks.get());
    }
}

impl std::fmt::Debug for HeldLogin {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("HeldLogin")
            .field("imaged", &self.image.as_ref().map(|_| ()))
            .field("singles", &self.singles)
            .finish_non_exhaustive()
    }
}

#[cfg(test)]
mod tests {
    use super::OwnLogin;
    use crate::{Engine, Session};
    use al_builtins::native::Signal;
    use al_builtins::value::Value::{self, Boolean, Integer};

    const OWN_SRC: &str = r#"
codeunit 50100 Probe
{
    procedure Id(): Integer
    begin
        exit(SessionId());
    end;
    procedure Active(Id: Integer): Boolean
    begin
        exit(Session.IsSessionActive(Id));
    end;
    procedure Stop(Id: Integer): Boolean
    begin
        exit(Session.StopSession(Id));
    end;
    procedure Sessions(): Boolean
    var
        S: Record Session;
    begin
        exit(S.IsEmpty());
    end;
    procedure ActiveByRef(): Integer
    var
        R: RecordRef;
    begin
        R.Open(Database::"Active Session");
        exit(R.Count());
    end;
    procedure Nothing(): Integer
    begin
        exit(1 + 2);
    end;
}
table 2000000009 Session
{
    fields { field(1; "Connection ID"; Integer) { } field(2; "User ID"; Text[132]) { } field(3; "My Session"; Boolean) { }
        field(5; "Login Time"; Time) { } field(6; "Login Date"; Date) { } field(16; "Database Name"; Text[128]) { }
        field(17; "Application Name"; Text[80]) { } field(18; "Login Type"; Option) { OptionMembers = ,,"Username and Password"; }
        field(19; "Host Name"; Text[250]) { } }
    keys { key(PK; "Connection ID") { } }
}
table 2000000110 "Active Session"
{
    fields { field(1; "User SID"; Guid) { } field(2; "Server Instance ID"; Integer) { } field(3; "Session ID"; Integer) { }
        field(4; "Server Computer Name"; Text[250]) { } field(5; "Server Instance Name"; Text[250]) { }
        field(6; "User ID"; Text[132]) { } field(7; "Client Type"; Option) { OptionMembers = "Windows Client",,,,,Background,,"Web Client"; }
        field(9; "Login Datetime"; DateTime) { } field(10; "Database Name"; Text[250]) { } field(11; "Session Unique ID"; Guid) { } }
    keys { key(PK; "Server Instance ID", "Session ID") { } }
}
"#;

    /// Calls `routine` of the probe in a session whose host answers id 1, made the session runner 130450 runs its
    /// codeunits in after the held login when `own` (al-testrun sets the host's id to `OwnLogin::id` too).
    fn in_own(own: bool, routine: &str, args: Vec<Value>) -> Result<Value, Signal> {
        let l = al_testkit::compile(OWN_SRC);
        let own = own.then(|| OwnLogin::after(1));
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        if let Some(own) = own {
            s.session_id_override = Some(own.id);
        }
        s.set_own_login(own);
        let ri = (s.engine.program.objects[0].routines.iter())
            .position(|r| r.name == routine)
            .expect("routine");
        let inst = s.codeunit_instance(0);
        s.call(0, ri, inst, args).map(|(v, _)| v)
    }

    fn refused(r: &Result<Value, Signal>) -> bool {
        matches!(r, Err(Signal::Unsupported(_)))
    }

    fn answer(r: Result<Value, Signal>) -> String {
        format!("{:?}", r.ok())
    }

    // In the session runner 130450 runs its codeunits in after the held login, the hub session is not active (corpus PR
    // 1657, LgnRunnerSessions.al:439) and the session's own id is (:438). Stopping the hub session from there is not
    // measured: refused. An id no session had keeps main's answer (corpus:"Test Session Complete"/Session_IsSessionActive_InvalidSession_ReturnsFalse).
    #[test]
    fn the_runner_session_sees_the_hub_session_inactive_and_refuses_to_stop_it() {
        assert_eq!(answer(in_own(true, "Id", vec![])), answer(Ok(Integer(1001))));
        assert_eq!(
            answer(in_own(true, "Active", vec![Integer(1)])),
            answer(Ok(Boolean(false)))
        );
        assert_eq!(
            answer(in_own(true, "Active", vec![Integer(1001)])),
            answer(Ok(Boolean(true)))
        );
        assert!(refused(&in_own(true, "Stop", vec![Integer(1)])));
        assert_eq!(
            answer(in_own(true, "Stop", vec![Integer(99999)])),
            answer(Ok(Boolean(false)))
        );
        // Main's answers outside that session: the host's own id is active, another is not.
        assert_eq!(
            answer(in_own(false, "Active", vec![Integer(1)])),
            answer(Ok(Boolean(true)))
        );
        assert_eq!(
            answer(in_own(false, "Stop", vec![Integer(99999)])),
            answer(Ok(Boolean(false)))
        );
    }

    // A session whose identity reads are marked (runner issue 10078): each reader of its id adds the marks, by Record and by
    // RecordRef, and the id of a session it starts; a routine that reads none of it adds none, nor does StopSession of an id no session has, whose answer is
    // false in any session. A session that was not told adds none.
    #[test]
    fn each_read_of_the_session_identity_adds_the_marks_set_for_it() {
        use al_builtins::assumptions::{self as a, Assumption, HitBits};
        let marks = HitBits::EMPTY.with(Assumption::HubLoginLaterRunners);
        let l = al_testkit::compile(OWN_SRC);
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let run = |set: bool, routine: &str, args: Vec<Value>| {
            let mut s = Session::new(engine.clone());
            if set {
                s.mark_identity_reads(marks);
            }
            let ri = (s.engine.program.objects[0].routines.iter())
                .position(|r| r.name == routine)
                .expect("routine");
            a::clear_hits();
            let inst = s.codeunit_instance(0);
            let r = s.call(0, ri, inst, args);
            assert!(r.is_ok(), "{routine}: {:?}", r.err());
            a::take_hit_bits().has(Assumption::HubLoginLaterRunners)
        };
        for (routine, args) in [
            ("Id", vec![]),
            ("Active", vec![Integer(5)]),
            ("Sessions", vec![]),
            ("ActiveByRef", vec![]),
        ] {
            assert!(run(true, routine, args.clone()), "{routine} adds the marks");
            assert!(!run(false, routine, args), "{routine} without the marks set");
        }
        assert!(!run(true, "Nothing", vec![]));
        assert!(!run(true, "Stop", vec![Integer(99999)]));
        // The id `StartSession` (and a page background task) hands out follows the session's own (bgsession.rs).
        for set in [true, false] {
            let mut s = Session::new(engine.clone());
            if set {
                s.mark_identity_reads(marks);
            }
            a::clear_hits();
            s.next_background_session_id();
            assert_eq!(a::take_hit_bits().has(Assumption::HubLoginLaterRunners), set);
        }
    }

    // Two codeunits runner 130450 runs in its one session after the held login: each is a new `Session`, on the data the
    // codeunit before left. The background sessions they start take ids no other background session of that session took,
    // so a worker that keys a row on its `SessionId()` does not collide. The numbering itself is not pinned: only that each
    // id is positive and not the starting session's (corpus:"LT RQ Probe"/ObserveStartSession;
    // corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_RunsInOtherSessionThanTest).
    #[test]
    fn background_sessions_of_two_runner_codeunits_take_distinct_ids() {
        let l = al_testkit::compile("codeunit 50100 Worker { trigger OnRun() begin end; }");
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let own = OwnLogin::after(1);
        let in_own = |s: &mut Session| {
            s.session_id_override = Some(own.id);
            s.set_own_login(Some(own));
        };
        let mut first = Session::new(engine.clone());
        first.hold_login(Err("none".into()), Box::new(()));
        in_own(&mut first);
        let a = first
            .start_background_session(50100, None, None, None)
            .expect("first start");
        let left = first.capture_baseline();
        let mut second = Session::new(engine);
        second.restore_baseline(&left);
        in_own(&mut second);
        let b = second
            .start_background_session(50100, None, None, None)
            .expect("second start");
        assert_ne!(
            a, b,
            "the second codeunit's first background session took the first one's id"
        );
        assert!(a > 0 && b > 0 && a != own.id && b != own.id);
    }

    // The marks the login left on number sequences stay after its writes are undone; the restore alone drops them.
    #[test]
    fn undoing_the_login_writes_keeps_the_unmeasured_marks() {
        let l = al_testkit::compile("codeunit 50100 C { }");
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        let before = s.capture_baseline();
        s.refuse_unmeasured_sequence(&("CRONUS".into(), "Seq".into()), "why".into());
        s.undo_login_writes(&before);
        assert!(!s.unmeasured.as_new());
        s.restore_baseline(&before);
        assert!(
            s.unmeasured.as_new(),
            "a plain restore drops the marks, so the undo must keep them"
        );
    }

    // The marks a session's start data puts on number sequences (`Baseline::later_codeunit_sequences`) are not the
    // login's: a session that starts with them takes the held login from its image and keeps them, neither lost nor
    // doubled. The runner login of such a session leaves an image too. A mark that is not the start's (a call of the
    // login's code) refuses both, as before.
    #[test]
    fn a_session_with_marks_of_its_start_data_takes_and_leaves_a_held_login() {
        use al_builtins::assumptions::{self as a, Assumption, HitBits};
        let l = al_testkit::compile(
            "codeunit 50101 Memo { SingleInstance = true; var N: Integer; procedure Set(V: Integer) begin N := V; end; }",
        );
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let key = ("CRONUS".to_string(), "Seq".to_string());
        let mark = Assumption::DisabledTestSequenceNextCodeunit;
        let started = || {
            let mut s = Session::new(engine.clone());
            let mut start = s.capture_baseline();
            start.later_codeunit_sequences.insert((key.clone(), mark));
            s.restore_baseline(&start);
            assert!(!s.unmeasured.as_new(), "the start data marks the sequence");
            s
        };
        let logged_in = |s: &mut Session| {
            let base = s.login_base();
            let inst = s.codeunit_instance(0);
            assert!(s.call(0, 0, inst, vec![Integer(5)]).is_ok());
            s.held_login_image(&base)
        };
        let marked = |s: &Session| {
            a::clear_hits();
            s.check_unmeasured_sequence(&key).is_ok() && a::take_hit_bits() == HitBits::EMPTY.with(mark)
        };

        let mut runner = started();
        let image = logged_in(&mut runner);
        assert_eq!(image.as_ref().err(), None);
        assert!(marked(&runner));
        runner.hold_login(image, Box::new(()));
        let held = runner.login_held().expect("held");

        let mut later = started();
        assert_eq!(later.thaw_held_login(&held), Ok(()));
        assert_eq!(later.single_states(), runner.single_states());
        assert!(marked(&later), "the start's mark was lost or changed");

        let mut other = started();
        other.refuse_unmeasured_sequence(&key, "why".into());
        let why = other.thaw_held_login(&held);
        assert_eq!(why, Err("the target is not a new session: unmeasured".to_string()));
        assert!(other.single_states().is_empty(), "a refused thaw changed the session");
        assert!(other.check_unmeasured_sequence(&key).is_err());
        assert_eq!(logged_in(&mut other).err(), Some("field unmeasured".to_string()));
    }

    // What two sessions hold in a SingleInstance codeunit compares equal only when its globals are equal; a marked
    // instance has no comparable form; a new instance compares equal to one whose globals hold their defaults.
    #[test]
    fn single_states_compare_by_value_across_sessions() {
        let l = al_testkit::compile(
            "codeunit 50101 Memo { SingleInstance = true; var N: Integer; procedure Set(V: Integer) begin N := V; end; }",
        );
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let set = |s: &mut Session, v: i32| {
            let inst = s.codeunit_instance(0);
            assert!(s.call(0, 0, inst, vec![Integer(v)]).is_ok());
            s.single_states()
        };
        let mut c = Session::new(engine.clone());
        let new = c.single_new_state(0);
        assert!(c.single_states().is_empty());
        assert_eq!(new, set(&mut c, 0)[&0]);
        let (mut a, mut b) = (Session::new(engine.clone()), Session::new(engine));
        let one = set(&mut a, 1);
        assert_eq!(one, set(&mut b, 1));
        assert_ne!(one, set(&mut b, 2));
        a.mark_single_unmeasured(0, "probe".into());
        assert!(a.single_states()[&0].is_err());
    }
    // The Global Triggers setups a session took from the held login's image against a fresh login's (runner issue 10078,
    // review of PR 10105 round 2): a table whose answer differs, or that only the held side asked, takes the marks, so a
    // take of it carries them; an equal answer stays unmarked, whatever else its ask read.
    #[test]
    fn a_held_setup_another_login_answers_otherwise_takes_the_marks() {
        use crate::globaltriggers::GlobalSetup;
        use al_builtins::assumptions::{self as a, Assumption, HitBits};
        let l = al_testkit::compile("codeunit 50100 C { }");
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let (mut held, mut fresh) = (Session::new(engine.clone()), Session::new(engine));
        let on = GlobalSetup {
            insert: true,
            ..GlobalSetup::default()
        };
        held.events.global_setups.insert(0, GlobalSetup::default());
        held.events.global_setups.insert(1, on.clone());
        held.events.global_setups.insert(2, GlobalSetup::default());
        fresh.events.global_setups.insert(0, on.clone());
        fresh
            .events
            .global_setups
            .insert(1, GlobalSetup { delete: false, ..on });
        fresh.events.global_setups.insert(3, GlobalSetup::default());
        let differ = held.setups_differing_from(&fresh);
        assert_eq!(differ, [0, 2].into_iter().collect());
        let marks = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
        held.mark_setups_held(&differ, marks);
        for (t, marked) in [(0, true), (1, false), (2, true)] {
            a::clear_hits();
            held.events.global_setups[&t].held.clone().again(&mut held.store);
            assert_eq!(
                a::take_hit_bits().has(Assumption::HubDisabledLoginOnce),
                marked,
                "table {t}"
            );
        }
    }

    // A setup ask's marks of the held login are the answer's, not the thread's (the runner's OnRun asks first, and the tests
    // it runs before must not carry them): `held_reads_in` hands them over in the `AskReads` and leaves the thread as it
    // was; `carry_ask_marks` adds them only where a test's own code asks, not in a runner step.
    #[test]
    fn a_setup_ask_marks_go_to_the_answer_and_reach_a_test_only_from_its_own_ask() {
        use al_builtins::assumptions::{self as a, Assumption, HitBits};
        let l = al_testkit::compile("codeunit 50100 C { }");
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        a::clear_hits();
        let other = HitBits::EMPTY.with(Assumption::ClearSharedCodeunit);
        let ((), held) = s.held_reads_in(|_| a::add_hit_bits(other.with(Assumption::HubDisabledLoginOnce)));
        assert_eq!(held.marks(), HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce));
        assert_eq!(
            a::take_hit_bits(),
            other,
            "the held login's marks stayed on the thread, or another mark was lost"
        );
        s.in_runner_step(|s| s.carry_ask_marks(&held));
        assert_eq!(
            a::take_hit_bits(),
            HitBits::EMPTY,
            "a runner step's ask marked the tests"
        );
        s.carry_ask_marks(&held);
        assert_eq!(a::take_hit_bits(), held.marks());
    }
}
