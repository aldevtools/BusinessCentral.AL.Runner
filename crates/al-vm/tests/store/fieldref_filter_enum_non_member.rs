//! FieldRef.SetFilter on an Enum field with a word that is no member raises BC's error under 1033 and 2067
//! (corpus:"LT ECR Enum Readers"/ECR_FieldRefs_1033, corpus:"LT ECR Enum Readers"/ECR_FieldRefs_2067, whose tests stop earlier, at
//! FieldRef.OptionCaption of an enum with a CaptionML). On a temporary record the shape stays refused.

use al_testkit::{run_in, text};

const SRC: &str = r#"
enum 69980 "FN Kind"
{
    value(0; Open) { CaptionML = ENU = 'Open cap', NLB = 'Open BE'; }
    value(1; Closed) { CaptionML = ENU = 'Closed cap', NLB = 'Gesloten BE'; }
}
table 69980 "FN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Status; Enum "FN Kind") { }
    }
    keys { key(PK; Id) { } }
}
codeunit 69981 T
{
    local procedure ErrorOf(var RecRef: RecordRef; Language: Integer; Word: Text): Text
    var FldRef: FieldRef;
    begin
        FldRef := RecRef.Field(2);
        GlobalLanguage(Language);
        asserterror FldRef.SetFilter(Word);
        GlobalLanguage(1033);
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    procedure English(): Text
    var RecRef: RecordRef;
    begin
        RecRef.Open(69980);
        exit(ErrorOf(RecRef, 1033, 'Gesloten BE'));
    end;

    procedure Dutch(): Text
    var RecRef: RecordRef;
    begin
        RecRef.Open(69980);
        exit(ErrorOf(RecRef, 2067, 'Closed cap'));
    end;

    procedure Temporary(): Text
    var RecRef: RecordRef;
    begin
        RecRef.Open(69980, true);
        exit(ErrorOf(RecRef, 1033, 'Gesloten BE'));
    end;
}
"#;

#[test]
fn a_word_that_is_no_member_raises_the_error_of_the_session_language() {
    assert_eq!(
        text(run_in(SRC, "T", "English")),
        "The filter \"Gesloten BE\" is not valid for the Status field on the FN Row table. 'Gesloten BE' is not an option. The existing options are: Open cap,Closed cap|Filter:CSide"
    );
    assert_eq!(
        text(run_in(SRC, "T", "Dutch")),
        "Het filter \"Closed cap\" is niet geldig voor het veld Status in de tabel FN Row. 'Closed cap' is geen optie. De bestaande opties zijn: Open BE,Gesloten BE|Filter:CSide"
    );
}

#[test]
fn a_temporary_record_stays_refused() {
    let refused = format!("{:?}", run_in(SRC, "T", "Temporary"));
    assert!(
        refused.contains("Unsupported") && refused.contains("is not a member of the enum"),
        "{refused}"
    );
}
