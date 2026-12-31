//! What the run's one login on the TestRunnerHub left in a session whose data a codeunit with RequiredTestIsolation =
//! Disabled then carried ([`HeldLogin`], al-testrun runtime/held_login.rs `login_once_on_hub`), and what the login of the
//! one session runner 130450 runs its codeunits in after it left ([`OwnLogin`], [`Session::hold_runner_login`]; corpus PR
//! 1657): the session image of that login, the SingleInstance codeunits it left an instance of, and what the runner noted
//! of the opening. A later session of the same run starts from the carried data with that login's session state thawed
//! in place of a second login ([`Session::thaw_held_login`]), or, where that is not possible, runs its login and has its
//! writes undone ([`Session::undo_login_writes`]). Entry points: [`Session::hold_login`], [`Session::login_held`],
//! [`Session::hold_runner_login`], [`Session::runner_login`]. It also notes, for the marks that ask for it, whether the
//! session's identity was read ([`Session::follow_identity_reads`]).

use crate::globaltriggers::GlobalSetup;
use crate::{Baseline, LoginImage, Session};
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
    /// The tables whose rows the OnRun of an earlier codeunit of the session of `runner` changed so that what the later ones
    /// read rests on an assumption (al-testrun runtime/held_login.rs `onrun_rows_rolled_back`, their one writer).
    pub onrun_changed: Arc<std::collections::BTreeSet<u32>>,
    /// Such an OnRun left rows of a table no login wrote, or a change to isolated storage or a number sequence, for the
    /// later codeunits (the same writer, issue 11837). What BC keeps of the storage and the sequences is not measured.
    pub onrun_kept: bool,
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

/// BC asks the subscribers for a table's setup once per session, and every codeunit on the hub runs in one, while each has
/// a session of its own here that takes only the login's answers (corpus PR 2755, LgnHeldLoginAfterChange.al:572, :627,
/// :682). A later codeunit's ask of a table an earlier one asked is
/// an ask BC does not make: it runs for what the subscribers set in this session's SingleInstance codeunits, which start
/// fresh, but the first answer stands (LgnHeldLoginAfterChange.al:586, :641, :696).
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

    /// The first answer of the setup of `table`, when an earlier codeunit of the hub's session asked it: the ask that starts
    /// now is one BC does not make. The codeunits of runner 130450 run in a session of their own ([`Session::own_login`]).
    pub(crate) fn second_ask(&self, table: usize) -> Option<GlobalSetup> {
        (self.held_logins.asked.get(&table))
            .filter(|_| self.own_login().is_none())
            .cloned()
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

    /// From here on the session notes whether its identity was read: by `SessionId()`, `Session.IsSessionActive`, the id
    /// `Session.StartSession` hands out, or a read of the Session or Active Session table, by Record or RecordRef
    /// (platform/mod.rs `session_table_read`). al-testrun install.rs `CompanyOpenWrites::mark_step_state` asks for it, for
    /// the marks such a read carries (`CompanyOpenWrites::identity_marks`). Each session starts without.
    pub fn follow_identity_reads(&self) {
        self.events.event_stats.identity_read.set(Some(false));
    }

    /// The code that runs next starts with the identity read (`read`) or not yet read; nothing where it is not followed.
    pub fn set_identity_read(&self, read: bool) {
        let note = &self.events.event_stats.identity_read;
        note.set(note.get().map(|_| read));
    }

    /// Whether the session's identity was read since [`Session::set_identity_read`]; `false` where it is not followed.
    pub fn identity_read(&self) -> bool {
        self.events.event_stats.identity_read.get() == Some(true)
    }

    /// Runs `f`, an ask whose answer the session keeps, and says whether it read the session's identity: that read is the
    /// answer's, noted again where the answer is taken again ([`Session::reads_again`]). It is a read of the code that asks
    /// too, except in one of the runner's own steps, which use the answer for triggers no test reads.
    pub(crate) fn identity_read_in<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> (T, bool) {
        let before = self.identity_read();
        self.set_identity_read(false);
        let r = f(self);
        let read = self.identity_read();
        self.set_identity_read(before || (read && self.runner_steps == 0));
        (r, read)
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

    /// The SingleInstance codeunits (object index, ascending) the session holds an instance of.
    pub fn single_instances(&self) -> Vec<usize> {
        let mut singles: Vec<usize> = self.singletons.keys().copied().collect();
        singles.sort_unstable();
        singles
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

    /// See [`HeldLogins::onrun_changed`].
    pub fn tables_onrun_changed(&self) -> &std::collections::BTreeSet<u32> {
        &self.held_logins.onrun_changed
    }

    /// See [`HeldLogins::onrun_kept`].
    pub fn onrun_kept_rows(&self) -> bool {
        self.held_logins.onrun_kept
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
/// Set by al-testrun ([`Session::set_own_login`]) on each session of such a codeunit.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct OwnLogin {
    /// Its `SessionId()`.
    pub id: i32,
    /// The id of the hub session.
    pub hub: i32,
}

impl OwnLogin {
    /// The session runner 130450 runs its codeunits in after the hub session `hub_id`.
    pub fn after(hub_id: i32) -> Self {
        OwnLogin {
            id: hub_id.saturating_add(OWN_SESSION_STRIDE),
            hub: hub_id,
        }
    }
}

impl crate::platform::EventStats {
    /// A read of the session's identity ([`Session::follow_identity_reads`]).
    pub(crate) fn note_identity_read(&self) {
        self.identity_read.set(self.identity_read.get().map(|_| true));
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
    use al_builtins::assumptions::Assumption;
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

    fn answer(r: Result<Value, Signal>) -> String {
        format!("{:?}", r.ok())
    }

    // In the session runner 130450 runs its codeunits in after the held login, the hub session is not active (corpus PR
    // 1657, LgnRunnerSessions.al:439) and the session's own id is (:438). Stopping the hub session from there answers
    // false without an error, like an id no session had (HeldStateCellTests.al HLSC_RunFirst_Stop, HLSC_RunReaderTwo_Stop).
    #[test]
    fn the_runner_session_sees_the_hub_session_inactive_and_stops_nothing() {
        assert_eq!(answer(in_own(true, "Id", vec![])), answer(Ok(Integer(1001))));
        assert_eq!(
            answer(in_own(true, "Active", vec![Integer(1)])),
            answer(Ok(Boolean(false)))
        );
        assert_eq!(
            answer(in_own(true, "Active", vec![Integer(1001)])),
            answer(Ok(Boolean(true)))
        );
        // The hub session's id rests on an assumption, another id is pinned (metadata/session-system/P94Session.al).
        let marked = || al_builtins::assumptions::take_hit_bits().has(Assumption::StopSessionOfTheHubSession);
        al_builtins::assumptions::clear_hits();
        assert_eq!(
            answer(in_own(true, "Stop", vec![Integer(1)])),
            answer(Ok(Boolean(false)))
        );
        assert!(marked());
        assert_eq!(
            answer(in_own(true, "Stop", vec![Integer(99999)])),
            answer(Ok(Boolean(false)))
        );
        assert!(!marked());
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

    // A session told to follow the reads of its identity notes each reader of its id, by Record and by RecordRef, and the id
    // of a session it starts; a routine that reads none of it, and StopSession of an id no session has, note nothing. A
    // session that was not told notes none (issue 11837).
    #[test]
    fn each_read_of_the_session_identity_is_noted_where_it_is_followed() {
        let l = al_testkit::compile(OWN_SRC);
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let session = |followed: bool| {
            let s = Session::new(engine.clone());
            if followed {
                s.follow_identity_reads();
            }
            s
        };
        let run = |followed: bool, routine: &str, args: Vec<Value>| {
            let mut s = session(followed);
            let ri = (s.engine.program.objects[0].routines.iter())
                .position(|r| r.name == routine)
                .expect("routine");
            let inst = s.codeunit_instance(0);
            let r = s.call(0, ri, inst, args);
            assert!(r.is_ok(), "{routine}: {:?}", r.err());
            s.identity_read()
        };
        for (routine, args) in [
            ("Id", vec![]),
            ("Active", vec![Integer(5)]),
            ("Sessions", vec![]),
            ("ActiveByRef", vec![]),
        ] {
            assert!(run(true, routine, args.clone()), "{routine} reads it");
            assert!(!run(false, routine, args), "{routine} where it is not followed");
        }
        assert!(!run(true, "Nothing", vec![]));
        assert!(!run(true, "Stop", vec![Integer(99999)]));
        // The id `StartSession` (and a page background task) hands out follows the session's own (bgsession.rs).
        for followed in [true, false] {
            let mut s = session(followed);
            s.next_background_session_id();
            assert_eq!(s.identity_read(), followed);
        }
    }

    // The read of the identity an ask of the Global Triggers setup made belongs to the answer, so taking it again reads the
    // identity again. It is a read of the code that asks, but not of one of the runner's own steps, whose triggers no test
    // reads; what was read before the ask stays read.
    #[test]
    fn an_asks_read_of_the_identity_is_the_answers_and_not_a_runner_steps() {
        use crate::globaltriggers::GlobalSetup;
        let l = al_testkit::compile("codeunit 50100 C { }");
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        let ask = |s: &mut Session| s.identity_read_in(|s| s.events.event_stats.note_identity_read()).1;
        assert!(!ask(&mut s), "not followed: the login's asks note nothing");
        s.follow_identity_reads();
        assert!(s.in_runner_step(ask));
        assert!(!s.identity_read(), "a runner step's ask counted for the test");
        assert!(ask(&mut s));
        assert!(s.identity_read());
        assert!(!s.identity_read_in(|_| ()).1);
        assert!(
            s.identity_read(),
            "an ask that read nothing took the read before it back"
        );
        for identity in [true, false] {
            s.set_identity_read(false);
            let answer = GlobalSetup {
                identity,
                ..GlobalSetup::default()
            };
            s.reads_again(&answer);
            assert_eq!(s.identity_read(), identity);
        }
    }

    // Two codeunits runner 130450 runs in its one session after the held login: each is a new `Session`, on the data the
    // codeunit before left. The background sessions they start take ids no other background session of that session took,
    // so a worker that keys a row on its `SessionId()` does not collide. The numbering itself is not pinned: only that each
    // id is positive and not the starting session's (corpus:"LT RQ Probe"/ObserveStartSession;
    // corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_RunsInOtherSessionThanTest).
    #[test]
    fn background_sessions_of_two_runner_codeunits_take_distinct_ids() {
        // Each keys a row on its id, so a shared id is an error; the first one starts a session too.
        let l = al_testkit::compile(
            "table 50100 Ids { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } } codeunit 50100 Worker { trigger OnRun() var S: Record Ids; I: Integer; begin S.Id := SessionId(); S.Insert(); Commit(); if S.Count() = 1 then StartSession(I, Codeunit::Worker); end; }",
        );
        let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let own = OwnLogin::after(1);
        let in_own = |s: &mut Session| {
            s.session_id_override = Some(own.id);
            s.set_own_login(Some(own));
            s.hub_disabled = true;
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
            "codeunit 50101 Memo { SingleInstance = true; var N: Integer; procedure Set(V: Integer) begin N := V; end;
                procedure Get(): Integer begin exit(N); end; }",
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
        let memo = |s: &mut Session| {
            let inst = s.codeunit_instance(0);
            format!("{:?}", s.call(0, 1, inst, vec![]).map(|(v, _)| v).ok())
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
        assert_eq!(memo(&mut later), memo(&mut runner));
        assert!(marked(&later), "the start's mark was lost or changed");

        let mut other = started();
        other.refuse_unmeasured_sequence(&key, "why".into());
        let why = other.thaw_held_login(&held);
        assert_eq!(why, Err("the target is not a new session: unmeasured".to_string()));
        assert!(other.singletons.is_empty(), "a refused thaw changed the session");
        assert!(other.check_unmeasured_sequence(&key).is_err());
        assert_eq!(logged_in(&mut other).err(), Some("field unmeasured".to_string()));
    }
}
