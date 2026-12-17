//! Which LockTable lets a write through a stale own-write buffer pass (al-vm `records/stale_rule.rs` step 4): one in the record's
//! own company, not one in another company. Corpus PR 2293 (open), "REC Stale Lock Company" Q1 and Q2, and corpus PR 2313 (open),
//! "REC Stale Lock Company Beside" C1 to Q8, and corpus PR 2325 (open), "REC FailEd Stale Lock Tests"; assumption `stale-buffer-lock-other-company`. The corpus run has one company, so the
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
    var Stale: Record "SLC Row"; Any: Record "SLC Row"; InOther: Record "SLC Row"; Side: Record "SLC Side"; SideInOther: Record "SLC Side"; Company: Record Company; RR: RecordRef; Iso: RecordRef; Step: Text; N: Integer;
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
        if Steps.StartsWith('getbuffer') then
            Stale.Get(1);
        if Steps.StartsWith('findfirstbuffer') then begin Stale.SetRange("No.", 1); Stale.FindFirst(); end;
        if Steps.StartsWith('findsetbuffer') then begin Stale.SetRange("No.", 1); Stale.FindSet(); end;
        if Steps.StartsWith('findeqbuffer') then begin Stale."No." := 1; Stale.Find('='); end;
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
                'rowinother': begin InOther.ChangeCompany('SLC B'); InOther."No." := 5; InOther.Insert(false); end;
                'lockside': Side.LockTable();
                'locksideother': begin SideInOther.ChangeCompany('SLC B'); SideInOther.LockTable(); end;
                'refupdlock': begin Iso.Open(Database::"SLC Row"); Iso.ReadIsolation := IsolationLevel::UpdLock; if Iso.FindFirst() then; end;
                'lockref': begin RR.Open(Database::"SLC Row"); RR.LockTable(); end;
                'lockrefother': begin if RR.Number() <> 0 then RR.Close(); RR.Open(Database::"SLC Row", false, 'SLC B'); RR.LockTable(); end;
                'locksideref': begin if RR.Number() <> 0 then RR.Close(); RR.Open(Database::"SLC Side"); RR.LockTable(); end;
                'locksiderefother': begin if RR.Number() <> 0 then RR.Close(); RR.Open(Database::"SLC Side", false, 'SLC B'); RR.LockTable(); end;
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

    procedure BufferOfOtherCompany(Lock: Text): Text
    var Stale: Record "SLC Row"; Any: Record "SLC Row"; Own: Record "SLC Row"; Company: Record Company;
    begin
        Company.Name := 'SLC B';
        Company.Insert();
        Stale.ChangeCompany('SLC B');
        Any.ChangeCompany('SLC B');
        Stale."No." := 1;
        Stale.Insert();
        Any.Get(1);
        Any.Body := 'other';
        Any.Modify();
        Commit();
        case Lock of
            'lock': Own.LockTable();
            'lockother': Any.LockTable();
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
fn a_lock_in_another_company_is_no_contact() {
    let wrong = wrong(&[
        // Corpus PR 2293 Q1 and Q2; corpus PR 2313 C1 to Q8.
        ("", "modify", "raised"),
        ("lock", "modify", "written"),
        ("lockother", "modify", "raised"),
        ("lockother get", "modify", "raised"),
        ("lockother side", "modify", "raised"),
        ("lockother lockside", "modify", "raised"),
        ("lockother get get", "modify", "raised"),
        ("lockother", "modifytrue", "raised"),
        ("lockother", "delete", "raised"),
        ("lockother get side lockside", "modify", "raised"),
        // Corpus PR 2325: two Commits (K1), the reads (R1 to R7) and the writes after such steps (W1 to W11).
        ("twocommits lockother", "modify", "raised"),
        ("lockother find", "modify", "raised"),
        ("lockother count", "modify", "raised"),
        ("lockother getmiss", "modify", "raised"),
        ("lockother getrow2", "modify", "raised"),
        ("lockother getside", "modify", "raised"),
        ("lockother", "deletetrue", "raised"),
        ("lockother get", "modifytrue", "raised"),
        ("lockother side", "delete", "raised"),
        ("lockother lockside", "deletetrue", "raised"),
        ("lock", "deletetrue", "written"),
        // The lock is not the first step (O1 to O4, O7, O8), or the own company's table is written beside it (O6).
        ("get lockother", "modify", "raised"),
        ("count lockother", "modify", "raised"),
        ("side lockother", "modify", "raised"),
        ("lockside lockother", "modify", "raised"),
        ("lock lockother", "modify", "written"),
        ("lockother lock", "modify", "written"),
        ("write lockother", "modify", "written"),
        ("lockother write", "modify", "written"),
        // Through a RecordRef (F1 to F3); a write in the other company (X1, X3); a buffer from a Modify or a Get (M, G).
        ("lockrefother", "modify", "raised"),
        ("lockside lockrefother", "modify", "raised"),
        ("lockrefother get", "modify", "raised"),
        // And a RecordRef lock of another table beside it (F4 to F6).
        ("lockother locksideref", "modify", "raised"),
        ("locksideref lockother", "modify", "raised"),
        ("locksideref lockrefother", "modify", "raised"),
        ("rowinother", "modify", "raised"),
        ("lockother rowinother", "modify", "raised"),
        ("ownmodify lockother", "modify", "raised"),
        ("ownmodify lockother get", "modify", "raised"),
        ("getbuffer lockother", "modify", "raised"),
        ("getbuffer lockother get", "modify", "raised"),
        ("getbuffer lock", "modify", "written"),
        // By the rule: the other table there, and a Delete and an Insert(true) of the other table here.
        ("lockother locksideother", "modify", "raised"),
        ("lockother sideinother", "modify", "raised"),
        ("lockother sidedelete", "modify", "raised"),
        ("lockother sidetrue", "modify", "raised"),
    ]);
    assert!(wrong.is_empty(), "{wrong:#?}");
    assert_eq!(run("WithTrigger", &[]), "DB:RecordChanged");
}

#[test]
fn a_shape_without_a_cell_beside_a_lock_in_another_company_is_refused() {
    let wrong = wrong(&[
        ("locksideref", "modify", "after a lock other than LockTable"),
        ("locksideref lock", "modify", "after a lock other than LockTable"),
        ("lockref", "modify", "after a lock other than LockTable"),
        ("lockother getupdlock", "modify", "not pinned"),
        // A locking ReadIsolation and the RecordRef's lock, in both orders, through a Record and a RecordRef.
        ("getupdlock lockrefother", "modify", "not pinned"),
        ("lockrefother getupdlock", "modify", "not pinned"),
        ("refupdlock lockrefother", "modify", "not pinned"),
        ("lockrefother refupdlock", "modify", "not pinned"),
        // The RecordRef lock beside a lock of the table or a write of another row in the own company: F1 to F3 have neither
        // (review of PR 10874, round 1, HIGH 1).
        ("lock lockrefother", "modify", "after a lock other than LockTable"),
        ("lockrefother lock", "modify", "after a lock other than LockTable"),
        ("write lockrefother", "modify", "after a lock other than LockTable"),
        ("lockrefother write", "modify", "after a lock other than LockTable"),
        // A RecordRef lock of another table after the RecordRef lock of the table (F6 has the other order), or in the other
        // company (review of PR 10874, round 1, MED 1).
        (
            "lockrefother locksideref",
            "modify",
            "after a lock other than LockTable",
        ),
        (
            "locksiderefother lockrefother",
            "modify",
            "after a lock other than LockTable",
        ),
        (
            "lockother locksiderefother",
            "modify",
            "after a lock other than LockTable",
        ),
    ]);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// A RecordRef lock of the table in another company beside a step no F cell of corpus PR 2325 has keeps main's refusal: the
/// Record cells Q3 to Q8, K1, W1 and W-Delete through a RecordRef wait for corpus PR 2335 (review of PR 10874, round 3, HIGH 1).
/// F3 (`lockrefother get`) is measured and stays served.
#[test]
fn a_recordref_lock_beside_a_step_no_cell_has_keeps_mains_refusal() {
    let refused = "after a lock other than LockTable";
    let wrong = wrong(&[
        ("lockrefother get get", "modify", refused),
        ("lockrefother getrow2", "modify", refused),
        ("lockrefother find", "modify", refused),
        ("lockrefother count", "modify", refused),
        ("lockrefother side", "modify", refused),
        ("lockrefother lockside", "modify", refused),
        ("lockrefother get side lockside", "modify", refused),
        ("twocommits lockrefother", "modify", refused),
        ("lockrefother", "modifytrue", refused),
        ("lockrefother", "delete", refused),
        ("get lockrefother", "modify", refused),
        ("side lockrefother", "modify", refused),
        ("ownmodify lockrefother", "modify", refused),
        ("getbuffer lockrefother", "modify", refused),
    ]);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// A buffer a find loaded from the row written in the open transaction has no cell beside a lock in another company (the
/// cells read it by Get, G3 and G4): it keeps main's answer, where any LockTable of the table is contact (review of PR
/// 10874, round 1, HIGH 2).
#[test]
fn a_buffer_from_a_find_keeps_mains_answer_beside_a_lock_in_another_company() {
    let wrong = wrong(&[
        ("findfirstbuffer lockother", "modify", "written"),
        ("findsetbuffer lockother", "modify", "written"),
        ("findeqbuffer lockother", "modify", "written"),
        ("getbuffer lockother", "modify", "raised"),
    ]);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// The company of the record decides, not the one of the session (corpus PR 2325, P1 to P3).
#[test]
fn a_lock_in_the_company_of_the_buffer_is_contact() {
    for (lock, expected) in [("", "raised"), ("lock", "raised"), ("lockother", "written")] {
        assert_eq!(run("BufferOfOtherCompany", &[lock]), expected, "{lock}");
    }
}
