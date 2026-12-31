//! The login of the test session (al-runner issue 7343). System Application's "System Initialization Impl." subscribes to
//! Company Triggers `OnCompanyOpenCompleted` and raises "System Initialization".`OnAfterLogin` there; Base Application's
//! "Checklist Events" subscribes to that for a Web, Windows or Desktop client and, while the checklist is not set up,
//! calls `Checklist.InitializeGuidedExperienceItems()`, which raises "Guided Experience".`OnRegisterAssistedSetup`.
//!
//! Pinned (corpus master corpus:"LGN Login Checklist Tests", corpus PR 1231, measured on BC 27.5, 28.5
//! and 29.0): the test session is a Web client with GuiAllowed (corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw); before the first test it raised
//! `OnRegisterAssistedSetup`, then `OnAfterLogin`, once each, in the test session (corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw); the row the app's
//! `OnRegisterAssistedSetup` subscriber inserted is there in the first test and still there in the second, without the
//! test registering it (corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw, corpus:"LGN Login Checklist Tests"/LoginChecklist_SecondTest_NotRaisedAgain), the checklist counts as set up (corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw), and the second test
//! sees no further raise (corpus:"LGN Login Checklist Tests"/LoginChecklist_SecondTest_NotRaisedAgain).
//!
//! The runtime models the login in one of two ways ([`decide`]), before the first test, and what it writes stays in the
//! session, committed:
//! - **Raise**: the dependency apps' Company Triggers `OnCompanyOpenCompleted` subscribers run with the apps under test's
//!   own (`install::test_session_company_open`): the real code of Microsoft's apps, which raises both events. Microsoft's
//!   code that cannot run here refuses the codeunit. Used for a test codeunit that can see what an app under test's login
//!   subscriber leaves; when those subscribers read what the dependency apps' login code writes ([`reads_microsofts_login`]:
//!   the checklist setup, `SystemInitialization.IsInProgress()`, a Guided Experience row other than through a call keyed
//!   on the app's own object, a memo of System Application's); when an app under test subscribes to `OnRegisterManualSetup` or
//!   `OnRegisterGuidedExperienceItem`, whose raise at login no corpus test pins ([`RAISE_ONLY`]); and when the checklist is
//!   already set up, where Microsoft's code does not raise `OnRegisterAssistedSetup` (the pin's header, :10, does not
//!   measure that case).
//!   - **After a refusal**: where only System Application's login memos, read as corpus PR 1490 measured, made
//!     Microsoft's code decide, and that code refused (not an AL error), the codeunit runs again from a new session
//!     with Own (`Login::Raise { fallback }`, `login_memo.rs`, assumption `login-own-memo-alone`).
//! - **Own**: otherwise, in the session the pin measured (a Web client with GuiAllowed), the two events are raised to the
//!   apps under test's own subscribers only, in the order the login raises them (:140), where "System Initialization
//!   Impl." would raise the login ([`LOGIN_RAISER`]). The event code runs them, so `OnAfterLogin` stays an isolated event:
//!   a subscriber's error is rolled back and the session goes on (codeunits/TestIsolatedEventSubscriberError.al), as on
//!   the Raise path; an error in an `OnRegisterAssistedSetup` subscriber (not isolated) refuses the codeunit.
//!   - **Watched**: in a session the pin does not cover, the same subscribers run, and what BC does there is not known: a
//!     session without a client (`--no-client`), where which login events BC raises is not pinned, and
//!     RequiredTestIsolation = Disabled, where how the login's writes meet what an earlier codeunit left is not pinned (the
//!     reason `run.rs` does not run such a codeunit whose session raised the login). A test that reads or writes a table
//!     they wrote, through any path, is not run (the store's watch, `install::CompanyOpenWrites`); when they changed the
//!     session language, WorkDate, a number sequence or isolated storage, the codeunit is not run, and so it is when their
//!     static reach binds a manual subscriber, reseeds `Random`, or writes a codeunit global the test codeunit reads.
//!
//! What is still not modelled, in one list:
//! - What Microsoft's login code adds around the app's subscribers (Microsoft's subscribers to the events, the checklist
//!   setup) is there only on the Raise path. [`decide`] raises the login for a test codeunit whose static reach can see
//!   the tables or the state the app's subscribers leave; another one that reads what only Microsoft's login code leaves
//!   runs without it. The partner dependency apps' `OnAfterLogin` subscribers also run off the Raise path, in a session
//!   with a client and Codeunit isolation (`partner_login.rs`); their subscribers to the Guided Experience events, and
//!   a partner subscriber the compile left out, do not.
//! - Own: the subscribers leave alone what they leave inside the login. Registered as the assumption
//!   `login-own-registration-reads-alone`, marked when a test touches a table they wrote.
//! - Own: whether the checklist is set up is asked before the app's own Company Triggers subscribers run; one that marks
//!   it done there would change what Microsoft's code does at the login.
//! - Own: a subscriber of an app under test that was not compiled is not refused by the raise (`Session::raise_to`
//!   leaves out the not-compiled check, whose entries do not say their app).
//! - Own: an application area a subscriber sets is cleared when the first test starts, as for every test (not pinned
//!   either way).
//!
//! The test session's login (al-runner issues 7343, 7717), and the one list of what it does not
//! model: for a test codeunit that can see what an app under test's subscriber to "System
//! Initialization" `OnAfterLogin` or "Guided Experience" `OnRegisterAssistedSetup` leaves (`decide`),
//! `install::test_session_company_open` also runs the dependency apps' Company Triggers
//! `OnCompanyOpenCompleted` subscribers, which raise the login (`Login::Raise`); also when those
//! subscribers read what the dependency apps' login code writes (`reads_microsofts_login`, except
//! calls of Guided Experience or Checklist keyed on a constant own object), subscribe to
//! OnRegisterManualSetup or OnRegisterGuidedExperienceItem (`RAISE_ONLY`), or the checklist is set up
//! (`checklist_set_up`); a test that touches a table the own subscribers wrote marks `login-own-
//! registration-reads-alone` (`CompanyOpenWrites::watch_hit`); otherwise it raises the two events to
//! the apps under test's own subscribers only (`Login::Own`, `install::own_login`, al-vm
//! `Session::raise_to`), watched under `--no-client` and Disabled isolation
//! (`install::CompanyOpenWrites::watched_login`, al-vm `state_stamp.rs`, `watched_state`);
//! `state_objects` for the baseline rule. Entry points: `decide`, `Login`, `LOGIN_RAISER`,
//! `state_objects`.

use crate::runtime::written::{
    JoinedReach, ReachFacts, ReachIndex, global_triggers_reach_facts, login_subscriber_reach_facts,
    login_subscribers_reach_without, state, union_call_reach_facts, union_reach_facts_without_database_events,
};
use al_sema::lower::Lowered;
use al_vm::Engine;
use al_vm::events::Registry;
use std::collections::BTreeSet;
use std::sync::OnceLock;

/// Why the login of a session is watched ([`decide`]'s `watched`): it has no client ([`NO_CLIENT`]), or runs under
/// RequiredTestIsolation = Disabled (`disabled`, [`DISABLED`]); `None`: it is not.
pub(crate) fn watched(session: &al_vm::Session, disabled: bool) -> Option<&'static str> {
    if session.is_clientless_session() {
        Some(NO_CLIENT)
    } else if disabled {
        Some(DISABLED)
    } else {
        None
    }
}

/// Which run of a test codeunit asks for its login ([`decide`]).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash)]
pub(crate) enum LoginRun {
    /// The codeunit's run.
    #[default]
    First,
    /// The open again after Microsoft's login code refused (`install::NotOpened::retry_own_login`).
    OwnAfterMicrosoftRefused,
    /// The codeunit's second run, for its tests refused on a SingleInstance codeunit a partner login subscriber changed
    /// (`runtime/second_login.rs`, ADR-046 amendment 12).
    MicrosoftAfterHolderRefused,
}

/// Whether the login of test codeunit `test` is raised through Microsoft's code in a session `watched` like this, on the
/// run `login_run` of the codeunit: [`decide`] answers [`Login::Raise`] and the session has
/// a client. `Some(fallback)` is its answer, the only login a session can replay (`login_start.rs`); the login key holds
/// it, so two codeunits with another answer never share a start. Once per engine, codeunit, watch and run. A codeunit
/// that becomes `Raise` only because the checklist is set up (`install::open_test_session_company`) runs its login.
pub(crate) fn raised(
    engine: &Engine,
    lowered: &Lowered,
    test: usize,
    watched: Option<&'static str>,
    login_run: LoginRun,
) -> Option<bool> {
    type Raises = std::sync::Mutex<std::collections::HashMap<(usize, Option<&'static str>, LoginRun), Option<bool>>>;
    #[derive(Default)]
    struct Memo(Raises);
    let memo = engine.derived(Memo::default);
    if let Some(&known) = memo
        .0
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner)
        .get(&(test, watched, login_run))
    {
        return known;
    }
    let raised = match (watched != Some(NO_CLIENT)).then(|| decide(engine, lowered, test, watched, login_run)) {
        Some(Login::Raise { fallback }) => Some(fallback),
        _ => None,
    };
    memo.0
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner)
        .insert((test, watched, login_run), raised);
    raised
}

/// How the test session of a test codeunit models the login ([`decide`]).
pub(crate) enum Login {
    /// No app under test subscribes to a login event: nothing to model.
    None,
    /// The login is raised before the first test, through Microsoft's code. `fallback`: Microsoft's code is raised only
    /// because the subscribers read System Application's login memos the way `login_memo::filled_alone` accepts, and
    /// the test codeunit passes `login_memo::test_reads_measured`: when that code refuses (a refusal, not an AL error),
    /// the codeunit runs again from a new session with [`LoginRun::OwnAfterMicrosoftRefused`] (`runtime::run`), which gives
    /// [`Login::Own`] with `memo_alone`.
    Raise { fallback: bool },
    /// The login events are raised to the apps under test's own subscribers only, before the first test, in this order:
    /// (publisher object, publisher routine, the subscribers (object, routine)). `watched`: why what BC does in this
    /// session is not known ([`NO_CLIENT`], [`DISABLED`]); a test that touches a table they wrote is then not run.
    /// `memo_alone`: Own is used only because Microsoft's login code refused (`Raise { fallback }`); the subscribers' fill
    /// of the login memos marks `login-own-memo-alone` at their reads (`partner_login::own_step`).
    Own {
        events: Vec<OwnEvent>,
        watched: Option<&'static str>,
        memo_alone: bool,
    },
    /// The login is watched in this session and the test codeunit can see what the subscribers leave besides rows: the
    /// codeunit is not run.
    Refused(String),
}

/// One login event raised to the apps under test's own subscribers ([`Login::Own`]).
#[derive(Clone)]
pub(crate) struct OwnEvent {
    /// The publisher routine (object, routine).
    pub publisher: (usize, usize),
    /// Lower-case event name.
    pub event: &'static str,
    /// The subscribers in apps under test (object, routine), in the order the session runs them.
    pub subscribers: Vec<(usize, usize)>,
}

use al_ir::LOGIN_EVENTS;

/// The event System Application's Company Triggers `OnCompanyOpen` subscriber raises, before the apps' own `OnCompanyOpen`
/// subscribers ([`LOGIN_RAISER`]); the others of [`LOGIN_EVENTS`] follow it in `OnCompanyOpenCompleted`.
pub(crate) const INITIALIZATION: &str = "onafterinitialization";

/// The login events whose raise at login no corpus test pins (review of al-runner issue 7717, round four, probes p12,
/// p12b): a subscriber of an app under test to one of them gets the login raised through Microsoft's code, which
/// decides. A probe next to corpus:"LGN Login Checklist Tests" can let Own raise them (docs/probes-needed.md).
const RAISE_ONLY: &[&str] = &["onregistermanualsetup", "onregisterguidedexperienceitem"];

/// Microsoft's facade codeunits whose procedures read the rows of the object they are given
/// ([`reads_microsofts_login`]): "Guided Experience" and "Checklist" (System Application).
const KEYED_FACADES: &[(u32, &str)] = &[(1990, "Guided Experience"), (1992, "Checklist")];

/// The id of System Application's "System Initialization Impl.", whose Company Triggers `OnCompanyOpenCompleted`
/// subscriber `InitCompany` raises the login: the apps under test's own login subscribers run where it runs, among the
/// `OnCompanyOpenCompleted` subscribers in codeunit id order, the order the Raise path runs them in
/// (`install::test_session_company_open`).
pub(crate) const LOGIN_RAISER: u32 = 151;

/// Why what the login does in a session without a client is not known ([`Login::Own`]).
pub(crate) const NO_CLIENT: &str = "the login was not raised for this test codeunit, and which login events BC raises in a session without a client (--no-client) is not pinned";

/// Why the login is not raised for a test codeunit that can see what it leaves, in a session without a client.
pub(crate) const NO_CLIENT_RAISE: &str = "which login events BC raises in a session without a client (--no-client) is not pinned, and this test codeunit can see what the login leaves";

/// Why what the login does under RequiredTestIsolation = Disabled is not known ([`Login::Own`]).
pub(crate) const DISABLED: &str = "the login was not raised for this test codeunit, and under RequiredTestIsolation = Disabled how what the login writes meets what an earlier codeunit left is not pinned";

/// The login events the apps under test subscribe to ([`own_events`]), their subscribers, and the reach of the
/// subscribers of the `Global Triggers` database events without them, which the walk of every test codeunit that writes
/// shares ([`JoinedReach`]). Made once per engine.
struct LoginSubscribers {
    own_events: Vec<OwnEvent>,
    subs: Vec<(usize, usize)>,
    database_events: OnceLock<ReachFacts>,
}

/// What the apps under test's login subscribers leave: the facts of their reach ([`login_subscriber_reach_facts`]), and
/// the codeunits of the apps under test whose state they keep; and whether they read what the dependency apps' login code writes
/// before them. Made once per engine.
#[derive(Default)]
struct LoginLeaves {
    facts: ReachFacts,
    state: BTreeSet<usize>,
    /// Why the subscribers read what the dependency apps' login code writes before them ([`reads_microsofts_login`]).
    reads_microsoft: Option<String>,
    /// The only reads of `reads_microsoft` are of System Application's login memos, read the way
    /// `login_memo::filled_alone` accepts.
    memo_only: bool,
    /// The tables the dependency apps' login code writes ([`reads_microsofts_login`]).
    ms_writes: BTreeSet<u32>,
}

/// The login events an app under test subscribes to automatically, in the order the login raises them, each with its
/// publisher routine and its subscribers in apps under test in the order the session runs them.
pub(crate) fn own_events(lowered: &Lowered, events: &Registry) -> Vec<OwnEvent> {
    events_raised_to(lowered, events, |o| !lowered.dependency[o])
}

/// Each of the [`LOGIN_EVENTS`] with its automatic subscribers in the objects `takes` selects, if any: the test session's
/// ([`own_events`]) and a started session's ([`crate::started_open`]).
pub(crate) fn events_raised_to(lowered: &Lowered, events: &Registry, takes: impl Fn(usize) -> bool) -> Vec<OwnEvent> {
    let objects = &lowered.program.objects;
    let mut out = Vec::new();
    for &(id, name, event) in LOGIN_EVENTS {
        for (i, o) in objects.heads().iter().enumerate() {
            if !(o.is_kind(al_ir::ObjKind::Codeunit)
                && lowered.dependency.get(i).copied().unwrap_or(false)
                && o.id == Some(id)
                && o.name.eq_ignore_ascii_case(name))
            {
                continue;
            }
            let Some(&(_, r)) = events
                .publishers
                .iter()
                .find(|((po, _), p)| *po == i && p.event == event)
                .map(|(k, _)| k)
            else {
                continue;
            };
            let subs: Vec<(usize, usize)> = events
                .subscribers
                .get(&(i, event.to_string()))
                .into_iter()
                .flatten()
                .filter(|s| !s.manual && takes(s.object))
                .map(|s| (s.object, s.routine))
                .collect();
            if !subs.is_empty() {
                out.push(OwnEvent {
                    publisher: (i, r),
                    event,
                    subscribers: subs,
                });
            }
        }
    }
    out
}

/// The automatic subscribers, of any app, to "System Initialization".`OnAfterLogin` ([`LOGIN_EVENTS`]): the routines a
/// partner app's login runs ([`crate::partner_login`]).
pub(crate) fn after_login_subscribers(lowered: &Lowered, events: &Registry) -> std::rc::Rc<[(usize, usize)]> {
    let Some(&event) = LOGIN_EVENTS.iter().find(|e| e.2 == "onafterlogin") else {
        return std::rc::Rc::from([]);
    };
    automatic_subscribers(lowered, events, event).collect()
}

/// The automatic subscribers of any dependency app to the events System Application's Company Triggers subscribers
/// raise in an install session ([`LOGIN_EVENTS`]; corpus:"LT IS9 Install Session Tests"/InstallSession_LogSequence_EventsAndInstallCode):
/// they do not run in a company where the dependency apps' Company Triggers subscribers do not.
pub(crate) fn dependency_login_subscribers(lowered: &Lowered, events: &Registry) -> Vec<(usize, usize)> {
    LOGIN_EVENTS
        .iter()
        .flat_map(|&event| automatic_subscribers(lowered, events, event))
        .filter(|&(o, _)| lowered.dependency[o])
        .collect()
}

/// The automatic subscribers of any app to event `(id, name, event)` of a dependency app's codeunit.
fn automatic_subscribers<'a>(
    lowered: &'a Lowered,
    events: &'a Registry,
    (id, name, event): (u32, &'a str, &'a str),
) -> impl Iterator<Item = (usize, usize)> + 'a {
    (lowered.program.objects.heads().iter().enumerate())
        .filter(move |(i, o)| {
            o.is_kind(al_ir::ObjKind::Codeunit)
                && lowered.dependency.get(*i).copied().unwrap_or(false)
                && o.id == Some(id)
                && o.name.eq_ignore_ascii_case(name)
        })
        .flat_map(move |(i, _)| events.subscribers.get(&(i, event.to_string())).into_iter().flatten())
        .filter(|s| !s.manual)
        .map(|s| (s.object, s.routine))
}

/// The publisher routine (object, routine) of "System Initialization".`OnAfterLogin` in a dependency app ([`LOGIN_EVENTS`]).
pub(crate) fn after_login_publisher(lowered: &Lowered, events: &Registry) -> Option<(usize, usize)> {
    let objects = &lowered.program.objects;
    let &(id, name, event) = LOGIN_EVENTS.iter().find(|e| e.2 == "onafterlogin")?;
    (objects.heads().iter().enumerate())
        .filter(|(i, o)| {
            o.is_kind(al_ir::ObjKind::Codeunit)
                && lowered.dependency.get(*i).copied().unwrap_or(false)
                && o.id == Some(id)
                && o.name.eq_ignore_ascii_case(name)
        })
        .find_map(|(i, _)| {
            (events.publishers.iter())
                .find(|((po, _), p)| *po == i && p.event == event)
                .map(|(k, _)| *k)
        })
}

/// Why the apps under test's login subscribers `subs` read what the dependency apps' login code writes before they run,
/// so that alone they would see other state than inside the login (review of al-runner issue 7717, rounds three and
/// four: alone, a subscriber that asks `Checklist.ShouldInitializeChecklist`, `SystemInitialization.IsInProgress()` or
/// whether Microsoft's own assisted setup row exists gets other answers than inside the login). The dependency apps'
/// login code is what [`LOGIN_RAISER`]'s Company Triggers subscriber runs and their subscribers to the login events,
/// through their own code ([`login_subscriber_reach_facts`]). Every table the subscribers touch counts, also one they
/// write themselves, except through a call to a procedure of a [`KEYED_FACADES`] codeunit whose object id argument is a
/// constant naming an object of an app under test: that call reads only the rows of that object (System Application's
/// Guided Experience reads filter on the object's type and id or on the code built from it), and the dependency apps'
/// login code registers none of the apps' objects. That those calls read alone what they read inside the login is the
/// registered assumption `login-own-registration-reads-alone`. Also returned: whether the only such reads are of System
/// Application's login memos (3702, 3703), read the way corpus PR 1490 measured (`login_memo::filled_alone`), and the
/// tables the dependency apps' login code writes.
fn reads_microsofts_login(
    events: &Registry,
    lowered: &Lowered,
    index: &ReachIndex,
    subs: &[(usize, usize)],
) -> (Option<String>, bool, BTreeSet<u32>) {
    let objects = &lowered.program.objects;
    let dependency = |i: usize| lowered.dependency.get(i).copied().unwrap_or(false);
    let mut ms = ReachFacts::default();
    let roots: Vec<(usize, usize)> = login_raisers(lowered, events)
        .chain(own_events_of_microsoft(lowered, events))
        .collect();
    for (o, r) in roots {
        let f = login_subscriber_reach_facts(events, lowered, index, o, r);
        ms.writes.extend(f.writes);
        ms.globals_written.extend(f.globals_written);
    }
    let facades: Vec<usize> = (0..objects.len())
        .filter(|&i| {
            dependency(i)
                && objects[i].is_kind(al_ir::ObjKind::Codeunit)
                && KEYED_FACADES
                    .iter()
                    .any(|&(id, name)| objects[i].id == Some(id) && objects[i].name.eq_ignore_ascii_case(name))
        })
        .collect();
    let (mut own, visited) = login_subscribers_reach_without(events, lowered, index, subs, &facades);
    let mut keyed_reads = BTreeSet::new();
    for (o, r) in facade_calls(lowered, &visited, &facades) {
        let f = login_subscriber_reach_facts(events, lowered, index, o, r);
        own.touched.extend(f.touched);
        keyed_reads.extend(f.globals_read);
    }
    own.globals_read.extend(keyed_reads.iter().copied());
    let name = |t: u32| objects.get(t as usize).map_or("?", |o| o.name.as_str()).to_string();
    if let Some(t) = own.touched.iter().find(|t| ms.writes.contains(t)) {
        let why = format!(
            "they touch table {}, which the dependency apps' login code writes",
            name(*t)
        );
        return (Some(why), false, ms.writes);
    }
    let set_by_login = |g: &&(usize, usize)| ms.globals_written.contains(g) && single_instance(lowered, g.0);
    let Some(g) = own.globals_read.iter().find(set_by_login) else {
        return (None, false, ms.writes);
    };
    let why = format!(
        "they read a global of SingleInstance codeunit {} that the dependency apps' login code sets",
        objects.get(g.0).map_or("?", |o| o.name.as_str())
    );
    let memo = |g: &&(usize, usize)| crate::login_memo::microsoft_login_memo(lowered, g.0);
    let memo_only = own.globals_read.iter().filter(set_by_login).all(|g| memo(&g))
        && crate::login_memo::filled_alone(events, lowered, index, subs, &facades, &visited, &keyed_reads);
    (Some(why), memo_only, ms.writes)
}

/// The procedures of the codeunits `facades` that the routines `visited` call other than with a constant object id
/// naming an object of an app under test ([`reads_microsofts_login`]).
fn facade_calls(lowered: &Lowered, visited: &[(usize, usize)], facades: &[usize]) -> BTreeSet<(usize, usize)> {
    let objects = &lowered.program.objects;
    let mut out = BTreeSet::new();
    for &(o, r) in visited {
        let Some(routine) = objects.get(o).and_then(|x| x.routines.get(r)) else {
            continue;
        };
        al_ir::types::for_each_expr_post(routine.body.stmts(), &mut |e| {
            if let al_ir::Expr::Call {
                object, routine, args, ..
            } = e
            {
                if facades.contains(object) && !keyed_on_own_object(lowered, *object, *routine, args) {
                    out.insert((*object, *routine));
                }
            }
        });
    }
    out
}

/// Whether a call of routine `routine` of `object` passes, for a parameter whose name holds "ObjectID", a constant
/// naming an object of an app under test. Not `Run`: it runs that object (System Application's
/// `GuidedExperienceImpl.RunObject`), whose reach the walk does not follow, so Raise decides (review of al-runner issue
/// 7717, round five, LOW 1).
fn keyed_on_own_object(lowered: &Lowered, object: usize, routine: usize, args: &[al_ir::Arg]) -> bool {
    let objects = &lowered.program.objects;
    let callee = &objects[object].routines[routine];
    if callee.name.eq_ignore_ascii_case("Run") {
        return false;
    }
    let Some(at) = (callee.locals[..callee.params].iter()).position(|p| p.name.to_lowercase().contains("objectid"))
    else {
        return false;
    };
    let mut arg = match args.get(at) {
        Some(al_ir::Arg::Value(e)) => e,
        _ => return false,
    };
    while let al_ir::Expr::Convert(_, inner) = arg {
        arg = inner;
    }
    let al_ir::Expr::Const(al_ir::Const::Integer(id)) = arg else {
        return false;
    };
    (0..objects.len()).any(|i| {
        !lowered.dependency.get(i).copied().unwrap_or(true) && objects[i].id.is_some_and(|x| i64::from(x) == *id as i64)
    })
}

/// Whether object `o` is a SingleInstance codeunit: only its globals outlive the call that set them.
pub(crate) fn single_instance(lowered: &Lowered, o: usize) -> bool {
    let obj = &lowered.program.objects[o];
    obj.is_kind(al_ir::ObjKind::Codeunit) && al_ir::ObjectFacts::of_properties(&obj.properties).single_instance
}

/// The automatic subscribers of the dependency apps (Microsoft's and any other) to the login events (object, routine).
fn own_events_of_microsoft(lowered: &Lowered, events: &Registry) -> Vec<(usize, usize)> {
    (LOGIN_EVENTS.iter())
        .filter(|e| e.2 != INITIALIZATION)
        .flat_map(|&event| automatic_subscribers(lowered, events, event))
        .filter(|&(o, _)| lowered.dependency[o])
        .collect()
}

/// How the test session of test codeunit `test` models the login ([`Login`]); `watched` is why what BC does in this
/// session is not known ([`NO_CLIENT`], [`DISABLED`]), `None` in the session the pin measured.
///
/// The login is raised when an app under test has an automatic subscriber to "System Initialization".`OnAfterLogin` or
/// "Guided Experience".`OnRegisterAssistedSetup`, and the test codeunit's reach can see what those subscribers leave: it
/// touches a table they write through their own code ([`login_subscriber_reach_facts`]) and does not write itself (in
/// its whole reach, or in its reach without the subscribers of the database events), or touches through its own calls a
/// table they add rows to and that its reach cannot insert into, or reads a global of the subscriber's codeunit or of an
/// app under test's codeunit the subscriber's codeunit holds in a variable (the state of a SingleInstance codeunit,
/// corpus:"LGN Login State"). The subscribers of the events raised inside the login subscribers' calls in
/// Microsoft's apps and the database events do not count: in Microsoft's apps that fan-out writes most of Base
/// Application (Guided Experience's telemetry reaches every telemetry logger subscriber), and a test codeunit that only
/// reads what it writes is not one the login is modelled for (corpus:"LT Y64 Install Subscribers" reads a table a telemetry
/// logger subscriber of a cross-app fixture writes, guarded so that the login writes nothing). Every test codeunit gets
/// the login raised when the subscribers read what the dependency apps' login code writes before them ([`reads_microsofts_login`],
/// once per engine). Another test codeunit gets the apps' own subscribers (Own); in a watched session it is refused when
/// it can see what they leave besides rows ([`watched_state`]).
///
/// When the only such reads are of System Application's login memos ([`LoginLeaves::memo_only`]) and the test codeunit
/// would get Own otherwise, reads no table Microsoft's login code writes and reads the memos only as the probe measured
/// (`login_memo::test_reads_measured`), the login is still raised through Microsoft's code first (`Raise { fallback }`);
/// [`LoginRun::OwnAfterMicrosoftRefused`], the run again after that code refused, gives Own with `memo_alone` (assumption
/// `login-own-memo-alone`).
///
/// [`LoginRun::MicrosoftAfterHolderRefused`] raises the login through Microsoft's code where a first run would raise it to
/// the partner dependency apps' subscribers alone (`partner_login::subscribers`) and Microsoft's code that raises it is
/// there.
pub(crate) fn decide(
    engine: &Engine,
    lowered: &Lowered,
    test: usize,
    watched: Option<&'static str>,
    login_run: LoginRun,
) -> Login {
    let login = decide_for_own_apps(engine, lowered, test, watched, login_run);
    let through_microsoft = login_run == LoginRun::MicrosoftAfterHolderRefused
        && matches!(login, Login::None | Login::Own { .. })
        && !crate::partner_login::subscribers(lowered, &engine.events, false, watched).is_empty()
        && login_raisers(lowered, &engine.events).next().is_some();
    match through_microsoft {
        true => Login::Raise { fallback: false },
        false => login,
    }
}

/// The Company Triggers subscribers of System Application's [`LOGIN_RAISER`] that raise the login.
pub(crate) fn login_raisers<'a>(
    lowered: &'a Lowered,
    events: &'a Registry,
) -> impl Iterator<Item = (usize, usize)> + 'a {
    let objects = lowered.program.objects.heads();
    (events.subscribers)
        .get(&(al_vm::events::COMPANY_TRIGGERS, "oncompanyopencompleted".to_string()))
        .into_iter()
        .flatten()
        .filter(move |s| {
            lowered.dependency.get(s.object).copied().unwrap_or(false) && objects[s.object].id == Some(LOGIN_RAISER)
        })
        .map(|s| (s.object, s.routine))
}

/// [`decide`] by what the apps under test's own login subscribers leave and read.
fn decide_for_own_apps(
    engine: &Engine,
    lowered: &Lowered,
    test: usize,
    watched: Option<&'static str>,
    login_run: LoginRun,
) -> Login {
    let after_refusal = login_run == LoginRun::OwnAfterMicrosoftRefused;
    let events = &engine.events;
    let login = login_subscribers(engine, lowered);
    let subs = &login.subs;
    if subs.is_empty() {
        return Login::None;
    }
    let index = engine.derived(|| ReachIndex::new(events, lowered));
    let left = engine.derived(|| {
        let mut left = LoginLeaves::default();
        for &(o, r) in subs {
            let facts = login_subscriber_reach_facts(events, lowered, &index, o, r);
            let f = &mut left.facts;
            f.touched.extend(facts.touched);
            f.writes.extend(facts.writes);
            f.inserts.extend(facts.inserts);
            f.globals_read.extend(facts.globals_read);
            f.globals_written.extend(facts.globals_written);
            f.state_writes |= facts.state_writes;
            if f.unknown.is_none() {
                f.unknown = facts.unknown;
            }
            // The codeunits whose state the subscriber keeps: its own, and those its codeunit holds in a variable (the
            // SingleInstance codeunit of corpus:"LGN Login Subs"/Note), of the apps under test.
            left.state.insert(o);
            left.state.extend(held_codeunits(lowered, o));
        }
        (left.reads_microsoft, left.memo_only, left.ms_writes) = reads_microsofts_login(events, lowered, &index, subs);
        left
    });
    let raise_only = login.own_events.iter().any(|e| RAISE_ONLY.contains(&e.event));
    if raise_only || (left.reads_microsoft.is_some() && !left.memo_only) {
        return Login::Raise { fallback: false };
    }
    let own = own_reach(engine, lowered, &login, &index, test);
    let mine = JoinedReach::new(&own, || database_events_reach(engine, lowered, &login, &index));
    let by_reach = by_test_reach(engine, lowered, &login, &left, &index, test, (&own, &mine), watched);
    if left.reads_microsoft.is_none() {
        return by_reach;
    }
    // Only System Application's login memos made Microsoft's code decide. The own login alone is used only after that
    // code refused, and only for a test codeunit whose own calls (as at the check of al-runner issue 7574 below, without
    // the subscribers of the database events) touch no table that code writes, and whose reach reads the memos only as
    // the probe's test and table trigger did (corpus PR 1490, P2A_06, P2A_11).
    let fallback = matches!(by_reach, Login::Own { .. })
        && !own.touched.iter().any(|t| left.ms_writes.contains(t))
        && crate::login_memo::test_reads_measured(events, lowered, &index, &mine);
    match by_reach {
        Login::Own { events, watched, .. } if after_refusal && fallback => Login::Own {
            events,
            watched,
            memo_alone: true,
        },
        _ => Login::Raise {
            fallback: fallback && !after_refusal,
        },
    }
}

/// [`decide`] for a test codeunit whose login subscribers read nothing Microsoft's login code writes, or only its memos:
/// `reach` is the test codeunit's reach without the subscribers of the database events and the joined reach.
#[allow(clippy::too_many_arguments)]
fn by_test_reach(
    engine: &Engine,
    lowered: &Lowered,
    login: &LoginSubscribers,
    left: &LoginLeaves,
    index: &ReachIndex,
    test: usize,
    (own, mine): (&ReachFacts, &JoinedReach),
    watched: Option<&'static str>,
) -> Login {
    let events = &engine.events;
    let subs = &login.subs;
    let writes = &left.facts.writes;
    let roots = test_roots(lowered, test);
    // The questions below go through the few tables and codeunits the login subscribers leave, not through the reach.
    // A table the test codeunit writes itself is not one whose rows it can only have from the login: an insert reaches
    // the database trigger subscribers of Microsoft's apps, which write the same tables in both reaches.
    if writes.iter().any(|&t| mine.touches(t) && !mine.writes_table(t))
        || left.state.iter().any(|&o| mine.reads_a_global_of(o))
    {
        return Login::Raise { fallback: false };
    }
    // The same question without the subscribers of the `Global Triggers` database events (al-runner issue 7574). A page
    // variable counts as a write (the page client writes the page's source table; a page without one writes a table
    // that is not known), and any write brings those subscribers into the reach above. In Microsoft's apps they write
    // the tables the login subscribers write, so a test that reads the login's row only through the page it opens (the
    // page's OnQueryClosePage, an action) looked like one that writes the table itself. What the test writes through
    // its calls, the objects it runs, the table triggers and the other events still counts as its own. That the row is
    // there before the first test, whoever reads it, is corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw; the read from a page's
    // triggers is the reporter's repro, which passes on BC 29.0.
    if writes
        .iter()
        .any(|t| own.touched.contains(t) && !own.writes.contains(t))
    {
        return Login::Raise { fallback: false };
    }
    // A write that cannot add a row does not give the test a row of its own (al-runner issue 7605, whose repro passes on
    // BC 29.0 with a Finish action it never invokes; the review of issue 7574 found the same). The
    // Finish action of a standard wizard calls "Guided Experience".CompleteAssistedSetup, which modifies the row the
    // login registered (System Application: FindSet, then ModifyAll(Completed, true)); the page's OnQueryClosePage still
    // reads that row, and the pin above says it is there. So the login is also raised for a table the login subscribers
    // add rows to, that the test touches through its own calls, and that those calls cannot insert into. "Its own calls"
    // is what it calls, what its page variables drive and the objects it runs by id, without table triggers and event
    // subscribers: both sides are asked on that reach, because a record variable of a Base Application table brings that
    // table's event subscribers into the wider reach, and somewhere in them Microsoft's code inserts into the Guided
    // Experience tables (a wizard whose Finish action reads Customer then looked like one that registers itself). A
    // table the subscribers only modify or delete in holds no row of theirs. A record declared temporary and a page over
    // a temporary source insert nothing.
    let calls = union_call_reach_facts(events, lowered, index, &roots, subs);
    if (left.facts.inserts.iter()).any(|t| calls.touched.contains(t) && !calls.inserts.contains(t)) {
        return Login::Raise { fallback: false };
    }
    if let Some(why) = watched {
        if let Some(what) = watched_state(lowered, &left.facts, mine) {
            return Login::Refused(format!(
                "{why}: the login subscribers of the apps under test {what}, which is not a row the watch can follow"
            ));
        }
    }
    Login::Own {
        events: login.own_events.clone(),
        watched,
        memo_alone: false,
    }
}

/// The apps under test's subscribers of `OnAfterInitialization` as an event to raise to them ([`INITIALIZATION`]), if any.
pub(crate) fn initialization_event(engine: &Engine, lowered: &Lowered) -> Vec<OwnEvent> {
    let login = login_subscribers(engine, lowered);
    (login.own_events.iter())
        .filter(|e| e.event == INITIALIZATION)
        .cloned()
        .collect()
}

/// The apps under test's login subscribers and their events ([`LoginSubscribers`]), made once per engine.
fn login_subscribers(engine: &Engine, lowered: &Lowered) -> std::sync::Arc<LoginSubscribers> {
    engine.derived(|| {
        let own_events = own_events(lowered, &engine.events);
        let subs = own_events.iter().flat_map(|e| e.subscribers.iter().copied()).collect();
        LoginSubscribers {
            own_events,
            subs,
            database_events: OnceLock::new(),
        }
    })
}

/// Every routine of test codeunit `test`, the roots of its reach.
fn test_roots(lowered: &Lowered, test: usize) -> Vec<(usize, usize)> {
    (0..lowered.program.objects[test].routines.len())
        .map(|r| (test, r))
        .collect()
}

/// The reach of test codeunit `test` without the subscribers of the `Global Triggers` database events
/// ([`database_events_reach`]). The apps under test's login subscribers themselves are not followed: a raise of a login
/// event in the test's reach reaches them, but what the test can see is what they left before it.
fn own_reach(
    engine: &Engine,
    lowered: &Lowered,
    login: &LoginSubscribers,
    index: &ReachIndex,
    test: usize,
) -> ReachFacts {
    let roots = test_roots(lowered, test);
    union_reach_facts_without_database_events(&engine.events, lowered, index, &roots, &login.subs)
}

/// The reach of the subscribers of the `Global Triggers` database events without the apps under test's login
/// subscribers, walked once per engine ([`JoinedReach`]).
fn database_events_reach<'a>(
    engine: &Engine,
    lowered: &Lowered,
    login: &'a LoginSubscribers,
    index: &ReachIndex,
) -> &'a ReachFacts {
    (login.database_events).get_or_init(|| global_triggers_reach_facts(&engine.events, lowered, index, &login.subs))
}

/// Asks `ask` of the whole static reach of test codeunit `test`, the reach [`decide`] asks.
pub(crate) fn ask_test_reach<T>(
    engine: &Engine,
    lowered: &Lowered,
    test: usize,
    ask: impl FnOnce(&JoinedReach) -> T,
) -> T {
    let login = login_subscribers(engine, lowered);
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let own = own_reach(engine, lowered, &login, &index, test);
    ask(&JoinedReach::new(&own, || {
        database_events_reach(engine, lowered, &login, &index)
    }))
}

/// What the login subscribers, whose reach is `left`, leave besides rows that a test codeunit whose whole reach is `mine`
/// can see, in a watched session (review of al-runner issue 7717, round three, probe p7): a manual subscriber they bind
/// (any event can reach it), a `Random` sequence they reseed (it goes on past the run seed's restart of each test,
/// ADR-061), code the analysis does not follow (`state::OTHER`), or a global of a SingleInstance codeunit they write that
/// the test codeunit reads (also through a helper codeunit). A `DotNet` member that only answers (`state::SERVER_ANSWER`,
/// the service tier calls of System Application's login memos) leaves nothing and is not one: what the memos keep is a
/// SingleInstance global, asked by the last clause.
fn watched_state(lowered: &Lowered, left: &ReachFacts, mine: &JoinedReach) -> Option<&'static str> {
    // SERVER_ANSWER is ignored only for a reach that is fully known and changes no other session state (WorkDate, the
    // language, isolated storage, ...); a reach that has either keeps main's refusal as `OTHER`. A reach without
    // SERVER_ANSWER is read as on main.
    let answers_only = left.state_writes & state::SERVER_ANSWER != 0
        && left.unknown.is_none()
        && left.state_writes & !state::SERVER_ANSWER == 0;
    let may_leave = if answers_only { state::OTHER } else { state::MAY_LEAVE };
    if left.state_writes & state::BINDING != 0 {
        Some("bind a manual event subscriber")
    } else if left.state_writes & state::RANDOM_SEED != 0 {
        Some("reseed the Random sequence")
    } else if left.state_writes & may_leave != 0 {
        Some(
            "run code the analysis does not follow (a .NET object, a background session or task, an unclassified builtin)",
        )
    } else if (left.globals_written.iter()).any(|&g| mine.reads_global(g) && single_instance(lowered, g.0)) {
        Some("write a codeunit global this test codeunit reads")
    } else {
        None
    }
}

/// Microsoft's table of the checklist's setup (System Application), which `Checklist.MarkChecklistSetupAsDone` fills.
const CHECKLIST_SETUP: &str = "Checklist Setup";

/// Whether the checklist counts as set up in `session`: Microsoft's "Checklist Setup" table holds a row.
pub(crate) fn checklist_set_up(lowered: &Lowered, session: &mut al_vm::Session) -> bool {
    let objects = &lowered.program.objects;
    let Some(t) = (0..objects.len()).find(|&i| {
        lowered.dependency.get(i).copied().unwrap_or(false)
            && objects[i].is_kind(al_ir::ObjKind::Table)
            && objects[i].name.eq_ignore_ascii_case(CHECKLIST_SETUP)
    }) else {
        return false;
    };
    session.store_mut().has_rows(t as u32)
}

/// The codeunits of the apps under test whose state a login subscriber keeps: the codeunit that declares a subscriber to
/// a login event, read from its attributes, and the codeunits of the apps under test it holds in a variable. For the
/// baseline rule (`observe.rs`), which has no event registry.
pub(crate) fn state_objects(lowered: &Lowered) -> BTreeSet<usize> {
    let objects = &lowered.program.objects;
    let mut out = BTreeSet::new();
    for i in 0..objects.len() {
        if lowered.dependency.get(i).copied().unwrap_or(true) || !declares_login_subscriber(&objects[i]) {
            continue;
        }
        out.insert(i);
        out.extend(held_codeunits(lowered, i));
    }
    out
}

/// The codeunits of the apps under test that object `o` holds in a global or local variable.
fn held_codeunits(lowered: &Lowered, o: usize) -> impl Iterator<Item = usize> + '_ {
    let obj = &lowered.program.objects[o];
    obj.globals
        .iter()
        .chain(obj.routines.iter().flat_map(|r| &r.locals))
        .filter_map(|slot| match slot.ty {
            al_builtins::value::RtType::Codeunit(c) if !lowered.dependency.get(c as usize).copied().unwrap_or(true) => {
                Some(c as usize)
            }
            _ => None,
        })
}

/// Whether a routine of `obj` declares a subscriber to one of the login events, read from its attributes.
fn declares_login_subscriber(obj: &al_ir::Object) -> bool {
    (obj.routines.iter()).any(|r| {
        (r.attributes.iter())
            .any(|a| a.name.eq_ignore_ascii_case("EventSubscriber") && al_ir::names_login_event(&a.text))
    })
}
