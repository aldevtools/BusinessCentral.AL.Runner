//! A TestPage path whose outcome no corpus test pins is refused, not run with a picked behavior (hard rule 4;
//! the corpus probes are queued in aldevtools/BusinessCentral.AL.Language.Tests#712).

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;

fn refused(r: Result<Value, Signal>, needle: &str) {
    match r {
        Err(Signal::Unsupported(why)) => assert!(why.contains(needle), "{why}"),
        other => panic!("expected a refusal naming {needle}, got {other:?}"),
    }
}

/// An `Error('')` out of a table field's OnValidate during `TestPage.SetValue` ends the SetValue quietly on a List and a Card,
/// and the row keeps its value (corpus:"LT QI EE Tests"/QZ_EE_TableValidate_ConfirmNo_List_NoAsserterror, corpus:"LT QI EE Tests"/QZ_EE_TableValidate_ConfirmNo_List_Asserterror, corpus:"LT QI EE Tests"/QZ_EE_TableValidate_Direct_List_NoAsserterror, corpus:"LT QI EE Tests"/QZ_EE_TableValidate_Direct_Card_NoAsserterror); on a Document it is assumed
/// (`table-validate-empty-error`, corpus PR 2605), and on a page type no probe measured it is refused.
#[test]
fn an_empty_error_out_of_a_table_on_validate_during_set_value_is_quiet_on_the_measured_page_types() {
    let src = r#"
table 69965 "EE Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { trigger OnValidate() begin if not Flag then Error(''); end; }
    }
    keys { key(PK; Id) { } }
}
page 69966 "EE List"
{
    PageType = List; SourceTable = "EE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Flag; Rec.Flag) { } } } }
}
page 69967 "EE Card"
{
    PageType = Card; SourceTable = "EE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Flag; Rec.Flag) { } } }
}
page 69969 "EE Doc"
{
    PageType = Document; SourceTable = "EE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Flag; Rec.Flag) { } } }
}
page 69972 "EE Dialog"
{
    PageType = StandardDialog; SourceTable = "EE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Flag; Rec.Flag) { } } }
}
codeunit 69968 C
{
    procedure OnList()
    var R: Record "EE Row"; P: TestPage "EE List";
    begin
        R.Id := 1; R.Flag := true; R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
        P.Flag.SetValue(false);
        if P.Flag.Value() <> 'Yes' then Error('shown %1', P.Flag.Value());
    end;
    procedure OnCard()
    var R: Record "EE Row"; P: TestPage "EE Card";
    begin
        R.Id := 1; R.Flag := true; R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
        P.Flag.SetValue(false);
        if P.Flag.Value() <> 'Yes' then Error('shown %1', P.Flag.Value());
        P.Close();
        R.Get(1);
        if not R.Flag then Error('stored No');
        if GetLastErrorCode() <> 'NSValidateField:Dialog' then Error('code %1', GetLastErrorCode());
    end;
    procedure OnDoc()
    var R: Record "EE Row"; P: TestPage "EE Doc";
    begin
        R.Id := 1; R.Flag := true; R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
        P.Flag.SetValue(false);
        if P.Flag.Value() <> 'Yes' then Error('shown %1', P.Flag.Value());
    end;
    procedure OnDialog()
    var R: Record "EE Row"; P: TestPage "EE Dialog";
    begin
        R.Id := 1; R.Flag := true; R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
        P.Flag.SetValue(false);
    end;
}
"#;
    take_hits();
    assert!(al_testkit::run_in(src, "C", "OnList").is_ok());
    assert!(al_testkit::run_in(src, "C", "OnCard").is_ok());
    assert!(take_hits().is_empty());
    assert!(al_testkit::run_in(src, "C", "OnDoc").is_ok());
    assert!(take_hits().contains(&Assumption::TableValidateEmptyError));
    refused(al_testkit::run_in(src, "C", "OnDialog"), "empty text");
}

/// A list whose repeater (not the page) says `Editable = false` shows no blank new-row line: Next on the last row answers false
/// (pinned since corpus branch al-runtime-rs-staging-y65, corpus:"LT Y65 RO Tests"/Y65_RO_List; the cases
/// are in `read_only_repeater_new_line.rs`; an Editable expression other than page variables stays refused there).
#[test]
fn a_list_whose_repeater_is_read_only_has_no_blank_line() {
    let src = r#"
table 69969 "RR Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
page 69970 "RR List"
{
    PageType = List; SourceTable = "RR Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { Editable = false; field(Id; Rec.Id) { } } } }
}
codeunit 69971 C
{
    procedure Walk(): Text
    var R: Record "RR Row"; P: TestPage "RR List"; T: Text;
    begin
        R.Id := 1; R.Insert();
        R.Id := 2; R.Insert();
        P.OpenEdit();
        P.First();
        T := P.Id.Value();
        P.Next();
        T += P.Id.Value();
        exit(T);
    end;
    procedure PastTheEnd(): Boolean
    var R: Record "RR Row"; P: TestPage "RR List";
    begin
        R.Id := 1; R.Insert();
        P.OpenEdit();
        P.First();
        exit(P.Next());
    end;
}
"#;
    assert_eq!(al_testkit::text(al_testkit::run_in(src, "C", "Walk")), "12");
    assert!(!al_testkit::boolean(al_testkit::run_in(src, "C", "PastTheEnd")));
}
