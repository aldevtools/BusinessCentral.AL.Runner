//! The logins of other sessions at the points of the install run where BC logs in (al-runner issue 12677, assumption
//! `partner-login-isolated-storage`): at the publish of an app, before the later apps are there. What such a login stores can
//! differ from what the test session's login, which meets every app and all install rows, would store.
//!
//! So the install run runs once more aside ([`run_others`]), in the run's order with what each install sees
//! (`install_orders.rs`, ADR-082). After each app, with or without install code, from the first partner app on (the apps
//! under test and the apps a company recipe installs late among them), and after Company-Initialize and each step of the
//! recipe, the logins of [`FIRST`] and [`SECOND`] run. Where SECOND leaves what it leaves without FIRST, any number
//! of logins there leaves that data; otherwise what the earlier logins left is unsure. The next step runs on it. On the
//! final data they run once more, then comes the test session's login on what they left; `login_settled.rs` compares it with
//! the codeunit's own data. What a later app's install code writes, by whatever route, is there at its place and not before.
//! A login subscriber of an app that installs among Microsoft's, before the partner apps, has no point there: the codeunit
//! is not run.
//!
//! An unsure codeunit runs only where isolated storage is all the login code can change
//! (`partner_login::changes_more_than_storage`). Install code then does the same after any number of logins up to its first
//! read of a key, so the replay notes whether install code read one.
//!
//! Nothing of it reaches the run: the sessions and their data are the replay's own, the assumptions its install code takes are
//! dropped, those of the logins are returned. What a login meets of an app installed later, and would not find on BC, is
//! `login_later_apps.rs`.

use super::login_settled::{Data, FIRST, LoginAs, Others, SECOND, not_compared};
use crate::install::CompanyOpenWrites;
use al_builtins::assumptions::{HitBits, add_hit_bits, hit_bits, take_hit_bits};
use al_sema::lower::Lowered;
use al_vm::{Baseline, Session, TextsRead, TimeAt};
use std::collections::BTreeSet;

/// The install run of the run once more, with a call after each partner app; what it left.
pub(super) type Replay<'r> = dyn Fn(&mut dyn FnMut(&mut Session)) -> Option<Baseline> + 'r;

/// The logins of a replay, `login` as [`super::login_settled::Before::settle`] has it.
struct Logins<'r, L> {
    lowered: &'r Lowered,
    at: TimeAt,
    login: L,
    hits: HitBits,
    read: Vec<TextsRead>,
    /// Whether another codeunit may take what they left.
    shared: bool,
    /// Whether one met what the comparison cannot show, or left something else after another login than without it.
    unsure: bool,
    /// The tables that differed between the logins of a point.
    tables: BTreeSet<u32>,
    /// The logins of a point ran: what install code reads from isolated storage from then on may be theirs.
    began: bool,
    /// Install code read isolated storage after one. Asked at run time, not of the code: where the partner login code can
    /// change nothing that lasts but isolated storage (`partner_login::changes_more_than_storage`), the install run does the
    /// same with any number of logins before it up to its first read of isolated storage, so that read runs here too. What
    /// the install session's own login reads is no such read: that login changes only isolated storage as well.
    installs_read: bool,
}

impl<L: Fn(&Baseline, &LoginAs) -> Option<(Session, CompanyOpenWrites)>> Logins<'_, L> {
    /// `None`: the login did not end.
    fn run(&mut self, data: &Baseline, login_as: LoginAs) -> Option<Session> {
        let installs = take_hit_bits();
        let ran = (self.login)(data, &login_as);
        self.hits = self.hits | hit_bits();
        take_hit_bits();
        add_hit_bits(installs);
        let (session, _) = ran?;
        self.unsure |= not_compared(self.lowered, &session);
        self.read
            .push(TextsRead::now(session.resource_reads(), &session.engine));
        self.shared &= !session.test_object_was_read();
        Some(session)
    }

    /// The logins of the other sessions on `data`, the apps `hidden` not installed: what they left. `None` also where they
    /// differ in other data than tables and isolated storage.
    fn others(&mut self, data: &Baseline, hidden: Option<BTreeSet<u32>>) -> Option<Baseline> {
        let other = |other| LoginAs::new(Some(other), self.at, hidden.clone());
        let (first, second, alone) = (other(&FIRST), other(&SECOND), other(&SECOND));
        let alone = Data::of(&mut self.run(data, alone)?)?;
        let first = self.run(data, first)?.capture_baseline();
        let mut after = self.run(&first, second)?;
        let both = Data::of(&mut after)?;
        self.unsure |= !alone.same(&both, &[&FIRST]);
        self.tables.extend(alone.tables_differing(&both)?);
        self.began = true;
        Some(after.capture_baseline())
    }
}

/// Runs the replay with its logins (module header); also whether another codeunit may take what they left. `None`: there
/// is no install run to replay.
pub(super) fn run_others(
    lowered: &Lowered,
    at: TimeAt,
    replay: &Replay,
    login: impl Fn(&Baseline, &LoginAs) -> Option<(Session, CompanyOpenWrites)>,
) -> Option<(Others, bool)> {
    let mut logins = Logins {
        lowered,
        at,
        login,
        hits: HitBits::default(),
        read: Vec::new(),
        shared: true,
        unsure: false,
        tables: BTreeSet::new(),
        began: false,
        installs_read: false,
    };
    let mut ended = true;
    let left = replay(&mut |session: &mut Session| {
        if !ended {
            return;
        }
        // `Session::restore_baseline` below clears the note, so it is of the install code since the last point.
        logins.installs_read |= logins.began && session.storage_read_outside_login();
        let stands = session.time_stands_at();
        let hidden = session.apps_not_installed().cloned();
        match logins.others(&session.capture_baseline(), hidden) {
            Some(left) => {
                session.restore_baseline(&left);
                session
                    .install_goes_on_after_logins(crate::partner_login::walked_subscribers(lowered, &session.engine));
                // The logins ran at the time of the test session; the install run goes on at its own.
                session.set_time(stands, 0);
            }
            None => ended = false,
        }
    })?;
    // On the final data too: data may have changed since the last point, and every later login meets it.
    let last = ended
        .then(|| logins.others(&left, None))
        .flatten()
        .and_then(|left| logins.run(&left, LoginAs::new(None, at, None)))
        .and_then(|mut session| Data::of(&mut session));
    let Logins {
        hits,
        read,
        shared,
        unsure,
        tables,
        installs_read,
        ..
    } = logins;
    let others = Others {
        last,
        unsure,
        tables,
        installs_read,
        hits,
        read,
    };
    Some((others, shared))
}
