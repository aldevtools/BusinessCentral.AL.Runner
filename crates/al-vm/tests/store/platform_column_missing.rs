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

// Review of PR 11992, HIGH 1: the Encoding column is read to find its member, so an undeclared one is not read at all.
#[test]
fn xmlport_metadata_without_encoding_fills_the_other_columns() {
    let src = r#"
table 2000000280 "XmlPort Metadata"
{
    fields
    {
        field(1; ID; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; ID) { } }
}
xmlport 50100 X
{
    schema { textelement(Root) { } }
}
codeunit 50100 C
{
    procedure Name(): Text
    var
        M: Record "XmlPort Metadata";
    begin
        M.Get(50100);
        exit(M.Name);
    end;
}
"#;
    assert_eq!(text(run_in(src, "C", "Name")), "X");
}

// HIGH 2: without Name the stand-ins of area(Promoted) cannot be told from real rows, so a read that could see one refuses.
#[test]
fn page_action_stand_ins_without_name_are_refused() {
    let src = r#"
table 2000000143 "Page Action"
{
    fields
    {
        field(1; "Page ID"; Integer) { }
        field(2; "Action ID"; Integer) { }
    }
    keys { key(PK; "Page ID", "Action ID") { } }
}
page 50100 P
{
    actions
    {
        area(Processing) { action(A) { trigger OnAction() begin end; } }
        area(Promoted) { actionref(R; A) { } }
    }
}
codeunit 50100 C
{
    procedure Rows(): Integer
    var
        Act: Record "Page Action";
    begin
        Act.SetRange("Page ID", 50100);
        exit(Act.Count());
    end;
}
"#;
    let why = refusal(run_in(src, "C", "Rows"));
    assert!(why.contains("Promoted area"), "{why}");
}

// HIGH 3: in an app's install session the rows of apps not installed yet are left out by their app column. Without the
// column they cannot be told apart, so the read refuses.
#[test]
fn an_install_read_without_the_app_column_is_refused() {
    let src = r#"
table 2000000038 AllObj
{
    fields
    {
        field(1; "Object Type"; Option) { OptionMembers = TableData,Table,,Report,,Codeunit,,,Page; }
        field(3; "Object ID"; Integer) { }
        field(4; "Object Name"; Text[30]) { }
    }
    keys { key(PK; "Object Type", "Object ID") { } }
}
codeunit 50100 C
{
    procedure Seen(): Boolean
    var
        O: Record AllObj;
    begin
        O.SetRange("Object ID", 50101);
        exit(not O.IsEmpty());
    end;
}
codeunit 50101 Later { }
"#;
    let mut l = al_testkit::compile(src);
    let program = std::sync::Arc::make_mut(&mut l.program);
    program.apps = [
        "aa011992-0000-4000-8000-000000000000",
        "bb011992-0000-4000-8000-000000000000",
    ]
    .iter()
    .map(|id| al_ir::AppInfo {
        id: (*id).into(),
        name: (*id).into(),
        publisher: "Repro".into(),
        version: "1.0.0.0".into(),
        ..Default::default()
    })
    .collect();
    for o in &mut program.objects {
        o.app = u32::from(o.name == "Later");
    }
    let mut b = Built::new(l);
    b.session.set_apps_not_installed(Some([1].into()));
    b.session.set_installing_app(Some(0));
    let why = refusal(b.run_in("C", "Seen"));
    assert!(
        why.contains("platform table 'AllObj' of this build declares no field 60"),
        "{why}"
    );
}

// HIGH 4: a delete of a set reads "App ID" of the permission rows to tell whether they name it.
#[test]
fn a_set_delete_without_the_app_id_of_its_permissions_is_refused() {
    let src = r#"
table 2000000165 "Tenant Permission Set"
{
    fields
    {
        field(1; "App ID"; Guid) { }
        field(2; "Role ID"; Code[20]) { }
    }
    keys { key(PK; "App ID", "Role ID") { } }
}
table 2000000166 "Tenant Permission"
{
    fields
    {
        field(2; "Role ID"; Code[20]) { }
    }
    keys { key(PK; "Role ID") { } }
}
codeunit 50100 C
{
    procedure Remove()
    var
        P: Record "Tenant Permission";
        S: Record "Tenant Permission Set";
    begin
        P."Role ID" := 'X';
        P.Insert();
        S."Role ID" := 'X';
        S.Insert();
        S.Delete();
    end;
}
"#;
    let why = refusal(run_in(src, "C", "Remove"));
    assert!(
        why.contains("platform table 'Tenant Permission' of this build declares no field 1"),
        "{why}"
    );
}

// HIGH 5: "Number of Calls" is found through the subscriber's codeunit and function; without the function column a
// read after a call refuses instead of reading the blank 0.
#[test]
fn number_of_calls_without_the_subscriber_function_is_refused() {
    let src = r#"
table 2000000140 "Event Subscription"
{
    fields
    {
        field(1; "Subscriber Codeunit ID"; Integer) { }
        field(8; "Number of Calls"; Integer) { }
    }
    keys { key(PK; "Subscriber Codeunit ID") { } }
}
codeunit 50101 Sub
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::C, 'OnRaise', '', false, false)]
    local procedure Handle()
    begin
    end;
}
codeunit 50100 C
{
    procedure Calls(): Integer
    var
        E: Record "Event Subscription";
    begin
        OnRaise();
        E.Get(50101);
        exit(E."Number of Calls");
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise()
    begin
    end;
}
"#;
    let why = refusal(run_in(src, "C", "Calls"));
    assert!(
        why.contains("platform table 'Event Subscription' of this build declares no field 2"),
        "{why}"
    );
}

// RelationFieldNo 0 of a relation without a field is told from "no relation" by RelationTableNo.
#[test]
fn relation_field_no_without_relation_table_no_is_refused() {
    let src = r#"
table 2000000041 Field
{
    fields
    {
        field(1; TableNo; Integer) { }
        field(2; "No."; Integer) { }
        field(22; RelationFieldNo; Integer) { }
    }
    keys { key(PK; TableNo, "No.") { } }
}
table 50100 Target
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
table 50101 Source
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Ref; Integer) { TableRelation = Target; }
    }
    keys { key(PK; Id) { } }
}
codeunit 50100 C
{
    procedure Related(): Integer
    var
        F: Record Field;
    begin
        F.Get(50101, 2);
        exit(F.RelationFieldNo);
    end;
}
"#;
    let why = refusal(run_in(src, "C", "Related"));
    assert!(
        why.contains("platform table 'Field' of this build declares no field 21"),
        "{why}"
    );
}
