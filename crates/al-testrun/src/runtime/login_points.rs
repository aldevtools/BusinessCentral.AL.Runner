//! The logins of other sessions at the points of the install run where BC logs in (al-runner issue 12677, assumption
//! `partner-login-isolated-storage`): at the publish of an app, before the later apps are there. What such a login stores can
//! differ from what the test session's login, which meets every app and all install rows, would store.
//!
//! So the partner apps are installed once more aside ([`run_others`]), in the run's order with what each install sees
//! (`install_orders.rs`, ADR-082). After each app the logins of [`FIRST`] and [`SECOND`] run, and SECOND has to leave what it
//! leaves without FIRST: then any number of logins there leaves that data. The next app's install code runs on it. At the end
//! comes the test session's login; `login_settled.rs` serves only where the codeunit's own data is the same. What a later
//! app's install code writes, by whatever route, is there at its place and not before.
//!
//! Nothing of it reaches the run: the sessions and their data are the replay's own, the assumptions its install code takes are
//! dropped, those of the logins are returned. What a login meets of an app installed later, and would not find on BC, is
//! `login_later_apps.rs`.

use super::login_settled::{Data, FIRST, LoginAs, Others, SECOND, not_compared};
use crate::install::CompanyOpenWrites;
use al_builtins::assumptions::{HitBits, add_hit_bits, hit_bits, take_hit_bits};
use al_sema::lower::Lowered;
use al_vm::{Baseline, Session, TextsRead, TimeAt};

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
}

impl<L: Fn(&Baseline, &LoginAs) -> Option<(Session, CompanyOpenWrites)>> Logins<'_, L> {
    /// `None`: the login did not end, or met what the comparison cannot show.
    fn run(&mut self, data: &Baseline, login_as: LoginAs) -> Option<Session> {
        let installs = take_hit_bits();
        let ran = (self.login)(data, &login_as);
        self.hits = self.hits | hit_bits();
        take_hit_bits();
        add_hit_bits(installs);
        let (session, _) = ran?;
        if not_compared(self.lowered, &session) {
            return None;
        }
        self.read
            .push(TextsRead::now(session.resource_reads(), &session.engine));
        self.shared &= !session.test_object_was_read();
        Some(session)
    }

    /// The logins at the point where the replay's `session` stands: what they left; `Some(None)`: SECOND leaves otherwise
    /// after FIRST.
    fn at_point(&mut self, session: &mut Session) -> Option<Option<Baseline>> {
        let hidden = session.apps_not_installed().cloned();
        let data = session.capture_baseline();
        let other = |other| LoginAs::new(Some(other), self.at, hidden.clone());
        let (first, second, alone) = (other(&FIRST), other(&SECOND), other(&SECOND));
        let alone = Data::of(&mut self.run(&data, alone)?)?;
        let first = self.run(&data, first)?.capture_baseline();
        let mut after = self.run(&first, second)?;
        let same = alone.same(&Data::of(&mut after)?, &[&FIRST]);
        Some(same.then(|| after.capture_baseline()))
    }
}

/// Runs the replay with its logins (module header); also whether another codeunit may take what they left. `None`: a login
/// did not end, or there is no install run to replay.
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
    };
    let (mut ended, mut settled) = (true, true);
    let left = replay(&mut |session: &mut Session| {
        if !(ended && settled) {
            return;
        }
        let stands = session.time_stands_at();
        match logins.at_point(session) {
            Some(Some(left)) => {
                session.restore_baseline(&left);
                // The logins ran at the time of the test session; the install run goes on at its own.
                session.set_time(stands, 0);
            }
            Some(None) => settled = false,
            None => ended = false,
        }
    })?;
    if !ended {
        return None;
    }
    let last = match settled {
        true => Some(Data::of(&mut logins.run(&left, LoginAs::new(None, at, None))?)?),
        false => None,
    };
    let Logins { hits, read, shared, .. } = logins;
    Some((Others { last, hits, read }, shared))
}
