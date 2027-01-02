use crate::{Engine, Session};
use std::sync::Arc;

fn session(engine: &Arc<Engine>, disabled_on_hub: bool) -> Session {
    let mut s = Session::new(engine.clone());
    s.hub_disabled = disabled_on_hub;
    s.isolation_from_hub = disabled_on_hub;
    s
}

fn engine() -> Arc<Engine> {
    let l = al_testkit::compile("codeunit 50100 Nothing { }");
    Engine::new(l.program.clone(), al_testkit::blocked(&l))
}

/// A session whose login set `#Basic,#Suite`.
fn logged_in(engine: &Arc<Engine>) -> Session {
    let mut s = session(engine, true);
    s.application_areas = "#Basic,#Suite".into();
    s.login_set_areas(Default::default());
    s
}

#[test]
fn the_first_test_keeps_what_onrun_left_and_later_tests_get_the_login_list() {
    let engine = engine();
    let mut s = logged_in(&engine);
    s.set_areas("#OnRun".into());
    assert!(s.served_areas().is_none(), "OnRun's own value takes no mark");
    s.start_test_areas();
    assert_eq!(s.application_areas, "#OnRun");
    s.set_areas(String::new());
    s.start_test_areas();
    assert_eq!(s.application_areas, "#Basic,#Suite");
    assert!(s.served_areas().is_some());
}

#[test]
fn a_session_of_another_isolation_drops_the_list_of_a_held_login() {
    let engine = engine();
    let mut s = logged_in(&engine);
    s.drop_foreign_login_areas();
    assert_eq!(s.application_areas, "#Basic,#Suite");
    s.hub_disabled = false;
    s.drop_foreign_login_areas();
    assert_eq!(s.application_areas, "");
    s.start_test_areas();
    assert!(s.application_areas.is_empty() && s.served_areas().is_none());
}

/// The empty text that code set itself is BC's answer (corpus-pr3225:"LT LAA Values Emptied"/T1_FirstReadsEmpty), so reading it
/// closes no start in another company. Without the login's list the empty text is a known wrong value.
#[test]
fn an_empty_text_the_code_set_is_no_wrong_read() {
    let engine = engine();
    for (mut s, wrong) in [(logged_in(&engine), false), (session(&engine, true), true)] {
        s.in_test_codeunit = true;
        s.set_areas(String::new());
        s.application_area(None).unwrap();
        assert_eq!(s.started_open.wrong_read.get().is_some(), wrong);
    }
}

#[test]
fn without_a_login_every_test_starts_with_no_area() {
    let engine = engine();
    let mut s = session(&engine, false);
    s.login_set_areas(Default::default());
    s.set_areas("#Own".into());
    s.start_test_areas();
    assert_eq!(s.application_areas, "");
    assert!(s.served_areas().is_none());
}

/// A session in which a company-open subscriber set the areas.
fn set_by_a_subscriber(engine: &Arc<Engine>) -> Session {
    let mut s = session(engine, true);
    s.opening_company = true;
    s.set_areas("#Subscriber".into());
    s.opening_company = false;
    s
}

/// Issue 12938: OnRun reads what a company-open subscriber set and every test starts with no area, as in a run without the
/// login's list, whether an earlier codeunit had the list (`true`) or not.
#[test]
fn a_value_a_company_open_subscriber_set_keeps_the_login_list_out() {
    let engine = engine();
    for earlier_list in [true, false] {
        let earlier = earlier_list.then(|| logged_in(&engine).take_login_areas()).flatten();
        let mut s = set_by_a_subscriber(&engine);
        assert!(s.areas_set_at_open());
        s.keep_login_areas(earlier);
        assert_eq!(s.application_areas, "#Subscriber");
        assert!(s.served_areas().is_none(), "no mark: main has none");
        s.set_areas("#OnRun".into());
        for _ in 0..2 {
            s.start_test_areas();
            assert_eq!(s.application_areas, "");
            assert!(s.served_areas().is_none());
        }
        s.in_test_codeunit = true;
        s.application_area(None).unwrap();
        assert!(
            s.started_open.wrong_read.get().is_some(),
            "the empty text is a known wrong value"
        );
    }
}

/// The first login found no setup rows; a test wrote some, and the next codeunit's own login makes a list of them.
#[test]
fn a_later_codeunit_gets_no_list_when_the_first_login_left_none() {
    let engine = engine();
    let mut first = session(&engine, true);
    first.login_set_areas(Default::default());
    let mut later = logged_in(&engine);
    later.keep_login_areas(first.take_login_areas());
    assert_eq!(later.application_areas, "");
    later.set_areas("#OnRun".into());
    later.test_method_begins();
    later.start_test_areas();
    assert_eq!(later.application_areas, "");
    later.in_test_codeunit = true;
    later.application_area(None).unwrap();
    assert!(later.started_open.wrong_read.get().is_some());
}

#[test]
fn what_onrun_left_reaches_no_second_test_when_the_first_is_not_run() {
    let engine = engine();
    let mut s = logged_in(&engine);
    s.set_areas("#OnRun".into());
    s.test_method_begins();
    s.test_method_begins();
    s.start_test_areas();
    assert_eq!(s.application_areas, "#Basic,#Suite");
}

#[test]
fn what_a_refused_onrun_set_reaches_no_test() {
    let engine = engine();
    let mut s = logged_in(&engine);
    s.set_areas("#OnRun".into());
    s.refused_on_run_areas();
    s.test_method_begins();
    s.start_test_areas();
    assert_eq!(s.application_areas, "#Basic,#Suite");
}

/// The codeunit after it, whose own login raised no such subscriber: no list either.
#[test]
fn a_later_codeunit_gets_no_list_after_a_subscriber_set_the_areas() {
    let engine = engine();
    let earlier = set_by_a_subscriber(&engine).take_login_areas();
    let mut later = logged_in(&engine);
    later.keep_login_areas(earlier);
    assert_eq!(later.application_areas, "");
    later.set_areas("#OnRun".into());
    later.start_test_areas();
    assert_eq!(later.application_areas, "");
}

#[test]
fn the_list_of_the_first_login_reaches_a_later_disabled_codeunit_through_a_shared_baseline() {
    let engine = engine();
    let thawed = logged_in(&engine)
        .capture_baseline()
        .freeze()
        .expect("plain values")
        .thaw(None);
    for (disabled_on_hub, expected) in [(true, "#Basic,#Suite"), (false, "")] {
        let mut later = session(&engine, disabled_on_hub);
        later.restore_baseline(&thawed);
        let earlier = later.take_login_areas();
        assert!(earlier.is_some());
        // The rows changed since: this session's own login finds another list.
        later.application_areas = if disabled_on_hub { "#Changed" } else { "" }.into();
        later.login_set_areas(Default::default());
        later.keep_login_areas(earlier);
        later.start_test_areas();
        later.start_test_areas();
        assert_eq!(later.application_areas, expected, "on the hub: {disabled_on_hub}");
    }
}
