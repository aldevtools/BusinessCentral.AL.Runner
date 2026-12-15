//! Which LockTable lets a Modify through a stale own-write buffer pass (al-vm `records/stale_rule.rs` step 4): one in the record's
//! own company, not one in another company. Corpus PR 2293 (open), "REC Stale Lock Company" Q1 and Q2; assumption
//! `stale-buffer-lock-other-company`. The corpus run has one company, so the cases run here.

use al_builtins::value::Value;
use al_testkit::Built;

const SRC: &str = r#"
table 69740 "SLC Row" { fields { field(1; "No."; Integer) { } field(2; Body; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 2000000006 Company { DataPerCompany = false; fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } field(8005; "Business Profile Id"; Text[250]) { } } keys { key(PK; Name) { } } }
codeunit 69741 C
{
    procedure Answer(Steps: Text): Text
    var Stale: Record "SLC Row"; Any: Record "SLC Row"; InOther: Record "SLC Row"; Company: Record Company; Step: Text;
    begin
        Company.Name := 'SLC B';
        Company.Insert();
        Any."No." := 2;
        Any.Insert();
        Stale."No." := 1;
        Stale.Insert();
        Any.Get(1);
        Any.Body := 'other';
        Any.Modify();
        Commit();
        foreach Step in Steps.Split(' ') do
            case Step of
                'lock': Any.LockTable();
                'lockother': begin InOther.ChangeCompany('SLC B'); InOther.LockTable(); end;
                'get': Any.Get(1);
                'other': Company.Modify();
                'write': begin Any.Get(2); Any.Body := 'new'; Any.Modify(); end;
            end;
        Stale.Body := 'stale';
        asserterror begin
            Stale.Modify(false);
            Error('written');
        end;
        if GetLastErrorCode() = 'DB:RecordChanged' then
            exit('raised');
        exit(GetLastErrorText());
    end;
}
"#;

#[test]
fn only_a_lock_in_the_records_company_lets_a_stale_own_write_pass() {
    for (steps, expected) in [
        // Q1 and Q2.
        ("", "raised"),
        ("lockother", "raised"),
        ("lock", "written"),
        ("lock get", "written"),
        ("lockother lock", "written"),
        ("lockother write", "written"),
        // No cell measures these.
        ("lockother get", "in another company, beside another"),
        ("lockother other", "in another company, beside another"),
    ] {
        let mut b = Built::from_source(SRC);
        let (oi, ri) = b.routine_in("C", "Answer");
        let got = match b.call(oi, ri, vec![Value::Text(steps.into())]) {
            Ok((v, _)) => al_testkit::text(Ok(v)),
            Err(s) => format!("{s:?}"),
        };
        assert!(got.contains(expected), "{steps}: {got}");
    }
}
