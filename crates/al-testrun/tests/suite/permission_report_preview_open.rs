//! A TestPage open of a ReportPreview page in a session whose permissions a test lowered (assumption
//! report-preview-open-layout-format-error). BC's order between the permission abort and the ReportLayoutFormat error is not
//! measured (probe cell: corpus PR 1913 has no Execute-denied cell), so the open keeps main's result, the permission abort
//! (corpus:"LT Y24 Perm Execute" Y24_P20_ExecuteTableDataOnly tdonly_testpage_openview), on every version.

use super::permission_writes::run_main_on_target;
use al_testrun::Outcome;
use al_testrun::runtime::RunOptions;

const MAIN: &str = r#"
table 51580 "RPP Sub" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 51580 "RPP Preview"
{
    PageType = ReportPreview; SourceTable = "RPP Sub"; UsageCategory = None;
    layout { area(Content) { group(G) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}
permissionset 51580 "RPP TD" { Assignable = true; Permissions = tabledata "RPP Sub" = RIMD; }
codeunit 51580 "RPP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Mock: Codeunit "Permissions Mock";

    [Test]
    procedure DeniedExecuteKeepsThePermissionAbort()
    var
        P: TestPage "RPP Preview";
        T: Text;
        C: Text;
    begin
        Mock.Start();
        Mock.SetExactPermissionSet('RPP TD');
        asserterror P.OpenView();
        T := GetLastErrorText();
        C := GetLastErrorCode();
        Mock.ClearAssignments();
        ClearLastError();
        Mock.Stop();
        if (T <> 'Page RPP Preview has to close.') or (C <> 'FormAbort:Permission') then
            Error('got %1 / %2', T, C);
    end;
}
"#;

#[test]
fn a_denied_execute_keeps_the_permission_abort_on_every_version() {
    for bc in ["27.5", "28.5", "29.0"] {
        let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
        let rt = run_main_on_target(
            MAIN,
            super::permission_writes::BASE,
            &RunOptions::default(),
            Some(&target),
        );
        let r = rt
            .results()
            .iter()
            .find(|r| r.test == "DeniedExecuteKeepsThePermissionAbort")
            .unwrap();
        assert_eq!(r.outcome, Outcome::Pass, "{bc}");
    }
}
