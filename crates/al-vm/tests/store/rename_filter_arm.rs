//! A rename follows a TableRelation arm whose condition is `Field = filter(x)` (assumption
//! rename-follows-filter-condition-arms; Tests-ERM price list tests rename an Item, which Purchase Line."No." reaches through
//! `Document Type = filter(<> "Credit Memo" & <> "Return Order")`).

use al_builtins::assumptions::{Assumption, take_hits};
use al_testkit::text;

const SRC: &str = r#"
table 69960 "RFA Parent" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { } } }
table 69961 "RFA Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = A,B,C; }
        field(3; Ref; Code[20]) { TableRelation = if (Kind = filter(<> C)) "RFA Parent".Code; }
    }
    keys { key(PK; Id) { } }
}
codeunit 69962 C
{
    procedure F(): Text
    var P: Record "RFA Parent"; C1: Record "RFA Child"; C2: Record "RFA Child";
    begin
        P.Code := 'OLD'; P.Insert();
        C1.Id := 1; C1.Kind := C1.Kind::A; C1.Ref := 'OLD'; C1.Insert();
        C2.Id := 2; C2.Kind := C2.Kind::C; C2.Ref := 'OLD'; C2.Insert();
        P.Rename('NEW');
        C1.Get(1); C2.Get(2);
        exit(C1.Ref + '|' + C2.Ref);
    end;
}
"#;

#[test]
fn a_rename_reaches_the_rows_that_pass_a_filter_condition() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "F")), "NEW|OLD");
}

/// `SRC` with an assumed filter form and one referencing row of kind `kind` that holds `held`; the marks of the Rename.
fn marks(kind: &str, held: &str) -> (String, bool) {
    let src = SRC
        .replace("filter(<> C)", "filter(<> B & <> C)")
        .replace(
            "C1.Kind := C1.Kind::A; C1.Ref := 'OLD'",
            &format!("C1.Kind := C1.Kind::{kind}; C1.Ref := '{held}'"),
        )
        .replace(
            "C2.Id := 2; C2.Kind := C2.Kind::C; C2.Ref := 'OLD'; C2.Insert();",
            "C2.Id := 2; C2.Insert();",
        );
    take_hits();
    let got = text(al_testkit::run_in(&src, "C", "F"));
    (got, take_hits().contains(&Assumption::RenameFollowsFilterConditionArms))
}

/// The filter decides nothing when no referencing row holds the old key, so the Rename rests on no assumption.
#[test]
fn a_rename_without_a_referencing_row_marks_no_filter_assumption() {
    assert_eq!(marks("A", "OTHER"), ("OTHER|".into(), false));
}

/// A row that holds the old key follows, or stays, by what the filter says: both rest on the assumption.
#[test]
fn a_row_that_holds_the_old_key_marks_the_filter_assumption() {
    assert_eq!(marks("A", "OLD"), ("NEW|".into(), true));
    assert_eq!(marks("B", "OLD"), ("OLD|".into(), true));
}

/// A shared row renamed from another company: only the row before the rename passes the key condition, and the new key
/// does not fit the referencing field. Not measured, so the Rename completes and the referencing row stays.
const SHARED_SRC: &str = r#"
table 69963 "RFA Shared"
{
    DataPerCompany = false;
    fields { field(1; Typ; Code[10]) { } field(2; Code; Code[20]) { } }
    keys { key(PK; Typ, Code) { } }
}
table 69964 "RFA Short"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Ref; Code[10]) { TableRelation = "RFA Shared".Code where(Typ = const('A')); }
    }
    keys { key(PK; Id) { } }
}
table 2000000006 Company
{
    DataPerCompany = false;
    fields { field(1; Name; Text[30]) { } }
    keys { key(PK; Name) { } }
}
table 2000000068 "Record Link"
{
    fields { field(1; "Link ID"; Integer) { } field(2; "Record ID"; RecordID) { } field(12; Company; Text[30]) { } }
    keys { key(PK; "Link ID") { } }
}
codeunit 69965 C
{
    procedure F(): Text
    var Co: Record Company; S: Record "RFA Shared"; R: Record "RFA Short";
    begin
        Co.Name := 'OTHER'; Co.Insert(); Commit();
        R.Id := 1; R.Ref := 'OLD'; R.Insert();
        S.ChangeCompany('OTHER');
        S.Typ := 'A'; S.Code := 'OLD'; S.Insert();
        S.Rename('D', 'LONGERTHANTEN');
        R.Get(1);
        exit(R.Ref);
    end;
}
"#;

#[test]
fn a_key_only_the_old_row_takes_and_that_does_not_convert_leaves_the_rename_to_complete() {
    assert_eq!(text(al_testkit::run_in(SHARED_SRC, "C", "F")), "OLD");
}
