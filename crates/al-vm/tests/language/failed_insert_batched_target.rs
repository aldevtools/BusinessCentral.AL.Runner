//! A Modify after a failed Insert whose target row was sent in one insert batch with a later row (al-runner issue 10598). The cells
//! are measured by corpus PRs 2275, 2285, 2293 (open; record/crud/FailedInsertTargetNotLast*.al), 2314 and 2316 (open;
//! FailedInsertWaitingRowsSent.al, FailedInsertReadsSend.al) and run through the assumption
//! `failed-insert-target-batched`. This file has what no cell has: every shape that refuses (al-vm `records/followed_target.rs`
//! `Unserved`), the neighbors that keep the rule of `failed-insert-after-table-write`, and the boundaries of a test, a rollback and
//! a company; and one case per condition that the rule does not have.
//!
//! A case is a sequence of steps, as in the corpus file: `S/1` inserts a row, S/1 is the source row and T/1 the target row.

use al_builtins::value::Value;
use al_testkit::Built;

const SRC: &str = r#"
table 69730 "FBT Row" { fields { field(1; Grp; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Body; Text[30]) { } } keys { key(PK; Grp, "Line No.") { Clustered = true; } } }
table 69731 "FBT Other" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { Clustered = true; } } }
table 2000000006 Company { DataPerCompany = false; fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } field(8005; "Business Profile Id"; Text[250]) { } } keys { key(PK; Name) { } } }
codeunit 69732 "FBT Commit" { trigger OnRun() begin end; }
table 69734 "FBT Heard" { fields { field(1; "Code"; Code[10]) { } field(2; Body; Text[30]) { } } keys { key(PK; "Code") { Clustered = true; } } }
codeunit 69735 "FBT Hears" { [EventSubscriber(ObjectType::Table, Database::"FBT Heard", 'OnAfterModifyEvent', '', false, false)] local procedure Hear() begin end; }
table 69736 "FBT Trig"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Act; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
    trigger OnInsert() begin Run('insert'); end;
    trigger OnModify() begin Run('modify'); end;
    local procedure Run(Trig: Text)
    var Other: Record "FBT Other"; Any: Record "FBT Trig";
    begin
        case true of
            Act = Trig + ' other': begin Other.Code := 'W'; Other.Insert(); end;
            Act = Trig + ' row': begin Any.Get('U'); Any.Act := 'changed'; Any.Modify(); end;
            Act = Trig + ' target': begin Any.Get('T'); Any.Act := 'changed'; Any.Modify(); end;
            Act = Trig + ' commit': Commit();
        end;
    end;
}
table 69737 "FBT Head"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; Rows; Integer) { FieldClass = FlowField; CalcFormula = count("FBT Row" where(Grp = field(Grp))); }
        field(3; "Other Code"; Code[10]) { TableRelation = "FBT Plain"; }
    }
    keys { key(PK; Grp) { Clustered = true; } }
}
table 69738 "FBT Plain" { fields { field(1; "Code"; Code[10]) { } field(2; Body; Text[30]) { } } keys { key(PK; "Code") { Clustered = true; } } }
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

    /// The failed Insert(true) and the Modify(true) of a table whose trigger does `Act`.
    procedure WithATrigger(Act: Text)
    var Row: Record "FBT Trig"; NewRow: Record "FBT Trig"; Key: Text;
    begin
        foreach Key in 'S T U'.Split(' ') do begin
            NewRow.Code := CopyStr(Key, 1, 10);
            NewRow.Insert();
        end;
        Row.Get('S');
        NewRow := Row;
        NewRow.Code := 'T';
        NewRow.Act := CopyStr(Act, 1, 30);
        if NewRow.Insert(true) then Error('inserted');
        NewRow.Modify(true);
    end;

    /// The waiting rows are sent by the TableRelation check of `Value`.
    procedure SentByARelation(Value: Text)
    var Row: Record "FBT Plain"; NewRow: Record "FBT Plain"; Head: Record "FBT Head"; Key: Text;
    begin
        foreach Key in 'S T U'.Split(' ') do begin
            NewRow.Code := CopyStr(Key, 1, 10);
            NewRow.Insert();
        end;
        if TryRelation(Head, Value) then;
        Row.Get('S');
        NewRow := Row;
        NewRow.Code := 'T';
        if NewRow.Insert() then Error('inserted');
        NewRow.Modify();
    end;

    /// A TableRelation check of `Value` while a duplicate-key Insert into its table is deferred, then a read that raises it.
    procedure RelationWhileDeferred(Value: Text) Result: Text
    var Row: Record "FBT Plain"; Again: Record "FBT Plain"; Head: Record "FBT Head";
    begin
        Row.Code := 'S';
        Row.Insert();
        Again.Code := 'S';
        Again.Insert();
        if TryRelation(Head, Value) then
            Result := 'valid'
        else
            Result := GetLastErrorText();
        ClearLastError();
        asserterror Row.FindFirst();
        Result += '|' + GetLastErrorCode();
    end;

    /// A GetBySystemId while a duplicate-key Insert into its table is deferred.
    procedure SystemIdWhileDeferred(How: Text) Result: Text
    var Row: Record "FBT Plain"; Again: Record "FBT Plain"; Ref: RecordRef; Found: Boolean;
    begin
        Row.Code := 'S';
        Row.Insert();
        Again.Code := 'S';
        Again.Insert();
        Ref.Open(Database::"FBT Plain");
        case How of
            'hit': Found := Again.GetBySystemId(Row.SystemId);
            'miss': Found := Again.GetBySystemId(CreateGuid());
            'refhit': Found := Ref.GetBySystemId(Row.SystemId);
            'refmiss': Found := Ref.GetBySystemId(CreateGuid());
        end;
        Result := Format(Found);
    end;

    [TryFunction]
    local procedure TryRelation(var Head: Record "FBT Head"; Value: Text)
    begin
        Head.Validate("Other Code", CopyStr(Value, 1, 10));
    end;

    procedure WithASubscriber()
    var Row: Record "FBT Heard"; NewRow: Record "FBT Heard"; Key: Text;
    begin
        foreach Key in 'S T U'.Split(' ') do begin
            NewRow.Code := CopyStr(Key, 1, 10);
            NewRow.Insert();
        end;
        Row.Get('S');
        NewRow := Row;
        NewRow.Code := 'T';
        if NewRow.Insert() then Error('inserted');
        NewRow.Modify();
    end;

    local procedure RunStep(Step: Text; var Row: Record "FBT Row"; var NewRow: Record "FBT Row")
    var Any: Record "FBT Row"; Found: Record "FBT Row"; Company: Record Company; Other: Record "FBT Other"; Head: Record "FBT Head"; Ref: RecordRef; V: BigInteger;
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
            Step = 'modifyallS2': begin Any.SetRange(Grp, 'S'); Any.SetRange("Line No.", 2); Any.ModifyAll(Body, 'all'); end;
            Step = 'modifyallX': begin Any.SetRange(Grp, 'X'); Any.ModifyAll(Body, 'all'); end;
            Step = 'deleteallX': begin Any.SetRange(Grp, 'X'); Any.DeleteAll(); end;
            Step = 'sameS': begin Any.Get('S', 1); Any.Modify(); end;
            Step = 'renamekey': begin Any.Grp := 'T'; Any."Line No." := 3; Any.Rename('T', 1); end;
            Step = 'renameX': begin Any.Get('X', 3); Any.Rename('X', 1); end;
            Step.StartsWith('guarded:'): begin SetRow(Any, Step); if not Any.Insert() then Error('not inserted'); end;
            Step = 'sysidhit': begin InsertRow(Any, 'T/2', false); Found.GetBySystemId(Any.SystemId); end;
            Step = 'sysidmiss': if Found.GetBySystemId(CreateGuid()) then Error('found');
            Step = 'refsysidhit': begin InsertRow(Any, 'T/2', false); Ref.Open(Database::"FBT Row"); Ref.GetBySystemId(Any.SystemId); end;
            Step = 'refsysidmiss': begin Ref.Open(Database::"FBT Row"); if Ref.GetBySystemId(CreateGuid()) then Error('found'); end;
            Step = 'isemptyX': begin Any.SetRange(Grp, 'X'); if not Any.IsEmpty() then Error('rows'); end;
            Step = 'countX': begin Any.SetRange(Grp, 'X'); if Any.Count() <> 0 then Error('rows'); end;
            Step = 'count': if Any.Count() = 0 then Error('no rows');
            Step = 'approx': if Any.CountApprox() = 0 then Error('no rows');
            Step = 'flowfield': begin Head.Grp := 'T'; Head.CalcFields(Rows); end;
            Step = 'descsend': begin Any.Ascending(false); Any.FindSet(); end;
            Step = 'sortsend': begin Any.SetAscending("Line No.", false); Any.FindSet(); end;
            Step = 'markedsend': begin SetRow(Any, 'S/1'); Any.Mark(true); Any.MarkedOnly(true); Any.FindSet(); end;
            Step = 'findsetX': begin Any.SetRange(Grp, 'X'); if Any.FindSet() then Error('rows'); end;
            Step = 'findfirstX': begin Any.SetRange(Grp, 'X'); if Any.FindFirst() then Error('rows'); end;
            Step = 'findlastX': begin Any.SetRange(Grp, 'X'); if Any.FindLast() then Error('rows'); end;
            Step = 'findX': begin Any.SetRange(Grp, 'X'); if Any.Find('-') then Error('rows'); end;
            Step = 'nextX': begin Any.SetRange(Grp, 'X'); if Any.Next() <> 0 then Error('rows'); end;
            Step = 'approxX': begin Any.SetRange(Grp, 'X'); if Any.CountApprox() <> 0 then Error('rows'); end;
            Step = 'flowfieldX': begin Head.Grp := 'X'; Head.CalcFields(Rows); end;
            Step = 'refgetid': begin SetRow(Any, 'S/1'); Ref.Open(Database::"FBT Row"); Ref.Get(Any.RecordId()); end;
            Step = 'refisemptyX': begin Ref.Open(Database::"FBT Row"); Ref.Field(1).SetRange('X'); if not Ref.IsEmpty() then Error('rows'); end;
            Step = 'refdeleteallX': begin Ref.Open(Database::"FBT Row"); Ref.Field(1).SetRange('X'); Ref.DeleteAll(); end;
            Step.StartsWith('up:'):
                begin
                    SetRow(Any, Step);
                    if not Found.Get(Any.Grp, Any."Line No.") then begin
                        SetRow(Found, Step);
                        Found.Insert();
                    end;
                end;
            Step = 'findsetsort': begin Row.SetRange(Grp, 'S'); Row.SetAscending("Line No.", false); Row.FindSet(); Take(Row, NewRow); end;
            Step = 'settable': begin Ref.GetTable(Row); Ref.Field(1).Value := 'T'; Ref.SetTable(NewRow); end;
            Step = 'findsetdesc': begin Row.SetRange(Grp, 'S'); Row.Ascending(false); Row.FindSet(); Take(Row, NewRow); end;
            Step = 'findsetmarked':
                begin
                    Row.Get('S', 1);
                    Row.Mark(true);
                    Row.MarkedOnly(true);
                    Row.FindSet();
                    Take(Row, NewRow);
                end;
            Step = 'transferrow': begin Any.Get('T', 2); NewRow.TransferFields(Any, false); end;
            Step = 'transfertable': NewRow.TransferFields(Other, false);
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
            Step = 'getown': begin NewRow.Get('S', 1); NewRow.Grp := 'T'; end;
            Step = 'rekey': NewRow."Line No." := 2;
            Step = 'getmiss': if not Any.Get('X', 99) then;
            Step = 'refget': begin Ref.Open(Database::"FBT Row"); Ref.FindFirst(); end;
            Step.StartsWith('sysid:'): begin SetRow(Any, Step); Any.SystemId := CreateGuid(); Any.Insert(false, true); end;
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

/// The answer of the cell `steps`, or the refusal.
fn answer(steps: &str) -> String {
    answer_of("Answer", steps)
}

/// What the procedure `name` gives for `arg`: its text, or its error or refusal.
fn answer_of(name: &str, arg: &str) -> String {
    let mut b = Built::from_source(SRC);
    let (oi, ri) = b.routine_in("C", name);
    match b.call(oi, ri, vec![Value::Text(arg.into())]) {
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
        ("own T/1 T/2 refget insert transfer", "written|"),
        ("S/1 T/1 lock findset insert transfer", "written|"),
    ]);
}

/// What the rule does not ask, one case each: how the rows were inserted, how many they are and what sent them, what was written or
/// committed before the failed Insert, how the source row was read and how the buffer was filled.
#[test]
fn what_the_rule_does_not_ask() {
    check(&[
        // R4, X1, P1; a Modify before the batch; V1's send.
        ("true:S/1 true:T/1 true:T/2 findset insert transfer", SHORT),
        ("S/1 S/2 S/3 S/4 S/5 S/6 T/1 T/2 findset insert transfer", SHORT),
        ("X/1 deleteall S/1 T/1 T/2 findset insert transfer", SHORT),
        ("S/1 mod:S/1 T/1 T/2 findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findfirst findset insert transfer", SHORT),
        // D11, P2, L5, P3.
        ("S/1 S/2 T/1 T/2 mod:S/2 mod:T/2 findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset modifyallS insert transfer", SHORT),
        ("S/1 T/1 T/2 findset other insert transfer", SHORT),
        ("S/1 T/1 T/2 commit commit commit get insert transfer", SHORT),
        ("S/1 T/1 T/2 commit run get insert transfer", SHORT),
        // V1, V3, P4, U4, U2.
        ("S/1 T/1 T/2 getfirst insert transfer", SHORT),
        ("S/1 T/1 T/2 partial insert transfer", SHORT),
        ("S/1 T/1 T/2 getown insert", SHORT),
        ("S/1 T/1 T/2 findset insert", SHORT),
        ("S/1 T/1 T/2 findset insert transfer used", SHORT),
    ]);
}

/// It is not certain that BC sent the rows as one batch.
#[test]
fn a_batch_in_doubt_refuses() {
    check(&[
        (
            "ref:S/1 ref:T/1 ref:T/2 findset insert transfer",
            "that a RecordRef inserted",
        ),
        ("S/1 sysid:T/1 T/2 findset insert transfer", "that has a given SystemId"),
        (
            "S/1 versionref T/2 findset insert transfer",
            "a read of SystemRowVersion while",
        ),
        (
            "S/1 version T/2 findset insert transfer",
            "a read of SystemRowVersion while",
        ),
        (
            "S/1 T/1 othercompany T/2 findset insert transfer",
            "an access of another company while",
        ),
    ]);
}

/// It is not certain that nothing changed the target since.
#[test]
fn a_target_in_doubt_refuses() {
    const KEPT: &str = "after a ModifyAll, a Rename or an unchanged Modify of the row";
    check(&[
        ("S/1 T/1 T/2 modifyall findset insert transfer", KEPT),
        ("S/1 T/1 T/2 findfirst modifyall findset insert transfer", KEPT),
        ("S/1 T/1 T/2 same findset insert transfer", KEPT),
        ("S/1 T/3 T/2 rename findset insert transfer", KEPT),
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

/// W1 to W3, and what is not asked under the LockTable: the read, the writes after it, how often it was called, and other locks beside it.
#[test]
fn what_the_rule_does_not_ask_under_a_locktable() {
    check(&[
        ("S/1 T/1 T/2 lock get insert transfer", "written|"),
        ("S/1 T/1 T/2 get lock insert transfer", "written|"),
        ("S/1 T/1 T/2 lock findset mod:T/2 insert transfer", "written|"),
        ("S/1 T/1 T/2 lock lock lock findset insert transfer", "written|"),
        ("S/1 T/1 T/2 commit findset lock insert transfer", "written|"),
        ("S/1 T/1 T/2 findset commit lock insert transfer", "written|"),
        ("S/1 T/1 T/2 lock lockother findset insert transfer", "written|"),
        ("S/1 T/1 T/2 lock lockcompany findset insert transfer", "written|"),
    ]);
}

/// Z1 and Z2: a locking ReadIsolation and `FindSet(true)` are no LockTable. A Commit ends every other lock too.
#[test]
fn a_locking_read_and_an_ended_lock_raise() {
    check(&[
        ("S/1 T/1 T/2 updlock findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findupdate findset insert transfer", SHORT),
        ("S/1 T/1 T/2 lockref commit get insert transfer", SHORT),
        ("S/1 T/1 T/2 lockother commit get insert transfer", SHORT),
        ("S/1 T/1 T/2 lockcompany commit get insert transfer", SHORT),
    ]);
}

/// A LockTable through a RecordRef, of another table or of the table in another company, without one of the table in the own company.
#[test]
fn another_lock_refuses() {
    const OTHER: &str = "under a LockTable through a RecordRef, of another table or in another company";
    check(&[
        ("S/1 T/1 T/2 lockref findset insert transfer", OTHER),
        ("S/1 T/1 T/2 lockother findset insert transfer", OTHER),
        ("S/1 T/1 T/2 lockother lockref findset insert transfer", OTHER),
        ("S/1 T/1 T/2 lockcompany findset insert transfer", OTHER),
    ]);
}

/// The buffer or the failure is another one than in the cells.
#[test]
fn another_buffer_or_failure_refuses() {
    check(&[
        (
            "S/1 T/1 T/2 getsysid insert transfer",
            "another read than Get or a Find method",
        ),
        (
            "S/1 T/1 T/2 copy insert transfer",
            "through a copy other than an assignment",
        ),
        (
            "own findfirst T/1 T/2 insert transfer",
            "that the variable wrote itself",
        ),
        (
            "lock own findfirst T/1 T/2 insert transfer",
            "that the variable wrote itself",
        ),
        (
            "S/1 T/1 T/2 findset insert insert transfer",
            "after a second failed Insert",
        ),
        (
            "S/1 T/1 T/2 T/3 findset insert rekey",
            "with another key than the failed Insert",
        ),
        ("S/1 T/1 T/2 findset insert mod:T/2", "since the failed Insert"),
        (
            "S/1 T/1 T/2 get insert commit transfer",
            "since the failed Insert",
        ),
    ]);
}

#[test]
fn a_table_with_a_subscriber_refuses() {
    let mut b = Built::from_source(SRC);
    let (oi, ri) = b.routine_in("C", "WithASubscriber");
    let got = format!("{:?}", b.call(oi, ri, vec![]).map(|(v, _)| v));
    assert!(got.contains("with a subscriber, a table extension trigger"), "{got}");
}

/// The rows of a transaction that was rolled back are no followed rows of the next one.
#[test]
fn a_rollback_takes_the_batch_back() {
    let r = Built::from_source(SRC).run_in("C", "AfterARollback");
    assert!(al_testkit::text(r).starts_with("written|"));
}

/// Rows that a baseline restores keep what is known of their batch: they come from before the session, and refuse. Without it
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
        assert!(
            got.contains("with a row from before a rollback or the test"),
            "through bytes {through_bytes}: {got}"
        );
    }
}

/// Every read and bulk write sends the waiting rows, with a row or without one: corpus PR 2314 N1 to N6 and H1 to H7, corpus PR 2316.
/// After the two rows the Modify raises; between them it writes, as T/1 was the last row of its batch.
#[test]
fn every_read_sends_the_waiting_rows() {
    let reads = "findfirst count getmiss findsetX findfirstX findlastX findX nextX isemptyX countX modifyallX deleteallX sysidmiss refsysidmiss approx \
                 approxX flowfield flowfieldX refget refgetid refisemptyX descsend sortsend markedsend";
    let mut cases = Vec::new();
    for read in reads.split_whitespace() {
        cases.push((format!("S/1 T/1 T/2 {read} findset insert transfer"), SHORT));
        cases.push((format!("S/1 T/1 {read} T/2 findset insert transfer"), "written|"));
    }
    // These two steps insert T/2 themselves.
    cases.push(("S/1 T/1 sysidhit findset insert transfer".into(), SHORT));
    cases.push(("S/1 T/1 refsysidhit findset insert transfer".into(), SHORT));
    // G2: the Get before each Insert sends the row before it.
    cases.push(("up:S/1 up:T/1 up:T/2 findset insert transfer".into(), "written|"));
    // Between the rows the older rule refuses a write through a RecordRef (`version_entry.rs` `write_verdict`).
    cases.push(("S/1 T/1 T/2 refdeleteallX findset insert transfer".into(), SHORT));
    let cases: Vec<_> = cases.iter().map(|(steps, want)| (steps.as_str(), *want)).collect();
    check(&cases);
}

/// BgTaskInsertQueue.al:783 has a TableRelation check that finds its row, L1 of corpus PR 2316 one that fails.
#[test]
fn a_relation_check_sends_the_waiting_rows() {
    for value in ["S", "X"] {
        let got = answer_of("SentByARelation", value);
        assert!(got.contains("Sorry, we just updated this page"), "{value}: {got}");
    }
}

/// The buffer of an Insert of the same batch keeps the older rule only when the batch is certain.
#[test]
fn an_own_insert_buffer_of_a_batch_in_doubt_refuses() {
    check(&[("own sysid:T/1 T/2 insert transfer", "that has a given SystemId")]);
}

/// An unchanged Modify, a ModifyAll or a Rename puts the row that it changes in doubt, and no other row of the batch.
#[test]
fn a_write_puts_only_its_own_row_in_doubt() {
    const KEPT: &str = "after a ModifyAll, a Rename or an unchanged Modify of the row";
    check(&[
        ("S/1 T/1 T/2 sameS findset insert transfer", SHORT),
        ("S/1 S/2 T/1 T/2 modifyallS2 findset insert transfer", SHORT),
        ("S/1 S/2 T/1 T/2 findfirst modifyallS2 findset insert transfer", SHORT),
        ("S/1 T/1 T/2 sameS same findset insert transfer", KEPT),
        // A Commit does not end the doubt.
        ("S/1 T/1 T/2 same commit get insert transfer", KEPT),
        // The older refusal of a Find buffer comes first when the rule does not serve it.
        (
            "S/1 T/1 T/2 same commit findset insert transfer",
            "buffer from a Find (not pinned)",
        ),
        // A Rename through a buffer that has only the key.
        ("S/1 T/3 T/2 renamekey findset insert transfer", KEPT),
    ]);
}

/// I2 of the corpus file, and what it does not have: a Commit or a write between the read and the failed Insert, and a target that
/// was in no batch, with the row version after that of a renamed row of one.
#[test]
fn a_committed_find_of_a_last_row_is_served_only_as_measured() {
    const MAIN: &str = "buffer from a Find (not pinned)";
    check(&[
        ("S/1 T/1 commit findset insert transfer", "long|DB:RecordChanged"),
        ("S/1 T/1 commit findset commit insert transfer", MAIN),
        ("S/1 T/1 commit findset other insert transfer", MAIN),
        ("S/1 X/3 X/2 renameX guarded:T/1 commit findset insert transfer", MAIN),
    ]);
}

/// V1 and V2 of corpus PR 2314 and D2 of corpus PR 2316: the order and the marks of the source read do not matter.
#[test]
fn a_marked_or_descending_source_read_raises() {
    check(&[
        ("S/1 T/1 T/2 findsetdesc insert transfer", SHORT),
        ("S/1 T/1 T/2 findfirst findsetmarked insert transfer", SHORT),
        ("S/1 T/1 T/2 findfirst findsetsort insert transfer", SHORT),
    ]);
}

/// F1 to F6 of corpus PR 2314: fields that TransferFields takes from another row or table bring no version with them. No cell has another
/// way to take them.
#[test]
fn fields_of_another_record_keep_the_version() {
    check(&[
        ("S/1 T/1 T/2 findset insert transferrow", SHORT),
        ("S/1 T/1 T/2 findset transferrow insert", SHORT),
        ("S/1 T/1 T/2 findset insert transfertable", SHORT),
        ("S/1 T/1 T/2 lock findset insert transferrow", "written|"),
        ("S/1 T/1 T/2 findset insert settable", "with the fields of another record"),
    ]);
}

/// T0 to T2 of corpus PR 2314: an OnInsert that writes another table or another row changes nothing. BC writes when a trigger changed the target
/// (T3, T6), which the older rule refuses for a table with triggers. An OnModify that writes (T4, T5) refuses: the stored row is read before it. No
/// cell has a trigger that commits.
#[test]
fn a_trigger_that_writes_is_served_only_in_oninsert() {
    const SORRY: &str = "Sorry, we just updated this page";
    const SINCE: &str = "after a write or a Commit since the failed Insert";
    const OLDER: &str = "in a shape no test measures";
    for (act, want) in [
        ("nothing", SORRY),
        ("insert other", SORRY),
        ("insert row", SORRY),
        ("insert target", OLDER),
        ("insert commit", SINCE),
        ("modify other", SINCE),
        ("modify row", SINCE),
        ("modify target", SINCE),
        ("modify commit", SINCE),
    ] {
        let got = answer_of("WithATrigger", act);
        assert!(got.contains(want), "{act}: {got}");
    }
}

/// A deferred duplicate key at two reads outside the record methods: a TableRelation check raises its own error or
/// none, and the next read of the table raises the duplicate; a GetBySystemId refuses.
#[test]
fn a_deferred_duplicate_at_an_indirect_read() {
    assert_eq!(answer_of("RelationWhileDeferred", "S"), "valid|DB:RecordExists");
    let miss = answer_of("RelationWhileDeferred", "X");
    assert!(
        miss.contains("cannot be found in the related table (FBT Plain)") && miss.ends_with("|DB:RecordExists"),
        "{miss}"
    );
    for how in ["hit", "miss", "refhit", "refmiss"] {
        let got = answer_of("SystemIdWhileDeferred", how);
        let want = "GetBySystemId of FBT Plain while the error of an Insert into it is deferred";
        assert!(got.contains(want), "{how}: {got}");
    }
}
