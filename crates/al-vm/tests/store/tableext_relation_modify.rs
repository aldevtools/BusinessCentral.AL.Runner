//! `modify(Field) { TableRelation = ...; }` in a table extension adds its arms after the base field's arms; the first arm
//! that applies decides (corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Unconditional_ValidateUsesWhichTable, corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Conditional_ValidatePerCondition, objects in
//! table-objects/BsObjects.al): an unconditional base relation keeps deciding, and a conditional one is
//! extended by the extension's condition. The mixes of arms with and without conditions that the corpus measures
//! (corpus:"Test TableExt Field Relation", the PYD_ModifyTableRelation_ cells) apply in a Validate from AL code; every
//! other mix and every other reader of the relation is refused.

use al_builtins::native::Signal;
use al_testkit::{run, text};

fn src(base_ref: &str, ext_ref: &str, body: &str) -> String {
    format!(
        r#"
table 69970 "RM Base"
{{
    fields
    {{
        field(1; Id; Integer) {{ }}
        field(5; Ref; Code[20]) {{ TableRelation = {base_ref}; }}
        field(6; Kind; Option) {{ OptionMembers = X,Y,Z; }}
    }}
    keys {{ key(PK; Id) {{ }} }}
}}
table 69971 "RM Target A" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}
table 69972 "RM Target B" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}
tableextension 69973 "RM Ext" extends "RM Base"
{{
    fields {{ modify(Ref) {{ TableRelation = {ext_ref}; }} }}
}}
codeunit 69974 C
{{
    local procedure Try(Kind: Option X,Y,Z; Value: Code[20]): Text
    var B: Record "RM Base";
    begin
        B.Init(); B.Kind := Kind;
        ClearLastError();
        asserterror begin B.Validate(Ref, Value); Error('ok'); end;
        exit(GetLastErrorText());
    end;
    procedure F(): Text
    var A: Record "RM Target A"; T: Record "RM Target B";
    begin
        A.Code := 'ONLYA'; A.Insert(); T.Code := 'ONLYB'; T.Insert(); Commit();
        {body}
    end;
}}
"#
    )
}

#[test]
fn an_unconditional_base_relation_keeps_deciding() {
    let s = src(
        "\"RM Target A\"",
        "\"RM Target B\"",
        "exit(Try(0, 'ONLYA') + '|' + Try(0, 'ONLYB'));",
    );
    assert_eq!(
        text(run(&s, "F")),
        "ok|The field Ref of table RM Base contains a value (ONLYB) that cannot be found in the related table (RM Target A)."
    );
}

#[test]
fn a_conditional_base_relation_gets_the_extension_condition_after_it() {
    let s = src(
        "if (Kind = const(X)) \"RM Target A\"",
        "if (Kind = const(Y)) \"RM Target B\"",
        "exit(Try(0, 'ONLYA') + '|' + Try(0, 'ONLYB') + '|' + Try(1, 'ONLYB') + '|' + Try(1, 'ONLYA') + '|' + Try(2, 'NONE'));",
    );
    assert_eq!(
        text(run(&s, "F")),
        "ok|The field Ref of table RM Base contains a value (ONLYB) that cannot be found in the related table (RM Target A).|ok|\
         The field Ref of table RM Base contains a value (ONLYA) that cannot be found in the related table (RM Target B).|ok"
    );
}

fn refusal(s: &str) -> String {
    match run(s, "F") {
        Err(Signal::Unsupported(r)) => r.to_string(),
        other => panic!("{other:?}"),
    }
}

/// corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseConditional_ExtUnconditional_XY and
/// corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseConditional_ExtUnconditional_Z.
#[test]
fn a_condition_then_a_plain_relation_validates_by_the_first_arm_that_applies() {
    let s = src(
        "if (Kind = const(X)) \"RM Target A\"",
        "\"RM Target B\"",
        "exit(Try(0, 'ONLYA') + '|' + Try(0, 'ONLYB') + '|' + Try(2, 'ONLYB') + '|' + Try(2, 'ONLYA'));",
    );
    assert_eq!(
        text(run(&s, "F")),
        "ok|The field Ref of table RM Base contains a value (ONLYB) that cannot be found in the related table (RM Target A).|ok|\
         The field Ref of table RM Base contains a value (ONLYA) that cannot be found in the related table (RM Target B)."
    );
}

#[test]
fn a_mix_the_corpus_does_not_measure_is_refused() {
    let s = src(
        "\"RM Target A\"",
        "if (Kind = const(Y)) \"RM Target B\"",
        "exit(Try(1, 'ONLYB'));",
    );
    assert!(refusal(&s).contains("TableRelation of RM Base.Ref"));
}

/// Only Validate is measured: `FieldRef.Relation` of a measured mix stays refused.
#[test]
fn the_relation_of_a_measured_mix_is_refused() {
    let s = src(
        "if (Kind = const(X)) \"RM Target A\"",
        "\"RM Target B\"",
        "exit(Relation());
    end;
    local procedure Relation(): Text
    var B: Record \"RM Base\"; R: RecordRef;
    begin
        R.GetTable(B);
        exit(Format(R.Field(5).Relation));",
    );
    assert!(refusal(&s).contains("TableRelation of RM Base.Ref"));
}

/// Which rows a rename follows through a mix is not measured. The refusal reads every text of the relation: here the
/// extension's text, the last one, does not name the renamed table.
#[test]
fn renaming_a_row_of_a_table_that_an_earlier_text_of_a_mix_names_is_refused() {
    let s = src(
        "if (Kind = const(X)) \"RM Target A\"",
        "\"RM Target B\"",
        "B.Id := 1; B.Validate(Ref, 'ONLYA'); B.Insert(); A.Rename('NEW'); exit('renamed');",
    )
    .replace(
        "var A: Record \"RM Target A\"; T:",
        "var B: Record \"RM Base\"; A: Record \"RM Target A\"; T:",
    );
    assert!(refusal(&s).starts_with("Rename of RM Target A: RM Base.Ref relates to it"));
}

/// The same for a mix that no reader applies (al-runner issue 11752).
#[test]
fn renaming_a_row_of_a_table_that_an_earlier_text_of_an_unread_relation_names_is_refused() {
    let s = src(
        "\"RM Target A\"",
        "if (Kind = const(Y)) \"RM Target B\"",
        "B.Id := 1; B.Ref := 'ONLYA'; B.Insert(); A.Rename('NEW'); exit('renamed');",
    )
    .replace(
        "var A: Record \"RM Target A\"; T:",
        "var B: Record \"RM Base\"; A: Record \"RM Target A\"; T:",
    );
    assert!(refusal(&s).starts_with("Rename of RM Target A: RM Base.Ref relates to it"));
}

/// Main's answer stays when no row holds the key, when the condition of the arm fails for the row that does, and when only a
/// condition names the table.
#[test]
fn an_earlier_text_of_an_unread_relation_stops_only_a_rename_a_row_could_follow() {
    for (own, kind, held) in [
        ("if (Kind = const(X)) \"RM Target A\"", "X", "ONLYB"),
        ("if (Kind = const(X)) \"RM Target A\"", "Y", "ONLYA"),
        ("if (Kind = const(\"RM Target A\")) \"RM Target B\"", "X", "ONLYA"),
    ] {
        let body = format!(
            "B.Id := 1; B.Kind := B.Kind::{kind}; B.Ref := '{held}'; B.Insert(); A.Rename('NEW'); exit('renamed');"
        );
        let s = src(own, "\"RM Target B\"", &body)
            .replace("OptionMembers = X,Y,Z;", "OptionMembers = X,Y,\"RM Target A\";")
            .replace(
                "var A: Record \"RM Target A\"; T:",
                "var B: Record \"RM Base\"; A: Record \"RM Target A\"; T:",
            );
        assert_eq!(text(run(&s, "F")), "renamed", "{own} {kind}");
    }
}
