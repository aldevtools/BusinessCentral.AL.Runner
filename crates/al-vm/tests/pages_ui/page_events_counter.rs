//! The count of the platform page events that run (`Session::raise_page_event`, read by `validate_rec_measured`): a List
//! control's OnAfterValidateEvent is raised through it, and the count is back to 0 after the TestPage call returns, with the
//! subscriber's result or with its error. A subscriber on a List cannot be reached by the neighbor rows with a cell route:
//! the page's shape (`hand_on_page_shape.rs`) refuses a page with a subscriber, so this test reads the count itself.

const SRC: &str = r#"
codeunit 69990 "PC Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(T: Text) begin Entries += T + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}
table 69991 "PC Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
page 69992 "PC List"
{
    PageType = List; SourceTable = "PC Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
}
codeunit 69993 "PC Subs"
{
    EventSubscriberInstance = Manual;
    var Fail: Boolean;
    procedure FailOnValidate(F: Boolean) begin Fail := F; end;

    [EventSubscriber(ObjectType::Page, Page::"PC List", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure OnAfterValidateName(var Rec: Record "PC Row")
    var Log: Codeunit "PC Log";
    begin
        Log.Add('sub.OnAfterValidateEvent ' + Rec.Name);
        if Fail then
            Error('subscriber failed');
    end;
}
codeunit 69994 C
{
    procedure SetName(Fail: Boolean): Text
    var R: Record "PC Row"; P: TestPage "PC List"; S: Codeunit "PC Subs"; Log: Codeunit "PC Log";
    begin
        R.Id := 1; R.Insert();
        S.FailOnValidate(Fail);
        BindSubscription(S);
        P.OpenEdit();
        P.Name.SetValue('N');
        exit(Log.Take());
    end;
}
"#;

#[test]
fn a_list_controls_validate_event_runs_and_leaves_the_count_at_zero() {
    let mut b = al_testkit::Built::from_source(SRC);
    let (oi, ri) = b.routine_in("C", "SetName");
    let (v, _) = b.call(oi, ri, vec![al_builtins::value::Value::Boolean(false)]).unwrap();
    assert_eq!(al_testkit::text(Ok(v)), "sub.OnAfterValidateEvent N;");
    assert_eq!(b.session.page_events_running(), 0);
}

#[test]
fn the_count_is_back_to_zero_when_the_subscriber_fails() {
    let mut b = al_testkit::Built::from_source(SRC);
    let (oi, ri) = b.routine_in("C", "SetName");
    let r = b.call(oi, ri, vec![al_builtins::value::Value::Boolean(true)]);
    assert!(r.is_err(), "{r:?}");
    assert_eq!(b.session.page_events_running(), 0);
}
