//! A platform table declaration of a build may lack a column the provider knows (al-runner issue 11924): the provider
//! fills the columns the table declares.

use al_testkit::{Built, refusal, run_in, text};

const SRC: &str = r#"
table 2000000058 AllObjWithCaption
{
    fields
    {
        field(1; "Object Type"; Option) { OptionMembers = TableData,Table,,Report,,Codeunit,,,Page; }
        field(3; "Object ID"; Integer) { }
        field(4; "Object Name"; Text[30]) { }
        field(20; "Object Caption"; Text[249]) { }
        field(60; "App Package ID"; Guid) { }
        field(61; "App Runtime Package ID"; Guid) { }
        field(62; "App ID"; Guid) { }
        field(63; "AL Namespace"; Text[250]) { }
    }
    keys { key(PK; "Object Type", "Object ID") { } }
}
codeunit 50100 C
{
    procedure Name(): Text
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::Codeunit, 50100);
        exit(O."Object Name" + '|' + O."Object Caption");
    end;
}
"#;

#[test]
fn all_obj_with_caption_without_object_subtype_fills_the_other_columns() {
    let mut b = Built::new(al_testkit::compile(SRC));
    assert_eq!(text(b.run_in("C", "Name")), "C|C");
}

// A read that needs a column the declaration lacks, and can fail, refuses: Aggregate Permission Set reads "Assignable"
// of the stored tenant sets.
#[test]
fn a_read_that_needs_an_undeclared_column_refuses() {
    let src = r#"
table 2000000165 "Tenant Permission Set"
{
    fields
    {
        field(1; "App ID"; Guid) { }
        field(2; "Role ID"; Code[20]) { }
        field(3; Name; Text[30]) { }
    }
    keys { key(PK; "App ID", "Role ID") { } }
}
table 2000000167 "Aggregate Permission Set"
{
    fields
    {
        field(1; Scope; Option) { OptionMembers = System,Tenant; }
        field(2; "App ID"; Guid) { }
        field(3; "Role ID"; Code[30]) { }
        field(4; Name; Text[30]) { }
        field(5; "App Name"; Text[250]) { }
    }
    keys { key(PK; Scope, "App ID", "Role ID") { } }
}
codeunit 50100 C
{
    procedure Sets(): Integer
    var
        T: Record "Tenant Permission Set";
        A: Record "Aggregate Permission Set";
    begin
        T."Role ID" := 'X';
        T.Insert();
        exit(A.Count());
    end;
}
"#;
    let why = refusal(run_in(src, "C", "Sets"));
    assert!(
        why.contains("platform table 'Tenant Permission Set' of this build declares no field 4"),
        "{why}"
    );
}
