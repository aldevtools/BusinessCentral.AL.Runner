//! `GetLastErrorText(true)` after an empty literal FieldError and a KeyIndex outside the keys: the flag marks.

use al_testrun::Outcome;

#[test]
fn an_empty_literal_on_a_fieldref_and_a_keyindex_outside_the_keys() {
    // corpus-pr2462:"LT EXI FieldError Info" FieldRefForms: an empty literal is as no text, a clean pass. KeyIndex:
    // corpus-pr2462:"LT EXS Raise Sites" RecRefFieldNotFound; the Removed key of an extension was measured on a standalone
    // app (assumption `last-error-flag-runtime-errors`).
    let src = r#"
table 69874 "LO Removed" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
tableextension 69875 "LO Removed Ext" extends "LO Removed" { fields { field(69875; Old; Integer) { } } keys { key(Gone; Old) { ObsoleteState = Removed; ObsoleteReason = 'x'; } } }
codeunit 69876 "LO Keys"
{
    Subtype = Test;

    [Test]
    procedure EmptyLiteral()
    var R: Record "LO Removed"; Ref: RecordRef; F: FieldRef;
    begin
        R.Id := 1; R.Name := 'n';
        Ref.GetTable(R);
        F := Ref.Field(2);
        asserterror F.FieldError('');
        if GetLastErrorText(true) <> 'FieldError for incorrect value of LO Removed.Name' then
            Error(GetLastErrorText(true));
    end;

    [Test]
    procedure RemovedKeyInExtension()
    var Ref: RecordRef; K: KeyRef;
    begin
        Ref.Open(Database::"LO Removed");
        asserterror K := Ref.KeyIndex(0);
        if GetLastErrorText(true) <> 'Index was outside the bounds of the array.' then
            Error(GetLastErrorText(true));
    end;
}
"#;
    let ran = al_testkit::outcomes_and_marks_in(src, "LO Keys");
    assert_eq!(ran.len(), 2);
    for (name, outcome, marks) in ran {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert_eq!(marks.is_empty(), name == "EmptyLiteral", "{name}: {marks:?}");
    }
}
