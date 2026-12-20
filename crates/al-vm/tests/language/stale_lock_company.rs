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
table 69744 "SLC Rel" { fields { field(1; "No."; Integer) { } field(2; RowNo; Integer) { TableRelation = "SLC Row"; } } keys { key(PK; "No.") { Clustered = true; } } }
query 69745 "SLC Rows" { elements { dataitem(Row; "SLC Row") { column(No; "No.") { } } } }
table 2000000006 Company { DataPerCompany = false; fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } field(8005; "Business Profile Id"; Text[250]) { } } keys { key(PK; Name) { } } }
codeunit 69741 C
{
    procedure Answer(Steps: Text; Write: Text): Text
    var Stale: Record "SLC Row"; Any: Record "SLC Row"; InOther: Record "SLC Row"; InThird: Record "SLC Row"; Side: Record "SLC Side"; SideInOther: Record "SLC Side"; Rel: Record "SLC Rel"; Company: Record Company; Rows: Query "SLC Rows"; RR: RecordRef; Sys: RecordRef; Iso: RecordRef; CR: RecordRef; Part: Record "SLC Row"; Step: Text; N: Integer;
    begin
        // Without named companies the test makes them; with them (`run_named`) they are there already.
        Company.Name := 'SLC B';
        if Company.Insert() then;
        Company.Name := 'SLC C';
        if Company.Insert() then;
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
        if Steps.StartsWith('partialget') then begin Part.SetLoadFields("No."); Part.Get(1); end;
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
                'getref': begin Sys.Open(Database::"SLC Row"); Sys.Get(Any.RecordId()); end;
                'getsysid': Any.GetBySystemId(Any.SystemId);
                'getsysidref': begin Sys.Open(Database::"SLC Row"); Sys.GetBySystemId(Any.SystemId); end;
                'getsysidrefmiss': begin Sys.Open(Database::"SLC Row"); if Sys.GetBySystemId(CreateGuid()) then; end;
                'companyread': begin Company.SetRange(Name, 'SLC B'); Company.FindFirst(); end;
                'companyreadcells': begin Company.SetFilter(Name, '<>%1', CompanyName()); Company.FindFirst(); end;
                'companyreadmarked': begin Company.SetFilter(Name, '<>%1', CompanyName()); Company.MarkedOnly(true); if Company.FindFirst() then; end;
                'companyreadref': begin CR.Open(Database::Company); CR.Field(1).SetRange('SLC B'); CR.FindFirst(); end;
                'companyget': Company.Get('SLC B');
                'companycount': N := Company.Count();
                'companyisempty': begin Company.SetRange(Name, 'SLC B'); if Company.IsEmpty() then; end;
                'partialgetrow': begin Part.SetLoadFields("No."); Part.Get(1); end;
                'loadbody': if Part.Body = '' then;
                'loadfields': Part.LoadFields(Body);
                'query': begin Rows.Open(); while Rows.Read() do; Rows.Close(); end;
                'validaterel': begin Rel."No." := 1; Rel.Validate(RowNo, 1); end;
                'lockotherthird': begin InThird.ChangeCompany('SLC C'); InThird.LockTable(); end;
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
    var Stale: Record "SLC Row"; Any: Record "SLC Row"; Own: Record "SLC Row"; Third: Record "SLC Row"; SideInB: Record "SLC Side"; Company: Record Company; RR: RecordRef;
    begin
        Company.Name := 'SLC B';
        Company.Insert();
        Company.Name := 'SLC C';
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
            'lockthird': begin Third.ChangeCompany('SLC C'); Third.LockTable(); end;
            'lockref': begin RR.Open(Database::"SLC Row"); RR.LockTable(); end;
            'lockrefthird': begin RR.Open(Database::"SLC Row", false, 'SLC C'); RR.LockTable(); end;
            'locksidethenref': begin SideInB.ChangeCompany('SLC B'); SideInB.LockTable(); RR.Open(Database::"SLC Row"); RR.LockTable(); end;
            'lockrefthenget': begin RR.Open(Database::"SLC Row"); RR.LockTable(); Any.Get(1); end;
            'companyreadthenref': begin Company.SetRange(Name, 'SLC B'); Company.FindFirst(); RR.Open(Database::"SLC Row"); RR.LockTable(); end;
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

    procedure AfterRollback(Read: Text): Text
    var Stale: Record "SLC Row"; Any: Record "SLC Row"; Sys: RecordRef;
    begin
        Stale."No." := 1;
        Stale.Insert();
        Any.Get(1);
        Any.Body := 'other';
        Any.Modify();
        Commit();
        asserterror Error('x');
        case Read of
            'getsysidref': begin Sys.Open(Database::"SLC Row"); Sys.GetBySystemId(Any.SystemId); end;
            'getsysid': Any.GetBySystemId(Any.SystemId);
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
        // A GetBySystemId, through a RecordRef (hit and miss) or a Record, before or after the lock; a RecordRef.Get of the row
        // where F3 has a Record.Get (review of PR 10874, round 4, HIGH 1 and HIGH 2).
        ("lockrefother getsysidref", "modify", refused),
        ("getsysidref lockrefother", "modify", refused),
        ("lockrefother getsysidrefmiss", "modify", refused),
        ("lockrefother getsysid", "modify", refused),
        ("lockrefother getref", "modify", refused),
        // A read no record method makes: a Query, a TableRelation check (review of PR 10898, round 4, HIGH 1). A read of the
        // Company table after the last lock: the cells read it before a lock only.
        ("lockrefother query", "modify", refused),
        ("lockrefother validaterel", "modify", refused),
        ("lockrefother companyread", "modify", refused),
        // A read of the Company table before another lock than the one in another company: the cells read it in the step of
        // that lock, directly before it (corpus PR 2325, FailedInsertEdgeShapes.al `lockother`, `reflockother`).
        ("companyread lockside lockrefother", "modify", refused),
        // Locks of the table in two other companies.
        ("lockrefother lockotherthird", "modify", refused),
        // A load of a partial record's missing fields reads the row: by a field read or by LoadFields, after a partial Get
        // before the Commit (F1) or after the lock (F3) (review of PR 10874, round 5, HIGH 1).
        ("partialget lockrefother loadbody", "modify", refused),
        ("partialget lockrefother loadfields", "modify", refused),
        ("lockrefother partialgetrow loadbody", "modify", refused),
        // A read of the Company table other than the cells' one filtered FindFirst: a Get, a Count, an IsEmpty, two reads
        // (review of PR 10874, round 5, HIGH 2). An unfiltered read is refused here before the rule (the companies are not
        // named); the neighbor app, which names them, has it.
        ("companyget lockrefother", "modify", refused),
        ("companycount lockrefother", "modify", refused),
        ("companyisempty lockrefother", "modify", refused),
        ("companyread companyread lockrefother", "modify", refused),
        // The cells read the Company table with a Record's FindFirst and the filter `Name <> CompanyName()` that finds a row
        // (FailedInsertEdgeShapes.al:3211-3218 `OtherCompany`); only a run that names its companies serves that filter, so the
        // neighbor app has the served read. Here a Record's FindFirst with another filter, and a RecordRef's, keep main's
        // refusal (review of PR 10874, round 6, HIGH 1).
        ("companyread lockrefother", "modify", refused),
        ("companyread lockrefother get", "modify", refused),
        ("companyreadref lockrefother", "modify", refused),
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

/// The cells have two companies, the session's and one other (FailedInsertEdgeShapes.al:3211-3218 `OtherCompany`;
/// StaleWriteRecordRefLock.al:1041): a lock of the table in a third company, or in two other companies, keeps main's answer, where a
/// Record lock in any company is contact and a RecordRef lock is refused (review of PR 10874, round 4, HIGH 3).
#[test]
fn a_lock_in_a_third_company_keeps_mains_answer() {
    for (lock, expected) in [
        ("lockthird", "written"),
        ("lockrefthird", "after a lock other than LockTable"),
        ("lockref", "raised"),
    ] {
        let got = run("BufferOfOtherCompany", &[lock]);
        assert!(got.contains(expected), "{lock}: {got}");
    }
    let wrong = wrong(&[("lockother lockotherthird", "modify", "written")]);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// For a buffer of another company one chain beside a RecordRef lock is measured: the RecordRef lock of the table in the
/// session's company alone (corpus PR 2335, StaleWriteRecordRefLock.al:1041
/// `OtherCompanyBuffer_ModifyFalse_SessionCompany_RecordRefLock`). The F chains have the buffer in the session's company
/// (FailedInsertEdgeShapes.al:3066): mirrored, they keep main's refusal (review of PR 10898, round 4, HIGH 2).
#[test]
fn a_recordref_chain_for_a_buffer_of_another_company_is_served_only_as_measured() {
    for (lock, expected) in [
        ("lockref", "raised"),
        ("locksidethenref", "after a lock other than LockTable"),
        ("lockrefthenget", "after a lock other than LockTable"),
        // A read of the Company table: the cell for this buffer reads nothing (review of PR 10874, round 5, HIGH 2).
        ("companyreadthenref", "after a lock other than LockTable"),
    ] {
        let got = run("BufferOfOtherCompany", &[lock]);
        assert!(got.contains(expected), "{lock}: {got}");
    }
}

/// After an asserterror's rollback the rule reads the reads main's rollback rule saw (corpus:"REC StaleMx Ops"/Step Rollback):
/// a Record.GetBySystemId is one, a RecordRef.GetBySystemId is not, and main raised DB:RecordChanged for it.
#[test]
fn a_getbysystemid_after_a_rollback_keeps_mains_answer() {
    for (read, expected) in [
        ("", "raised"),
        ("getsysidref", "raised"),
        ("getsysid", "after a rollback"),
    ] {
        let got = run("AfterRollback", &[read]);
        assert!(got.contains(expected), "{read}: {got}");
    }
}

/// The company of the record decides, not the one of the session (corpus PR 2325, P1 to P3).
#[test]
fn a_lock_in_the_company_of_the_buffer_is_contact() {
    for (lock, expected) in [("", "raised"), ("lock", "raised"), ("lockother", "written")] {
        assert_eq!(run("BufferOfOtherCompany", &[lock]), expected, "{lock}");
    }
}

/// In company SLC A of the named companies SLC A, SLC B and SLC C (`--companies`), where the cells' `Name <> CompanyName()`
/// read of the Company table is served (corpus PR 2325, FailedInsertEdgeShapes.al:3211-3218 `OtherCompany`).
fn run_named(steps: &str) -> String {
    let lowered = al_testkit::compile(SRC);
    let engine = al_vm::Engine::new(lowered.program.clone(), al_testkit::blocked(&lowered));
    let host = al_host::Host::default()
        .in_company("SLC A")
        .with_companies(al_host::Companies::parse("SLC A,SLC B,SLC C").expect("a company list"));
    let mut b = Built {
        session: al_vm::Session::with_host(engine, host),
        lowered,
    };
    let (oi, ri) = b.routine_in("C", "Answer");
    match b.call(oi, ri, vec![Value::Text(steps.into()), Value::Text("modify".into())]) {
        Ok((v, _)) => al_testkit::text(Ok(v)),
        Err(s) => format!("{s:?}"),
    }
}

#[test]
fn a_marked_only_company_read_is_not_the_cells_read() {
    // The cells' read, served as measured.
    assert_eq!(run_named("companyreadcells lockrefother"), "raised");
    // With MarkedOnly and no marks the same filter finds no row: no cell has it, so main's refusal stays (review of PR
    // 10874, round 7, LOW 1).
    let marked = run_named("companyreadmarked lockrefother");
    assert!(marked.starts_with("Unsupported"), "{marked}");
}
