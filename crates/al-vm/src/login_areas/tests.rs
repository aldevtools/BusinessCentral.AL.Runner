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

/// No cell has a company-open subscriber that sets the areas: OnRun reads its value and every test starts with no area, as in
/// a run without the login's list.
#[test]
fn a_value_set_before_the_login_step_is_kept_from_the_list_of_an_earlier_login() {
    let engine = engine();
    let earlier = logged_in(&engine).take_login_areas();
    let mut s = session(&engine, true);
    assert!(!s.areas_set_before_login());
    s.set_areas("#Subscriber".into());
    assert!(s.areas_set_before_login());
    s.keep_login_areas(earlier);
    assert_eq!(s.application_areas, "#Subscriber");
    s.start_test_areas();
    assert_eq!(s.application_areas, "");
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
