//! A Modify after a failed Insert whose target row was sent in one insert batch with a later row (al-runner issue 10598). The cells
//! are measured by corpus PR 2275 (open; record/crud/FailedInsertTargetNotLast.al) and run through the assumption
//! `failed-insert-target-batched`. This file has what no cell has: the shapes that refuse, the neighbors that keep the rule of
//! `failed-insert-after-table-write`, and the boundaries of a test, a rollback and a company.
//!
//! A case is a sequence of steps, as in the corpus file: `S/1` inserts a row, S/1 is the source row and T/1 the target row.

use al_builtins::value::Value;
use al_testkit::Built;

const SRC: &str = r#"
table 69730 "FBT Row" { fields { field(1; Grp; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Body; Text[30]) { } } keys { key(PK; Grp, "Line No.") { Clustered = true; } } }
table 69731 "FBT Other" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { Clustered = true; } } }
table 2000000006 Company { DataPerCompany = false; fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } field(8005; "Business Profile Id"; Text[250]) { } } keys { key(PK; Name) { } } }
codeunit 69732 "FBT Commit" { trigger OnRun() begin end; }
codeunit 69733 C
{
    procedure Answer(Sequence: Text) Result: Text
    var Row: Record "FBT Row"; NewRow: Record "FBT Row"; Stored: Record "FBT Row"; Step: Text; Used: Boolean;
    begin
        foreach Step in Sequence.Split(' ') do
            if Step = 'used' then
                Used := true
            else
                RunStep(Step, Row, NewRow);
        asserterror begin
            if Used then begin
                if not NewRow.Modify(true) then
                    Error('not modified');
            end else
                NewRow.Modify(true);
            Stored.Get('T', 1);
            if Stored.Body <> NewRow.Body then
                Error('not stored');
            Error('written');
        end;
        Result := GetLastErrorText();
        if Result.StartsWith('The changes to the') then
            Result := 'long';
        Result += '|' + GetLastErrorCode();
    end;

    procedure InsertAndCommit()
    var Row: Record "FBT Row"; NewRow: Record "FBT Row"; Step: Text;
    begin
        foreach Step in 'S/1 T/1 T/2 commit'.Split(' ') do
            RunStep(Step, Row, NewRow);
    end;

    procedure AfterARollback(): Text
    begin
        Answer('S/1 T/1 T/2 findset insert transfer');
        exit(Answer('S/1 T/1 findset insert transfer'));
    end;

    local procedure RunStep(Step: Text; var Row: Record "FBT Row"; var NewRow: Record "FBT Row")
    var Any: Record "FBT Row"; Company: Record Company; Other: Record "FBT Other"; Ref: RecordRef; V: BigInteger;
    begin
        case true of
            Step = 'commit': Commit();
            Step = 'run': if Codeunit.Run(Codeunit::"FBT Commit") then;
            Step = 'rollback': asserterror Error('');
            Step = 'lock': Any.LockTable();
            Step = 'locksource': Row.LockTable();
            Step = 'lockbuffer': NewRow.LockTable();
            Step = 'lockother': Other.LockTable();
            Step = 'lockcompany':
                begin
                    Company.Name := 'FBT B';
                    if Company.Insert() then;
                    Any.ChangeCompany('FBT B');
                    Any.LockTable();
                end;
            Step = 'updlock': Any.ReadIsolation := IsolationLevel::UpdLock;
            Step = 'findupdate': Any.FindSet(true);
            Step = 'lockref': begin Ref.Open(Database::"FBT Row"); Ref.LockTable(); end;
            Step = 'othercompany':
                begin
                    Company.Name := 'FBT B';
                    if Company.Insert() then;
                    Any.ChangeCompany('FBT B');
                    InsertRow(Any, 'T/9', false);
                end;
            Step = 'other': begin Other.Code := 'O'; Other.Insert(); end;
            Step = 'modother': begin Other.Get('O'); Other.Modify(); end;
            Step = 'findfirst': Any.FindFirst();
            Step = 'deleteall': Any.DeleteAll();
            Step = 'modifyall': begin Any.SetRange(Grp, 'T'); Any.ModifyAll(Body, 'all'); end;
            Step = 'modifyallS': begin Any.SetRange(Grp, 'S'); Any.ModifyAll(Body, 'all'); end;
            Step = 'version': begin InsertRow(Any, 'T/1', false); V := Any.SystemRowVersion; end;
            Step = 'versionref': begin InsertRow(Any, 'T/1', false); Ref.GetTable(Any); V := Ref.Field(Any.FieldNo(SystemRowVersion)).Value(); end;
            Step = 'same': begin Any.Get('T', 1); Any.Modify(); end;
            Step = 'rename': begin Any.Get('T', 3); Any.Rename('T', 1); end;
            Step.StartsWith('mod:'): begin GetRow(Any, Step); Any.Body := 'mod'; Any.Modify(); end;
            Step.StartsWith('true:'): InsertRow(Any, Step, true);
            Step.StartsWith('ref:'): begin SetRow(Any, Step); Ref.GetTable(Any); Ref.Insert(); end;
            Step = 'findset': begin Row.SetRange(Grp, 'S'); Row.FindSet(); Take(Row, NewRow); end;
            Step = 'get': begin Row.Get('S', 1); Take(Row, NewRow); end;
            Step = 'getfirst': begin Row.SetRange(Grp, 'S'); Row.FindFirst(); Take(Row, NewRow); end;
            Step = 'getsysid': begin Any.Get('S', 1); Row.GetBySystemId(Any.SystemId); Take(Row, NewRow); end;
            Step = 'partial': begin Row.SetLoadFields(Body); Row.Get('S', 1); Take(Row, NewRow); end;
            Step = 'copy': begin Row.Get('S', 1); NewRow.Copy(Row); NewRow.Grp := 'T'; end;
            Step = 'own': begin InsertRow(NewRow, 'S/1', false); Row := NewRow; NewRow.Grp := 'T'; end;
            Step = 'fresh': begin SetRow(NewRow, 'T/1'); NewRow.Body := 'fresh'; end;
            Step = 'insert': if NewRow.Insert(true) then Error('inserted');
            Step = 'transfer': NewRow.TransferFields(Row, false);
            else InsertRow(Any, Step, false);
        end;
    end;

    local procedure Take(var Row: Record "FBT Row"; var NewRow: Record "FBT Row")
    begin
        NewRow := Row;
        NewRow.Grp := 'T';
    end;

    local procedure InsertRow(var R: Record "FBT Row"; Step: Text; RunTrigger: Boolean)
    begin
        SetRow(R, Step);
        if RunTrigger then R.Insert(true) else R.Insert();
    end;

    local procedure GetRow(var R: Record "FBT Row"; Step: Text)
    var W: Record "FBT Row";
    begin
        SetRow(W, Step);
        R.Get(W.Grp, W."Line No.");
    end;

    local procedure SetRow(var R: Record "FBT Row"; Step: Text)
    begin
        if Step.Contains(':') then
            Step := Step.Split(':').Get(2);
        R.Grp := CopyStr(Step.Split('/').Get(1), 1, 10);
        Evaluate(R."Line No.", Step.Split('/').Get(2));
        R.Body := CopyStr(Step, 1, 30);
    end;
}
"#;

const SHORT: &str = "Sorry, we just updated this page. Reopen it, and try again.|DB:RecordChanged";
const REFUSED: &str = "which was inserted in one batch with a later row, in a shape no test measures";

/// The answer of the cell `steps`, or the refusal.
fn answer(steps: &str) -> String {
    let mut b = Built::from_source(SRC);
    let (oi, ri) = b.routine_in("C", "Answer");
    match b.call(oi, ri, vec![Value::Text(steps.into())]) {
        Ok((Value::Text(t), _)) => t.as_str().to_string(),
        Ok((v, _)) => format!("{v:?}"),
        Err(s) => format!("{s:?}"),
    }
}

/// Checks every case and names all that differ.
fn check(cases: &[(&str, &str)]) {
    let wrong: Vec<String> = (cases.iter())
        .map(|(steps, want)| (steps, want, answer(steps)))
        .filter(|(_, want, got)| !got.contains(*want))
        .map(|(steps, want, got)| format!("{steps}\n  want {want}\n  got  {got}"))
        .collect();
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// A row sent in one batch with a later row raises: A3, I1 and M7 of the corpus file, whose version readings the runner refuses.
#[test]
fn a_followed_target_raises() {
    check(&[
        ("S/1 T/1 T/2 findset insert transfer", SHORT),
        ("S/1 T/1 T/2 commit findset insert transfer", SHORT),
        ("other S/1 T/1 modother T/2 findset insert transfer", SHORT),
    ]);
}

/// A target that is no followed row, a buffer that is never read, and the buffer of an Insert of the same batch keep the answer of
/// `version_after_table_write`.
#[test]
fn other_targets_keep_their_answer() {
    check(&[
        ("S/1 T/1 findset insert transfer", "written|"),
        ("S/1 T/1 T/2 mod:T/1 findset insert transfer", "written|"),
        ("S/1 T/1 findfirst T/2 findset insert transfer", "written|"),
        ("S/1 T/1 commit get insert transfer", "long|DB:RecordChanged"),
        ("S/1 T/1 T/2 fresh insert", "written|"),
        ("own T/1 T/2 insert transfer", "written|"),
        ("S/1 T/1 lock findset insert transfer", "written|"),
    ]);
}

/// How the rows reached the database is in no cell.
#[test]
fn an_unmeasured_batch_refuses() {
    check(&[
        ("true:S/1 true:T/1 true:T/2 findset insert transfer", REFUSED),
        ("ref:S/1 ref:T/1 ref:T/2 findset insert transfer", REFUSED),
        ("S/1 S/2 S/3 S/4 S/5 S/6 T/1 T/2 findset insert transfer", REFUSED),
        ("X/1 deleteall S/1 T/1 T/2 findset insert transfer", REFUSED),
        ("S/1 mod:S/1 T/1 T/2 findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 findfirst findset insert transfer", REFUSED),
        ("S/1 versionref T/2 findset insert transfer", REFUSED),
        ("S/1 version T/2 findset insert transfer", REFUSED),
        ("S/1 T/1 othercompany T/2 findset insert transfer", REFUSED),
    ]);
}

/// What ran between the send and the Modify is in no cell.
#[test]
fn an_unmeasured_write_after_the_batch_refuses() {
    check(&[
        ("S/1 S/2 T/1 T/2 mod:S/2 mod:T/2 findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 findset modifyallS insert transfer", REFUSED),
        ("S/1 T/1 T/2 modifyall findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 findfirst modifyall findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 same findset insert transfer", REFUSED),
        ("S/1 T/3 T/2 rename findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 commit commit commit get insert transfer", REFUSED),
        ("S/1 T/1 T/2 commit run get insert transfer", REFUSED),
        (
            "S/1 T/1 T/2 commit X/1 get rollback insert transfer",
            "after a rollback (not pinned)",
        ),
    ]);
}

/// M10, M4, M11, M13, M14, M16 and M18 to M20: a LockTable that holds at the Modify, before or after the FindSet, by any variable and
/// also a second time, is written. M12, M15 and M17: a Commit ends the lock, also for a source row read under it.
#[test]
fn a_modify_under_a_locktable_is_written() {
    check(&[
        ("lock S/1 T/1 T/2 findset insert transfer", "written|"),
        ("S/1 T/1 lock T/2 findset insert transfer", "written|"),
        ("S/1 T/1 T/2 lock findset insert transfer", "written|"),
        ("S/1 T/1 T/2 commit lock findset insert transfer", "written|"),
        ("S/1 T/1 lock T/2 commit findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset lock insert transfer", "written|"),
        ("S/1 T/1 T/2 lock findset commit insert transfer", SHORT),
        ("S/1 T/1 T/2 findset insert lock transfer", "written|"),
        ("S/1 T/1 T/2 lock get commit insert transfer", SHORT),
        ("S/1 T/1 T/2 findset locksource insert transfer", "written|"),
        ("S/1 T/1 T/2 findset lockbuffer insert transfer", "written|"),
        ("S/1 T/1 T/2 lock lock findset insert transfer", "written|"),
        // One Commit ends both.
        ("S/1 T/1 T/2 lock lock findset commit insert transfer", SHORT),
    ]);
}

/// Every other lock, and every other use of the LockTable, is in no cell.
#[test]
fn an_unmeasured_lock_refuses() {
    check(&[
        ("S/1 T/1 T/2 get lock insert transfer", REFUSED),
        (
            "S/1 T/1 T/2 commit findset lock insert transfer",
            "from a Find (not pinned)",
        ),
        ("S/1 T/1 T/2 findset commit lock insert transfer", REFUSED),
        ("S/1 T/1 T/2 lock get insert transfer", REFUSED),
        ("S/1 T/1 T/2 lock findset mod:T/2 insert transfer", REFUSED),
        ("S/1 T/1 T/2 lock lock lock findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 lock lockother findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 lock lockref findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 lockref findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 lockref commit get insert transfer", REFUSED),
        ("S/1 T/1 T/2 lockother findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 lockother commit get insert transfer", REFUSED),
        ("S/1 T/1 T/2 updlock findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 findupdate findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 findupdate commit get insert transfer", REFUSED),
        ("lock own findfirst T/1 T/2 insert transfer", REFUSED),
    ]);
}

/// A LockTable of the same table in another company is another lock: no cell has it, alone, beside one in the own company, or
/// ended by a Commit.
#[test]
fn a_locktable_in_another_company_refuses() {
    check(&[
        ("S/1 T/1 T/2 lockcompany findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 lock lockcompany findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 lockcompany lock findset insert transfer", REFUSED),
        ("S/1 T/1 T/2 lockcompany commit get insert transfer", REFUSED),
    ]);
}

/// How the buffer got its version, or how it is modified, is in no cell.
#[test]
fn an_unmeasured_buffer_refuses() {
    check(&[
        ("S/1 T/1 T/2 getfirst insert transfer", REFUSED),
        ("S/1 T/1 T/2 getsysid insert transfer", REFUSED),
        ("S/1 T/1 T/2 partial insert transfer", REFUSED),
        ("S/1 T/1 T/2 copy insert transfer", REFUSED),
        ("own findfirst T/1 T/2 insert transfer", REFUSED),
        ("S/1 T/1 T/2 findset insert", REFUSED),
        ("S/1 T/1 T/2 findset insert insert transfer", REFUSED),
        ("S/1 T/1 T/2 findset insert transfer used", REFUSED),
    ]);
}

/// The rows of a transaction that was rolled back are no followed rows of the next one.
#[test]
fn a_rollback_takes_the_batch_back() {
    let r = Built::from_source(SRC).run_in("C", "AfterARollback");
    assert!(al_testkit::text(r).starts_with("written|"));
}

/// Rows that a baseline restores keep what is known of their batch: they come from before the session, which no cell has. Without it
/// the rule for other rows answered. The routes: the baseline itself, and one read back from its bytes.
#[test]
fn restored_rows_of_a_batch_refuse() {
    for through_bytes in [false, true] {
        let mut b = Built::from_source(SRC);
        let (oi, ri) = b.routine_in("C", "InsertAndCommit");
        b.call(oi, ri, vec![]).expect("the rows are inserted");
        let mut baseline = b.session.capture_baseline();
        if through_bytes {
            let bytes = baseline.to_bytes().expect("plain values");
            baseline = al_vm::Baseline::from_bytes(&bytes).expect("what to_bytes wrote reads back");
        }
        b.session.restore_baseline(&baseline);
        let (oi, ri) = b.routine_in("C", "Answer");
        let got = match b.call(oi, ri, vec![Value::Text("get insert transfer".into())]) {
            Ok((v, _)) => format!("{v:?}"),
            Err(s) => format!("{s:?}"),
        };
        assert!(got.contains(REFUSED), "through bytes {through_bytes}: {got}");
    }
}
