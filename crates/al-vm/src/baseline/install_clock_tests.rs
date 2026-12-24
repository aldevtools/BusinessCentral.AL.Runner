//! The clock of install code and of the tests after it (ADR-045 amendment 2026-12-24), where no corpus case reaches: an
//! install phase longer than [`INSTALL_LEAD_MS`], and the day of the earliest corpus start.

use std::sync::atomic::Ordering;

use crate::hostvalues::InstallRun;
use crate::{Engine, INSTALL_LEAD_MS, Session};

const MS_PER_DAY: i64 = 86_400_000;
const START: i64 = 20_809 * MS_PER_DAY + (12 * 3600 + 34 * 60 + 56) * 1000 + 789;

fn session_at(start: i64) -> Session {
    let engine = Engine::new(al_ir::Program::default(), Vec::new());
    let clock = Box::new(al_host::FixedClock::new(start));
    Session::with_host(
        engine,
        al_host::Host {
            clock,
            ..Default::default()
        },
    )
}

/// The clock of the session and the run's late start, both as distances from the start.
fn late(session: &Session) -> (i64, i64) {
    let said = session.engine.tests_start_late_ms.load(Ordering::Relaxed);
    (session.clock_now_millis() - START, said)
}

#[test]
fn install_code_logs_in_the_lead_before_the_tests() {
    let mut s = session_at(START);
    s.set_install_scope(true);
    assert_eq!(s.clock_now_millis(), START - INSTALL_LEAD_MS);
    s.waited_ms += INSTALL_LEAD_MS - 1;
    s.set_install_scope(false);
    assert_eq!(late(&s), (0, 0));
}

#[test]
fn a_session_that_ran_longer_install_code_itself_starts_whole_leads_later() {
    let mut s = session_at(START);
    s.set_install_scope(true);
    s.waited_ms += 5 * INSTALL_LEAD_MS / 2;
    s.set_install_scope(false);
    assert_eq!(late(&s), (2 * INSTALL_LEAD_MS, 2 * INSTALL_LEAD_MS));
}

#[test]
fn a_session_restored_from_a_longer_install_starts_whole_leads_later() {
    for (install_end, expected) in [
        (START - 1, 0),
        (START, INSTALL_LEAD_MS),
        (START + 3 * INSTALL_LEAD_MS / 2, 2 * INSTALL_LEAD_MS),
    ] {
        let mut s = session_at(START);
        let mut b = super::tests::sample();
        b.install_run = Some(InstallRun {
            from: START - INSTALL_LEAD_MS,
            end: install_end,
        });
        s.restore_baseline(&b);
        assert_eq!(late(&s), (expected, expected), "{}", install_end - START);
    }
}

#[test]
fn a_session_that_starts_from_what_a_codeunit_left_is_as_late_as_the_install_before_it() {
    let mut s = session_at(START);
    let mut b = super::tests::sample();
    b.codeunit_left = true;
    b.install_run = Some(InstallRun {
        from: START - INSTALL_LEAD_MS,
        end: START + 3 * INSTALL_LEAD_MS / 2,
    });
    b.last_stamp = START + 8 * INSTALL_LEAD_MS / 5;
    s.restore_baseline(&b);
    assert_eq!(late(&s), (2 * INSTALL_LEAD_MS, 2 * INSTALL_LEAD_MS));
}

// The corpus runs on Business Central start between 08:03 and 10:03 (the junit timestamps of the oracle runs).
#[test]
fn the_lead_stays_on_the_day_of_the_earliest_corpus_start() {
    for start_of_day in [(8 * 3600 + 3 * 60 + 19) * 1000, START.rem_euclid(MS_PER_DAY)] {
        let start = START.div_euclid(MS_PER_DAY) * MS_PER_DAY + start_of_day;
        let mut s = session_at(start);
        s.set_install_scope(true);
        let login = s.clock_now_millis();
        assert_eq!(login.div_euclid(MS_PER_DAY), start.div_euclid(MS_PER_DAY));
    }
}
