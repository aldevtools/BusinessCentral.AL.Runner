//! Which LockTable lets a write through a stale own-write buffer pass (al-vm `records/stale_rule.rs` step 4): one in the record's
//! own company, not one in another company. Corpus PR 2293 (open), "REC Stale Lock Company" Q1 and Q2, and corpus PR 2313 (open),
//! "REC Stale Lock Company Beside" C1 to Q8; assumption `stale-buffer-lock-other-company`. The corpus run has one company, so the
//! cases run here.

use al_builtins::value::Value;
use al_testkit::Built;

const SRC: &str = r#"
table 69740 "SLC Row" { fields { field(1; "No."; Integer) { } field(2; Body; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 69742 "SLC Side" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 69743 "SLC Trig" { fields { field(1; "No."; Integer) { } field(2; Body; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } trigger OnModify() begin end; }
table 2000000006 Company { DataPerCompany = false; fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } field(8005; "Business Profile Id"; Text[250]) { } } keys { key(PK; Name) { } } }
codeunit 69741 C
{
    procedure Answer(Steps: Text; Write: Text): Text
    var Stale: Record "SLC Row"; Any: Record "SLC Row"; InOther: Record "SLC Row"; Side: Record "SLC Side"; SideInOther: Record "SLC Side"; Company: Record Company; RR: RecordRef; Step: Text; N: Integer;
    begin
        Company.Name := 'SLC B';
        Company.Insert();
        Side."No." := 1;
        Side.Insert();
        Any."No." := 2;
        Any.Insert();
        Stale."No." := 1;
        Stale.Insert();
        if Steps.StartsWith('ownmodify') then begin
            Stale.Body := 'own';
            Stale.Modify();
        end;
        if Steps.StartsWith('twocommits') then
            Commit();
        Any.Get(1);
        Any.Body := 'other';
        Any.Modify();
        Commit();
        foreach Step in Steps.Split(' ') do
            case Step of
                'lock': Any.LockTable();
                'lockother': begin InOther.ChangeCompany('SLC B'); InOther.LockTable(); end;
                'get': Any.Get(1);
                'getupdlock': begin Any.ReadIsolation := IsolationLevel::UpdLock; Any.Get(1); end;
                'getrow2': Any.Get(2);
                'getmiss': if Any.Get(9) then;
                'getinother': if InOther.Get(1) then;
                'getside': Side.Get(1);
                'getref': begin RR.Open(Database::"SLC Row"); RR.Get(Any.RecordId()); end;
                'find': begin Any.SetRange("No.", 1); Any.FindFirst(); end;
                'count': N := Any.Count();
                'side': begin Side."No." := 2; Side.Insert(false); end;
                'sidetrue': begin Side."No." := 3; Side.Insert(true); end;
                'sidedelete': Side.Delete();
                'sideinother': begin SideInOther.ChangeCompany('SLC B'); SideInOther."No." := 2; SideInOther.Insert(false); end;
                'rowinother': begin InOther."No." := 5; InOther.Insert(false); end;
                'lockside': Side.LockTable();
                'locksideother': begin SideInOther.ChangeCompany('SLC B'); SideInOther.LockTable(); end;
                'lockrefother': begin RR.Open(Database::"SLC Row", false, 'SLC B'); RR.LockTable(); end;
                'locksideref': begin RR.Open(Database::"SLC Side"); RR.LockTable(); end;
                'write': begin Any.Get(2); Any.Body := 'new'; Any.Modify(); end;
            end;
        Stale.Body := 'stale';
        asserterror begin
            case Write of
                'modify': Stale.Modify(false);
                'modifytrue': Stale.Modify(true);
                'delete': Stale.Delete(false);
                'deletetrue': Stale.Delete(true);
            end;
            Error('written');
        end;
        if GetLastErrorCode() = 'DB:RecordChanged' then
            exit('raised');
        exit(GetLastErrorText());
    end;

    procedure WithTrigger(): Text
    var Stale: Record "SLC Trig"; Any: Record "SLC Trig"; InOther: Record "SLC Trig"; Company: Record Company;
    begin
        Company.Name := 'SLC B';
        Company.Insert();
        Stale."No." := 1;
        Stale.Insert();
        Any.Get(1);
        Any.Body := 'other';
        Any.Modify();
        Commit();
        InOther.ChangeCompany('SLC B');
        InOther.LockTable();
        Stale.Body := 'stale';
        asserterror Stale.Modify(true);
        exit(GetLastErrorCode());
    end;
}
"#;

fn run(routine: &str, args: &[&str]) -> String {
    let mut b = Built::from_source(SRC);
    let (oi, ri) = b.routine_in("C", routine);
    let args = args.iter().map(|a| Value::Text((*a).into())).collect();
    match b.call(oi, ri, args) {
        Ok((v, _)) => al_testkit::text(Ok(v)),
        Err(s) => format!("{s:?}"),
    }
}

fn wrong(cases: &[(&str, &str, &str)]) -> Vec<String> {
    cases
        .iter()
        .map(|(steps, write, expected)| (steps, write, expected, run("Answer", &[steps, write])))
        .filter(|(_, _, expected, got)| !got.contains(**expected))
        .map(|(steps, write, _, got)| format!("{steps}, {write}: {got}"))
        .collect()
}

#[test]
fn a_lock_in_another_company_counts_as_none_where_a_cell_has_it() {
    let wrong = wrong(&[
        // Corpus PR 2293 Q1 and Q2; corpus PR 2313 C1, C2 and Q2.
        ("", "modify", "raised"),
        ("lock", "modify", "written"),
        ("lockother", "modify", "raised"),
        // Corpus PR 2313 Q3 to Q8.
        ("lockother get", "modify", "raised"),
        ("lockother side", "modify", "raised"),
        ("lockother lockside", "modify", "raised"),
        ("lockother get get", "modify", "raised"),
        ("lockother", "modifytrue", "raised"),
        ("lockother", "delete", "raised"),
        ("lockother get side lockside", "modify", "raised"),
        // A lock or a write of the table in the own company decides, as without the other lock.
        ("lock get", "modify", "written"),
        ("lockother lock", "modify", "written"),
        ("lockother write", "modify", "written"),
    ]);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

#[test]
fn a_shape_without_a_cell_beside_a_lock_in_another_company_is_refused() {
    const READ: &str = "in another company, beside a read";
    const WRITE: &str = "in another company, beside a write";
    const LOCK: &str = "in another company, beside a LockTable";
    const FINAL: &str = "in another company, by a write";
    const REF: &str = "in another company, beside a LockTable through a RecordRef";
    const FIRST: &str = "in another company, that came after";
    const BUFFER: &str = "in another company, with a buffer";
    let wrong = wrong(&[
        // Reads other than a Get of the row after the lock.
        ("get lockother", "modify", READ),
        ("lockother getrow2", "modify", READ),
        ("lockother getmiss", "modify", READ),
        ("lockother getinother", "modify", READ),
        ("lockother getside", "modify", READ),
        ("lockother getref", "modify", READ),
        ("lockother find", "modify", READ),
        ("lockother count", "modify", READ),
        ("lockother get find", "modify", READ),
        ("lockother get getrow2", "modify", READ),
        ("lockother get getrow2 get", "modify", READ),
        ("lockother getupdlock", "modify", "not pinned"),
        // Writes other than an Insert(false) into another table of the own company.
        ("lockother sidetrue", "modify", WRITE),
        ("lockother sidedelete", "modify", WRITE),
        ("lockother sideinother", "modify", WRITE),
        ("lockother rowinother", "modify", WRITE),
        ("lockother locksideother", "modify", LOCK),
        // A lock through a RecordRef: the first of the transaction, a second one of the table, and one of the other table.
        ("lockrefother", "modify", "after a lock other than LockTable"),
        ("lockother lockrefother", "modify", REF),
        ("lockother locksideref", "modify", REF),
        // The lock in the other company comes first in every cell.
        ("side lockother", "modify", FIRST),
        ("lockside lockother", "modify", FIRST),
        // The steps of Q3 to Q5 are measured before a Modify(false) only, and Delete(true) not at all.
        ("lockother", "deletetrue", FINAL),
        ("lockother get", "modifytrue", FINAL),
        ("lockother side", "delete", FINAL),
        ("lockother lockside", "delete", FINAL),
        // The cells' buffer comes from an Insert one Commit back.
        ("ownmodify lockother", "modify", BUFFER),
        ("twocommits lockother", "modify", BUFFER),
    ]);
    assert!(wrong.is_empty(), "{wrong:#?}");
    let trigger = run("WithTrigger", &[]);
    assert!(trigger.contains(FINAL), "{trigger}");
}
