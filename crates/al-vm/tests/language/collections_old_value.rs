//! `Dictionary.Set`, `List.Set` with a `var OldValue` and `List.GetRange` with a `var Result`
//! (corpus:"LT P107 Collections").

use al_builtins::native::Signal;

fn code(body: &str) -> String {
    format!("codeunit 50100 C {{ {body} }}")
}

fn read(src: &str) -> String {
    al_testkit::text(al_testkit::run_with(src, "C", "F", vec![]).map(|(v, _)| v))
}

#[test]
fn dictionary_set_with_old_value_hands_back_the_replaced_value() {
    // corpus:"LT P107 Collections"/P107_DictionarySetOld (P107_DictionarySetOld).
    let src = code(
        "procedure F(): Text var D: Dictionary of [Text, Integer]; Old: Integer; R: Text; begin Old := 99; \
         D.Set('a', 1, Old); R := Format(Old) + '|' + Format(D.Count()); D.Set('a', 2, Old); \
         R += '|' + Format(Old) + '|' + Format(D.Get('a')); exit(R); end;",
    );
    assert_eq!(read(&src), "99|1|1|2");
}

#[test]
fn list_set_with_old_value_hands_back_the_replaced_value_and_raises_outside_the_list() {
    // corpus:"LT P107 Collections"/P107_ListSetOld (P107_ListSetOld).
    let src = code(
        "procedure F(): Text var L: List of [Text]; Old: Text; R: Text; begin L.Add('a'); L.Add('b'); Old := 'u'; \
         L.Set(2, 'B', Old); R := Old + L.Get(2); Old := 'keep'; asserterror L.Set(3, 'z', Old); \
         R += '|' + Old + '|' + GetLastErrorCode(); exit(R); end;",
    );
    assert_eq!(read(&src), "bB|keep|ArgumentOutOfRange");
}

#[test]
fn list_get_range_into_a_var_result_replaces_its_content() {
    // corpus:"LT P107 Collections"/P107_ListGetRangeVar (P107_ListGetRangeVar), corpus:"LT P107 Collections"/P107_ListGetRangeVarSelf (P107_ListGetRangeVarSelf).
    let src = code(
        "procedure F(): Text var L: List of [Integer]; R: List of [Integer]; i: Integer; T: Text; begin \
         for i := 1 to 5 do L.Add(i * 10); R.Add(777); L.GetRange(2, 3, R); T := Format(R.Count()) + Format(R.Get(1)); \
         asserterror L.GetRange(4, 3, R); T += '|' + GetLastErrorCode() + Format(R.Count()); \
         L.GetRange(2, 2, L); T += '|' + Format(L.Count()) + Format(L.Get(1)); exit(T); end;",
    );
    assert_eq!(read(&src), "320|Argument3|220");
}

#[test]
fn the_unpinned_forms_are_refused() {
    // The Boolean results of the kinds corpus PR 1889 did not measure (a List of Time, a Time key), and a range of no items
    // that starts past the end as a statement, are not pinned. The measured kinds: `collections_used_result`.
    for body in [
        "var L: List of [Time]; Old: Time; B: Boolean; begin L.Add(0T); B := L.Set(1, 0T, Old); end;",
        "var D: Dictionary of [Time, Integer]; Old: Integer; B: Boolean; begin B := D.Set(0T, 2, Old); end;",
        "var L: List of [Integer]; R: List of [Integer]; begin L.Add(1); L.GetRange(2, 0, R); end;",
    ] {
        let src = code(&format!("procedure F() {body}"));
        match al_testkit::run_with(&src, "C", "F", vec![]) {
            Err(Signal::Unsupported(_)) => {}
            other => panic!("{body}: {other:?}"),
        }
    }
}

/// The Boolean results corpus PR 1889 measured (collections/CollSetResult.al), flagged `collection-set-getrange-result`.
#[test]
fn collections_used_result() {
    use al_builtins::assumptions::{Assumption, take_hits};
    for (body, want) in [
        // :157-214: in range Yes and OldValue; past the end No, OldValue kept, the list error's code.
        (
            "var L: List of [Text]; Old: Text; R: Text; begin L.Add('a'); R := Format(L.Set(1, 'b', Old)) + Old; Old := 'k'; \
             R += Format(L.Set(2, 'c', Old)) + Old + GetLastErrorCode(); exit(R); end;",
            "YesaNokArgumentOutOfRange",
        ),
        // :244-278: the two-argument form answers No past the end; the statement form still raises.
        (
            "var L: List of [Text]; R: Text; begin L.Add('a'); R := Format(L.Set(2, 'c')) + GetLastErrorCode(); \
             asserterror L.Set(2, 'c'); exit(R + GetLastErrorCode()); end;",
            "NoArgumentOutOfRangeArgumentOutOfRange",
        ),
        // :283-346: GetRange from Count + 1 of no items is Yes; past the end No and Result kept.
        (
            "var L: List of [Integer]; R: List of [Integer]; T: Text; begin L.Add(1); R.Add(7); T := Format(L.GetRange(2, 0, R)) + \
             Format(R.Count()); R.Add(8); T += Format(L.GetRange(3, 0, R)) + Format(R.Count()); exit(T); end;",
            "Yes0No1",
        ),
        // CollSetResultTypes.al:705-1029 (Decimal) and :3925 (Enum key): the kind changes no answer; GetRange (Count + 1, 1) is code
        // Argument, (Count, 2) too; Set at Count + 5 is ArgumentOutOfRange; an empty list answers GetRange (1, 0) Yes.
        (
            "var L: List of [Decimal]; R: List of [Decimal]; T: Text; begin T := Format(L.GetRange(1, 0, R)); L.Add(1); \
             T += Format(L.GetRange(2, 1, R)) + GetLastErrorCode(); T += Format(L.GetRange(1, 2, R)) + GetLastErrorCode(); \
             T += Format(L.Set(6, 2)) + GetLastErrorCode(); exit(T); end;",
            "YesNoArgumentNoArgumentNoArgumentOutOfRange",
        ),
        // :23-66: Dictionary.Set answers whether the key was present.
        (
            "var D: Dictionary of [Text, Integer]; Old: Integer; begin exit(Format(D.Set('a', 1, Old)) + Format(D.Set('a', 2, Old)) + Format(Old)); end;",
            "NoYes1",
        ),
    ] {
        take_hits();
        let src = code(&format!("procedure F(): Text {body}"));
        assert_eq!(read(&src), want, "{body}");
        assert!(take_hits().contains(&Assumption::CollectionSetGetRangeResult), "{body}");
    }
}

/// After a false answer at an index the probe did not read the last error for, GetLastErrorText refuses (an unpinned text).
#[test]
fn collections_used_result_unread_last_error_refuses() {
    let src = code(
        "procedure F(): Text var L: List of [Text]; R: List of [Text]; begin L.Add('a'); if L.GetRange(1, 3, R) then; exit(GetLastErrorText()); end;",
    );
    match al_testkit::run_with(&src, "C", "F", vec![]) {
        Err(Signal::Unsupported(_)) => {}
        other => panic!("{other:?}"),
    }
}
