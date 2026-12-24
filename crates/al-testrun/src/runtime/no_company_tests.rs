//! Record reads of per-database install code, which runs with no company chosen (`al-vm` `records::no_company`).
use super::tests::outcomes;
use super::*;

// Count of User Login with no company raises BC's text (assumption install-user-login-count-no-company, corpus pull request 2510).
// A record on a named company reads that company: IsEmpty, Count, FindFirst, Find('=')
// (corpus:"LT UL9 Install Read Tests"/InstallPerDatabase_UserLoginRows).
#[test]
fn a_user_login_read_in_the_per_database_part_looks_at_the_records_company() {
    let o = outcomes(
        "table 60900 Db { DataPerCompany = false; fields { field(1; K; Code[10]) { } field(2; Info; Text[250]) { } } }
            table 9008 \"User Login\" { fields { field(1; \"User SID\"; Guid) { } } }
            table 2000000006 Company { DataPerCompany = false;
                fields { field(1; Name; Text[30]) { } field(2; \"Evaluation Company\"; Boolean) { } field(3; \"Display Name\"; Text[250]) { } field(8000; Id; Guid) { } }
                keys { key(PK; Name) { } } }
            codeunit 60907 Inst { Subtype = Install;
                trigger OnInstallAppPerDatabase() var R: Record Db; C: Record Company; begin
                    C.Name := 'My Company'; C.Insert();
                    R.K := 'BLANK'; if TryBlankCount() then R.Info := 'ok' else R.Info := CopyStr(GetLastErrorText(), 1, 250); R.Insert();
                    R.K := 'NAMED'; if TryNamed() then R.Info := 'ok' else R.Info := CopyStr(GetLastErrorText(), 1, 250); R.Insert(); end;
                [TryFunction] local procedure TryBlankCount() var U: Record \"User Login\"; begin if U.Count() = 0 then; end;
                [TryFunction] local procedure TryNamed() var U: Record \"User Login\"; begin
                    U.ChangeCompany('My Company');
                    if not U.IsEmpty() then Error('isempty');
                    if U.Count() <> 0 then Error('count');
                    if U.FindFirst() then Error('findfirst');
                    if U.Find('=') then Error('find'); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure Text() var R: Record Db; begin
                    R.Get('BLANK'); if R.Info <> 'You must choose a company before you can access the \"User Login\" table.' then Error('blank: %1', R.Info);
                    R.Get('NAMED'); if R.Info <> 'ok' then Error('named: %1', R.Info); end; }",
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}
