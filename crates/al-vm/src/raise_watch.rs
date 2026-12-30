//! The watch of the `Global Triggers` raises while one partner login subscriber runs (al-testrun `partner_login::raise`,
//! al-runner issue 8945): per watched SingleInstance codeunit and global, the raises whose code changed it.
//!
//! The watch stamps the globals it was given of the instances of their codeunits (`Session::singles_of`, the same
//! per-global fingerprints as `LeftStamp`) when it begins, at the start and the end of every `Global Triggers` raise (nested ones included) and
//! when it is taken. What differs between two consecutive stamps changed in that stretch, and is noted under the raises
//! that were running there, outermost first, joined by `>` (`ondatabaseinsert>getdatabasetabletriggersetup`: a setup ask
//! made inside an insert raise), or under the empty name outside any raise. Only the globals given are stamped, so its
//! cost does not grow with the other globals of those codeunits or the other SingleInstance state of the session: a
//! partner login raises the insert event once per row it writes to a table a subscriber turned the event on for.
//!
//! Inside a `GetDatabaseTableTriggerSetup` raise (the setup ask of a write) that is the innermost raise running, the start
//! and the end of every subscriber call are boundaries too, and a change there is also noted under the subscriber routine
//! that was running, the innermost one ([`AskChangers`]); for an ask nested in another raise, also under the subscriber
//! routine that ran when the ask opened, whose write made it (`WatchNotes::nested_by`). The partner login gate tells the
//! setup-ask subscriber that changed a cache from another code the ask ran, and which code made a nested ask (al-testrun
//! `login_ask_cache.rs`). An ask runs once per table and session, so these boundaries stay few; every subscriber call
//! while the watch runs is only pushed and popped.
//!
//! Inside an `OnDatabaseInsert` raise that is the innermost raise running, the subscriber calls are boundaries as well,
//! and a change there is noted under the innermost subscriber routine running too (`WatchNotes::inserters`): the partner
//! login gate tells a cache that its own subscriber of a wrapper's insert event changed from one other code changed
//! (al-testrun `login_wrapper_cache.rs`). A partner login raises the insert event once per row it writes to a table a
//! subscriber turned the event on for, so these boundaries stay as few as its rows.
//!
//! The first boundary that finds the instance of a watched codeunit the session did not hold when the watch began notes
//! where it was made (`WatchNotes::made`): the partner login gate tells a cache whose code first ran in the setup ask of
//! the write that filled it from one some code ran earlier in the login.
//!
//! Whose app's code changed a codeunit is the child module `holder_watch`.
//!
//! Entry points: `Session::watch_global_trigger_changes`, `Session::take_global_trigger_changes`; globaltriggers.rs
//! `raise_global` calls `raise_watch_boundary`, dispatch.rs `raise_to_subscribers` calls `raise_watch_subscriber`.

mod holder_watch;
pub use holder_watch::Changer;

use crate::Session;
use crate::state_stamp::{FreshGlobals, Single, singles_changed};
use std::collections::{BTreeMap, BTreeSet};

/// SingleInstance codeunit (object index) -> global (index) -> where it changed: the lower-case names of the `Global
/// Triggers` raises running there, outermost first, joined by `>`, or the empty name outside any raise.
pub type RaiseChanges = BTreeMap<usize, BTreeMap<usize, BTreeSet<String>>>;

/// SingleInstance codeunit (object index) -> global (index) -> subscriber routines (object, routine), for a change inside a
/// `GetDatabaseTableTriggerSetup` raise that is the innermost raise running ([`WatchNotes`] names which routine).
pub type AskChangers = BTreeMap<usize, BTreeMap<usize, BTreeSet<(usize, usize)>>>;

/// What a watch noted ([`Session::take_global_trigger_changes`]).
#[derive(Debug, Default)]
pub struct WatchNotes {
    /// Where each watched global changed.
    pub places: RaiseChanges,
    /// Which subscriber of the setup ask changed it (the innermost subscriber call running), for a change there.
    pub askers: AskChangers,
    /// For a change in a setup ask nested in another raise: the subscriber that ran when the ask opened (the innermost
    /// subscriber call of the enclosing raise, whose write made the ask).
    pub nested_by: AskChangers,
    /// Which subscriber changed it (the innermost subscriber call running), for a change inside an `OnDatabaseInsert`
    /// raise that is the innermost raise running.
    pub inserters: AskChangers,
    /// SingleInstance codeunit (object index) -> where the watch first saw its instance: the raises running there, as in
    /// [`RaiseChanges`], and the innermost subscriber routine running when the stretch ended, inside a setup ask or an
    /// insert raise that is the innermost raise. No entry for an instance the session held when the watch began, nor for
    /// one never made.
    pub made: BTreeMap<usize, (String, Option<(usize, usize)>)>,
    /// SingleInstance codeunit (object index) of [`Session::watch_holders`] -> whose code changed it; no entry for one
    /// that did not change.
    pub changers: BTreeMap<usize, BTreeSet<crate::Changer>>,
}

/// The raise whose subscriber calls are boundaries ([`Session::raise_watch_subscriber`]), as `RaiseWatch::open` holds it.
const ASK: &str = crate::globaltriggers::SETUP_ASK;

/// The insert raise, whose subscriber calls are boundaries too ([`Session::raise_watch_subscriber`]).
const INSERT: &str = "ondatabaseinsert";

/// Whether the innermost raise `w` holds running is one whose subscriber calls are boundaries.
fn subscriber_boundaries(w: &RaiseWatch) -> bool {
    w.open.last().is_some_and(|(e, _)| e == ASK || e == INSERT)
}

/// A running watch ([`Session::watch_global_trigger_changes`]).
pub(crate) struct RaiseWatch {
    /// The globals (index) it stamps, per codeunit (object index).
    globals: BTreeMap<usize, BTreeSet<usize>>,
    /// Their stamp at the last boundary.
    last: BTreeMap<usize, Single>,
    /// What the fresh instances' globals hold, kept across the boundaries.
    fresh: FreshGlobals,
    /// The events of the raises running now, outermost first, each with the length of `subs` when it opened.
    open: Vec<(String, usize)>,
    /// The subscriber routines whose calls run now, outermost first.
    subs: Vec<(usize, usize)>,
    holders: holder_watch::HolderWatch,
    pub(crate) noted: WatchNotes,
}

impl RaiseWatch {
    /// Whether `routine` (object, routine) is the innermost subscriber call running, made in a setup ask that is the
    /// innermost raise.
    pub(crate) fn asks(&self, routine: (usize, usize)) -> bool {
        let ask = self.open.last().filter(|(event, _)| event == ASK);
        ask.is_some_and(|&(_, mark)| self.subs.get(mark..).and_then(<[_]>::last) == Some(&routine))
    }
}

impl Session {
    /// From now on, notes per global of `globals` (SingleInstance codeunit, object index -> its globals, index) where it
    /// changes ([`RaiseChanges`]), until [`Session::take_global_trigger_changes`].
    pub fn watch_global_trigger_changes(&mut self, globals: BTreeMap<usize, BTreeSet<usize>>) {
        let mut fresh = FreshGlobals::new();
        let last = self.singles_of(Some(&globals), &mut fresh);
        self.events.raise_watch = Some(Box::new(RaiseWatch {
            globals,
            last,
            fresh,
            open: Vec::new(),
            subs: Vec::new(),
            holders: Default::default(),
            noted: WatchNotes::default(),
        }));
    }

    /// What [`Session::watch_global_trigger_changes`] noted since it began, the stretch since the last raise included;
    /// ends the watch.
    pub fn take_global_trigger_changes(&mut self) -> WatchNotes {
        self.raise_watch_boundary(None);
        let Some(mut w) = self.events.raise_watch.take() else {
            return WatchNotes::default();
        };
        self.note_holders(&mut w);
        w.noted
    }

    /// A boundary of the watch, when one runs: notes what changed since the last one under the raises running, then
    /// opens a raise of `event`, or with `None` closes the innermost one.
    pub(crate) fn raise_watch_boundary(&mut self, event: Option<&str>) {
        let Some(mut w) = self.events.raise_watch.take() else {
            return;
        };
        self.note_raise_watch(&mut w);
        match event {
            Some(e) => w.open.push((e.to_ascii_lowercase(), w.subs.len())),
            None => {
                w.open.pop();
            }
        }
        self.events.raise_watch = Some(w);
    }

    /// Before (`Some`, the subscriber routine) and after (`None`) a subscriber call of any event, when a watch runs: pushes
    /// or pops the call, and is a boundary of the watch when the innermost raise running is the setup ask ([`ASK`]) or
    /// the insert raise ([`INSERT`]). The raises running are the same after the call as before it, so the two calls agree.
    pub(crate) fn raise_watch_subscriber(&mut self, sub: Option<(usize, usize)>) {
        let Some(mut w) = self.events.raise_watch.take() else {
            return;
        };
        if subscriber_boundaries(&w) {
            self.note_raise_watch(&mut w);
        }
        match sub {
            Some(s) => w.subs.push(s),
            None => {
                w.subs.pop();
            }
        }
        self.events.raise_watch = Some(w);
    }

    /// Notes what changed since the last boundary of `w` under the raises running and, inside a setup ask that is the
    /// innermost raise, under its subscriber running and, for a nested ask, the subscriber that ran when it opened; inside
    /// an insert raise that is the innermost raise, under its subscriber running.
    fn note_raise_watch(&mut self, w: &mut RaiseWatch) {
        let now = self.singles_of(Some(&w.globals), &mut w.fresh);
        let at = (w.open.iter().map(|(e, _)| e.as_str())).collect::<Vec<_>>().join(">");
        let innermost = |mark: usize| w.subs.get(mark..).and_then(<[_]>::last).copied();
        let (asker, opener, inserter) = match w.open.last() {
            Some((e, mark)) if e == ASK => {
                let opener = (w.open.len() > 1)
                    .then(|| w.subs.get(..*mark).and_then(<[_]>::last))
                    .flatten();
                (innermost(*mark), opener.copied(), None)
            }
            Some((e, mark)) if e == INSERT => (None, None, innermost(*mark)),
            _ => (None, None, None),
        };
        for o in now.keys().filter(|o| !w.last.contains_key(o)) {
            w.noted.made.insert(*o, (at.clone(), asker.or(inserter)));
        }
        for (o, globals) in singles_changed(&w.last, &now, Some(&w.globals)) {
            let memo = w.noted.places.entry(o).or_default();
            for &g in &globals {
                memo.entry(g).or_default().insert(at.clone());
            }
            let notes = [
                (asker, &mut w.noted.askers),
                (opener, &mut w.noted.nested_by),
                (inserter, &mut w.noted.inserters),
            ];
            for (sub, notes) in notes {
                let Some(sub) = sub else { continue };
                let by = notes.entry(o).or_default();
                for &g in &globals {
                    by.entry(g).or_default().insert(sub);
                }
            }
        }
        w.last = now;
    }
}

#[cfg(test)]
mod tests {
    use al_testkit::Built;
    use std::collections::{BTreeMap, BTreeSet};

    /// Memo, watched: `Asked` changes in the setup ask of Watched, `Seen` in its insert event, `Direct` outside any raise,
    /// `Both` outside and in the insert event, `Nested` in the setup ask of Inner that the insert event of Watched makes.
    /// `Left`, a global of Memo the watch is not given, and Other, not watched, change in the insert event too.
    const SRC: &str = r#"
table 50401 Watched { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
table 50405 Inner { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
codeunit 50402 Memo
{
    SingleInstance = true;
    var Asked: Boolean; Seen: Boolean; Direct: Boolean; Both: Integer; Nested: Boolean; Left: Integer;
    procedure Ask() begin Asked := true; end;
    procedure See() begin Seen := true; Both += 1; Left += 1; end;
    procedure Write() begin Direct := true; Both += 1; end;
    procedure Nest() begin Nested := true; end;
}
codeunit 50406 Other { SingleInstance = true; var N: Integer; procedure Bump() begin N += 1; end; }
codeunit 50403 GT
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var M: Codeunit Memo;
    begin
        if TableId = Database::Watched then M.Ask();
        if TableId = Database::Inner then M.Nest();
        OnDatabaseInsert := TableId = Database::Watched;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure DI(RecRef: RecordRef)
    var M: Codeunit Memo; O: Codeunit Other; I: Record Inner;
    begin
        if RecRef.Number <> Database::Watched then exit;
        M.See(); O.Bump(); I."No." := 1; I.Insert();
    end;
}
codeunit 50404 Writer
{
    procedure Run() var W: Record Watched; M: Codeunit Memo; begin M.Write(); W."No." := 1; W.Insert(); end;
}
codeunit 50407 "Plain Writer"
{
    procedure Run() var W: Record Watched; begin W."No." := 2; W.Insert(); end;
}
"#;

    // al-runner issue 8945: the partner login gate tells a global the setup ask changed from one a database event changed,
    // from one changed outside any `Global Triggers` raise, from one changed both outside and inside, and from one a setup
    // ask nested in an insert raise changed; a codeunit it was not given is not stamped, nor a global of a watched
    // codeunit it was not given (`Left`, global 5); a change in the outermost setup ask names the subscriber that made it.
    #[test]
    fn the_watch_notes_each_changed_global_under_the_raises_running_there() {
        let mut b = Built::from_source(SRC);
        let (memo, _) = b.routine_in("Memo", "Ask");
        let (other, _) = b.routine_in("Other", "Bump");
        let watched = BTreeMap::from([(memo, BTreeSet::from([0, 1, 2, 3, 4]))]);
        b.session.watch_global_trigger_changes(watched);
        b.run_in("Writer", "Run").unwrap();
        let notes = b.session.take_global_trigger_changes();
        let noted = notes.places;
        let by_global: Vec<(usize, Vec<String>)> = (noted.get(&memo).into_iter().flatten())
            .map(|(g, events)| (*g, events.iter().cloned().collect()))
            .collect();
        let at = |list: &[&str]| list.iter().map(|s| s.to_string()).collect::<Vec<_>>();
        assert_eq!(
            by_global,
            vec![
                (0, at(&["getdatabasetabletriggersetup"])),
                (1, at(&["ondatabaseinsert"])),
                (2, at(&[""])),
                (3, at(&["", "ondatabaseinsert"])),
                (4, at(&["ondatabaseinsert>getdatabasetabletriggersetup"])),
            ]
        );
        assert!(!noted.contains_key(&other), "{noted:?}");
        // `Asked` changed in the outermost setup ask and `Nested` in the ask nested in the insert raise, each by GT's
        // setup subscriber; the ask of `Nested` opened while GT's insert subscriber ran, whose write made it.
        let setup = b.routine_in("GT", "Setup");
        let insert = b.routine_in("GT", "DI");
        let askers = BTreeMap::from([(
            memo,
            BTreeMap::from([(0, BTreeSet::from([setup])), (4, BTreeSet::from([setup]))]),
        )]);
        assert_eq!(notes.askers, askers);
        let opened = BTreeMap::from([(memo, BTreeMap::from([(4, BTreeSet::from([insert]))]))]);
        assert_eq!(notes.nested_by, opened);
        // `Seen` and `Both` changed in the insert raise, inside GT's insert subscriber (al-runner issue 9699).
        let inserted = BTreeMap::from([(
            memo,
            BTreeMap::from([(1, BTreeSet::from([insert])), (3, BTreeSet::from([insert]))]),
        )]);
        assert_eq!(notes.inserters, inserted);
        // Writer's direct call made Memo's instance, outside any raise; Other is not watched.
        assert_eq!(notes.made, BTreeMap::from([(memo, (String::new(), None))]));
        assert!(
            b.session.take_global_trigger_changes().places.is_empty(),
            "the take ends the watch"
        );
    }

    // al-runner issue 9699 (review round 1 of PR 9703): where the watch first saw the instance of a watched codeunit, and the
    // subscriber running there; nothing for an instance the session held when the watch began.
    #[test]
    fn the_watch_notes_where_a_watched_instance_was_first_made() {
        let mut b = Built::from_source(SRC);
        let (memo, _) = b.routine_in("Memo", "Ask");
        let setup = b.routine_in("GT", "Setup");
        let watched = BTreeMap::from([(memo, BTreeSet::from([0]))]);
        b.session.watch_global_trigger_changes(watched.clone());
        b.run_in("Plain Writer", "Run").unwrap();
        let notes = b.session.take_global_trigger_changes();
        let made = BTreeMap::from([(memo, ("getdatabasetabletriggersetup".to_string(), Some(setup)))]);
        assert_eq!(notes.made, made);
        b.session.watch_global_trigger_changes(watched);
        b.run_in("Writer", "Run").unwrap();
        assert!(
            b.session.take_global_trigger_changes().made.is_empty(),
            "held when the watch began"
        );
    }
}
