//! A platform table declaration of a build may lack a column the provider knows (al-runner issue 11924): the provider
//! fills the columns the table declares.

use al_testkit::{Built, text};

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
