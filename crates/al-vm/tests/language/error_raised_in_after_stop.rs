//! A routine the runner stops forgets the object of its uncaught error (`Session::forget_uncaught_raise`): the session
//! keeps the object of the last error its code caught, which goes with the last error AL code reads. Internal state:
//! no corpus case reaches it (review of al-runner PR 10760).

const SRC: &str = "
codeunit 50760 Try { [TryFunction] procedure Fails() begin Error('first'); end; }
codeunit 50761 Install {
    procedure CaughtThenStops() var T: Codeunit Try; begin if T.Fails() then; Error('stop'); end;
    procedure Stops() begin Error('stop'); end; }";

#[test]
fn a_stopped_routine_keeps_the_object_of_the_error_it_caught() {
    let mut b = al_testkit::Built::from_source(SRC);
    let caught = b.routine_in("Try", "Fails").0;
    for routine in ["CaughtThenStops", "Stops"] {
        b.session.note_raised_mark();
        assert!(b.run_in("Install", routine).is_err());
        b.session.forget_uncaught_raise();
        assert_eq!(b.session.error_raised_in(), Some(caught), "{routine}");
    }
}
