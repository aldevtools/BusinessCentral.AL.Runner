//! A TryFunction call that hands a RecordRef to a `var` Variant parameter and whose other argument fails: the call answers false
//! and its body does not run. The note of the RecordRef (`AuxSite::IntoVarVariant`) belongs to the arguments, because a trapped
//! argument error skips exactly the `Op::Call` after them. BC does not compile the call (AL0133), so no corpus case has it.

const SRC: &str = "
codeunit 50736 C {
    var Ran: Text;
    [TryFunction] local procedure TryIt(var V: Variant; I: Integer) begin Ran := 'ran'; end;
    local procedure Fails(): Integer begin Error('argument'); end;
    procedure F(): Text var R: RecordRef; Ok: Boolean; begin
        Ran := 'not run'; Ok := TryIt(R, Fails()); exit(Format(Ok) + ' ' + Ran); end; }";

#[test]
fn a_failing_argument_beside_a_recordref_for_a_var_variant_does_not_run_the_body() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "F")), "No not run");
}
