//! SetFilter on a Media field with a Guid as text (al-runner issue 5991: corpus:"LT SO Media Filter"
//! SO_MediaFilter_NullGuidForms, SO_MediaFilter_MediaIdOfFilledRow): an empty field equals the null Guid, another Guid matches no
//! empty field.

const SRC: &str = "table 50715 MediaRow { fields { field(1; EntryNo; Integer) { AutoIncrement = true; } field(2; MediaValue; Media) { } field(3; Pics; MediaSet) { } }
        keys { key(PK; EntryNo) { } } }
    codeunit 50767 C {
        local procedure Count(Filter: Text): Integer var R: Record MediaRow; RecRef: RecordRef; F: FieldRef; begin
            R.DeleteAll(); R.Init(); R.Insert(); RecRef.Open(Database::MediaRow);
            F := RecRef.Field(R.FieldNo(MediaValue)); F.SetFilter(Filter); exit(RecRef.Count()); end;
        procedure NotNull(): Text begin exit(Format(Count('<>00000000-0000-0000-0000-000000000000'))); end;
        procedure IsNull(): Text begin exit(Format(Count('{00000000-0000-0000-0000-000000000000}'))); end;
        procedure FindSet(): Text var R: Record MediaRow; RecRef: RecordRef; F: FieldRef; begin
            R.DeleteAll(); R.Init(); R.Insert(); RecRef.Open(Database::MediaRow);
            F := RecRef.Field(R.FieldNo(MediaValue)); F.SetFilter('<>00000000-0000-0000-0000-000000000000');
            exit(Format(RecRef.FindSet())); end;
        procedure OtherGuid(): Text begin exit(Format(Count('<>11111111-0000-0000-0000-000000000000'))); end;
        procedure Invalid(): Text var R: Record MediaRow; begin asserterror R.SetFilter(MediaValue, 'abc');
            exit(GetLastErrorText() + '|' + GetLastErrorCode()); end;
        procedure QuotedEmpty(): Text var R: Record MediaRow; begin asserterror R.SetFilter(MediaValue, '''''');
            exit(GetLastErrorText() + '|' + GetLastErrorCode()); end;
        procedure NotQuotedEmpty(): Text var R: Record MediaRow; begin asserterror R.SetFilter(MediaValue, '<>''''');
            exit(GetLastErrorText() + '|' + GetLastErrorCode()); end;
        local procedure SetCount(Filter: Text): Text var R: Record MediaRow; begin
            R.DeleteAll(); R.Init(); R.EntryNo := 1; R.Insert(); R.Init(); R.EntryNo := 2; R.Insert(); R.SetFilter(Pics, Filter);
            exit(R.GetFilter(Pics) + '|' + Format(R.Count())); end;
        procedure SetNull(): Text begin exit(SetCount('00000000-0000-0000-0000-000000000000')); end;
        procedure SetNotNull(): Text begin exit(SetCount('<>00000000-0000-0000-0000-000000000000')); end;
        procedure SetOtherGuid(): Text begin exit(SetCount('11111111-0000-0000-0000-000000000000')); end;
        procedure SetInvalid(): Text begin exit(SetCount('abc')); end; }";

#[test]
fn an_empty_media_field_equals_the_null_guid() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "NotNull")), "0");
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "IsNull")), "1");
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "FindSet")), "No");
}

#[test]
fn another_guid_text_does_not_match_an_empty_field() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "OtherGuid")), "1");
}

#[test]
fn a_text_that_is_no_guid_raises_the_guid_format_error() {
    // corpus:"LT SO Media Filter" SO_MediaFilter_InvalidText `abc`.
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "Invalid")),
        "The filter \"abc\" is not valid for the MediaValue field on the MediaRow table. Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits.|Filter:CSide"
    );
}

#[test]
fn a_quoted_empty_text_raises_the_guid_format_error() {
    // corpus:"LT SO Media Filter"/SO_MediaFilter_EmptyAndQuoted (SO_MediaFilter_EmptyAndQuoted `quoted empty`, `<> quoted empty`).
    let tail = " is not valid for the MediaValue field on the MediaRow table. Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits.|Filter:CSide";
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "QuotedEmpty")),
        format!("The filter \"''\"{tail}")
    );
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "NotQuotedEmpty")),
        format!("The filter \"<>''\"{tail}")
    );
}

#[test]
fn the_null_guid_on_a_media_set_field_matches_the_empty_sets() {
    // corpus:"LT SO Media Filter"/SO_MediaSetFilter_NullGuidForms (SO_MediaSetFilter_NullGuidForms `null`, `<>null`).
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "SetNull")),
        "{00000000-0000-0000-0000-000000000000}|2"
    );
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "SetNotNull")),
        "<>{00000000-0000-0000-0000-000000000000}|0"
    );
}

#[test]
fn other_media_set_filter_texts_stay_refused() {
    // A text that is no Guid is not pinned on a MediaSet field.
    assert!(matches!(
        al_testkit::run_in(SRC, "C", "SetInvalid"),
        Err(al_builtins::native::Signal::Unsupported(_))
    ));
}

#[test]
fn another_guid_on_a_media_set_field_matches_no_empty_set() {
    // A bare Guid other than the null Guid reads back braced and keeps no empty set
    // (corpus:"RRF MediaGuid Tests"/MediaSet_SetFilter_FixedGuidText `eq`, `eq bare`).
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "SetOtherGuid")),
        "{11111111-0000-0000-0000-000000000000}|0"
    );
}
