//! A session whose test lowered its permissions keeps denying Execute on a plain report while another session is built on the
//! same thread: the instance stamp (`Born`) is a thread-local, and building a session never changes it. Main's behavior; a
//! plain report Run under a set without Execute raises the denial (corpus:"LT Y24 Perm Execute"/tdonly_report_run).

use al_testkit::{AppSource, Built};

const SRC: &str = r#"
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 50120 "PS Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 50120 "PS Set" { Assignable = true; Permissions = tabledata "PS Row" = RIMD; }

report 50120 "PS Plain"
{
    UseRequestPage = false;
    dataset { dataitem(Row; "PS Row") { column(Id; Id) { } } }
}

codeunit 50120 "PS Probe"
{
    procedure Lower()
    var
        H: DotNet PermissionTestHelper;
    begin
        H := H.PermissionTestHelper();
        H.AddEffectivePermissionSet('PS SET');
    end;

    procedure RunPlain()
    begin
        Report.Run(Report::"PS Plain");
    end;
}
"#;

fn built() -> Built {
    let app = AppSource {
        id: "main".into(),
        name: "Main".into(),
        dependencies: vec![],
        files: vec![("m.al".into(), SRC.into())],
    };
    Built::new(al_testkit::compile_apps(vec![app]))
}

#[test]
fn a_restricted_session_keeps_denying_a_plain_report_run_while_another_session_is_built() {
    let mut first = built();
    first.run_in("PS Probe", "Lower").expect("lowers");
    let _second = built();
    let msg = al_testkit::error_message(first.run_in("PS Probe", "RunPlain"));
    assert!(
        msg.starts_with("Sorry, the current permissions prevented the action. (Report 50120 PS Plain Execute"),
        "{msg}"
    );
}

fn denies(b: &mut Built) {
    let msg = al_testkit::error_message(b.run_in("PS Probe", "RunPlain"));
    assert!(
        msg.starts_with("Sorry, the current permissions prevented the action. (Report 50120 PS Plain Execute"),
        "{msg}"
    );
}

/// Two restricted sessions on one thread: the one that ends takes nothing from the other.
#[test]
fn a_restricted_session_keeps_denying_when_another_restricted_session_ends() {
    let mut a = built();
    a.run_in("PS Probe", "Lower").expect("lowers");
    let mut b = built();
    b.run_in("PS Probe", "Lower").expect("lowers");
    drop(b);
    denies(&mut a);
}

#[test]
fn a_restricted_session_keeps_denying_when_the_session_built_before_it_ends() {
    let mut a = built();
    a.run_in("PS Probe", "Lower").expect("lowers");
    let mut b = built();
    b.run_in("PS Probe", "Lower").expect("lowers");
    drop(a);
    denies(&mut b);
}
