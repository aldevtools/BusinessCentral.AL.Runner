//! A Modify of a buffer that still holds what its own last Modify wrote, after a rollback undid that write
//! (corpus:"LT P98 StaleBuffer").

use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 69997 "SB Row"
{
    fields { field(1; Id; Code[10]) { } field(2; Counter; Integer) { } field(3; Note; Text[20]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify() begin end;
}
codeunit 69998 C
{
    procedure NotReassigned(): Text
    var R: Record "SB Row"; Check: Record "SB Row"; s: Text;
    begin
        R.Id := 'S2'; R.Counter := 10; R.Note := 'orig'; R.Insert();
        Commit();
        R.Counter := 11;
        R.Modify();
        asserterror Error('boom');
        s := Format(R.Counter) + '|' + Format(R.Modify());
        Check.Get('S2');
        exit(s + '|' + Format(Check.Counter) + '|' + Check.Note);
    end;

    procedure ChangedAfter(): Text
    var R: Record "SB Row"; Check: Record "SB Row";
    begin
        R.Id := 'S5'; R.Counter := 1; R.Insert();
        Commit();
        R.Counter := 3;
        R.Modify();
        asserterror Error('boom');
        R.Note := 'late';
        R.Modify();
        Check.Get('S5');
        exit(Format(Check.Counter) + '|' + Check.Note);
    end;

    procedure WithTrigger()
    var R: Record "SB Row";
    begin
        R.Id := 'S6'; R.Counter := 1; R.Insert();
        Commit();
        R.Counter := 2;
        R.Modify();
        asserterror Error('boom');
        R.Modify(true);
    end;
}
"#;

// corpus:"LT P98 StaleBuffer"/P98_Stale_BufferNotReassigned: the buffer keeps 11, the Modify answers true and the row keeps the value the rollback restored.
#[test]
fn modify_of_the_buffer_its_own_rolled_back_write_left_writes_nothing() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "NotReassigned")), "11|Yes|10|orig");
    // corpus:"LT P98 StaleBuffer"/P98_Stale_CommitThenErrorThenModify_Rec: a buffer changed after the rollback writes the whole row.
    assert_eq!(text(al_testkit::run_in(SRC, "C", "ChangedAfter")), "3|late");
}

// Not pinned: the same Modify of a table with an OnModify trigger, with the triggers.
#[test]
fn the_same_modify_with_triggers_is_refused() {
    let r = al_testkit::run_in(SRC, "C", "WithTrigger");
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

const MEDIA: &str = r#"
table 2000000184 "Tenant Media"
{
    fields
    {
        field(1; ID; Guid) { } field(2; Description; Text[250]) { } field(3; Content; Blob) { }
        field(4; "Mime Type"; Text[100]) { } field(5; Height; Integer) { } field(6; Width; Integer) { }
    }
    keys { key(PK; ID) { } }
}
table 69999 "SB Media"
{
    fields { field(1; Id; Integer) { } field(2; Pic; Media) { } field(3; Src; Blob) { } }
    keys { key(PK; Id) { } }
}
codeunit 69989 M
{
    procedure Replace(): Text
    var Row: Record "SB Media"; TenantMedia: Record "Tenant Media"; ins: InStream; outs: OutStream; First: Guid; Second: Guid; s: Text;
    begin
        Row.Id := 1; Row.Insert();
        Row.Src.CreateOutStream(outs); outs.WriteText('one'); Row.Src.CreateInStream(ins);
        Row.Pic.ImportStream(ins, 'one');
        Row.Modify();
        First := Row.Pic.MediaId();
        Row.Src.CreateOutStream(outs); outs.WriteText('two'); Row.Src.CreateInStream(ins);
        Row.Pic.ImportStream(ins, 'two');
        Second := Row.Pic.MediaId();
        s := Format(TenantMedia.Get(First));
        Row.Modify();
        exit(s + Format(TenantMedia.Get(First)) + Format(TenantMedia.Get(Second)));
    end;
}
"#;

// corpus:"LT AR Record Probes"/Media_ImportStream_OnFilledField: the Modify that stores the field's new media removes the Tenant Media row of
// the old one.
#[test]
fn modify_that_replaces_a_media_removes_the_old_media() {
    assert_eq!(text(al_testkit::run_in(MEDIA, "M", "Replace")), "YesNoYes");
}

// AL Runner issue 5805: a buffer made stale before a Commit, written after the Commit, depending on what the new
// transaction did to the row first (corpus:"Test Record Stale Buffer Write"/RuInsertRow, corpus:"Test Record Stale Buffer Write"/RuChangeAndCommit, corpus:"Test Record Stale Buffer Write"/RuModifyStale, corpus:"Test Record Stale Buffer Write"/RuModifyRefused, corpus:"Test Record Stale Buffer Write"/RuDeleteStale, corpus:"Test Record Stale Buffer Write"/RuDeleteRefused, corpus:"Test Record Stale Buffer Write"/RuObserveStored, corpus:"Test Record Stale Buffer Write"/RuCleanup, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_NothingAfterCommit, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetModifyUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_WriterModifiesAgainUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherLockTableGet, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetOnly, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetChangeModify, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetModifyUnchanged_ThenCommit, corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherGetModifyUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherLockTableGet, corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherGetChangeModify, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_Delete_NothingAfterCommit, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_Delete_OtherGetModifyUnchanged, writer RU).
const RU: &str = r#"
table 69995 "RU Row"
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[20]) { } field(3; Qty; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 69996 RU
{
    local procedure InsertRow(var Row: Record "RU Row")
    begin
        Row.Init(); Row.Id := 5; Row.Note := 'start'; Row.Insert(false);
    end;

    local procedure ChangeAndCommit()
    var Other: Record "RU Row";
    begin
        Other.Get(5); Other.Note := 'other'; Other.Modify(false); Commit();
    end;

    local procedure Write(var Row: Record "RU Row"): Text
    begin
        Row.Qty := 5;
        Row.Modify(false);
        exit('ok');
    end;

    local procedure Modified(var Row: Record "RU Row"): Text
    var Stored: Record "RU Row";
    begin
        Row.Qty := 5; Row.Modify(false);
        Stored.Get(5);
        exit('ok|' + Stored.Note + '|' + Format(Stored.Qty));
    end;

    local procedure Refused(var Row: Record "RU Row"): Text
    var Stored: Record "RU Row";
    begin
        Row.Qty := 5;
        asserterror Row.Modify(false);
        Stored.Get(5);
        exit(GetLastErrorCode() + '|' + Stored.Note + '|' + Format(Stored.Qty));
    end;

    procedure InsertNothing(): Text
    var Row: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); exit(Refused(Row));
    end;

    procedure InsertLaterUnchanged(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); Later.Get(5); Later.Modify(false); exit(Modified(Row));
    end;

    procedure InsertWriterAgain(): Text
    var Row: Record "RU Row"; Other: Record "RU Row";
    begin
        InsertRow(Row);
        Other.Get(5); Other.Note := 'other'; Other.Modify(false); Commit();
        Other.Modify(false);
        exit(Modified(Row));
    end;

    procedure InsertLockTableGet(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); Later.LockTable(); Later.Get(5); exit(Modified(Row));
    end;

    procedure InsertGetOnly(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); Later.Get(5); exit(Refused(Row));
    end;

    procedure InsertGetChange(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); Later.Get(5); Later.Note := 'later'; Later.Modify(false); exit(Modified(Row));
    end;

    procedure InsertUnchangedThenCommit(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); Later.Get(5); Later.Modify(false); Commit(); exit(Refused(Row));
    end;

    procedure GetBufferUnchanged(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); Commit(); Row.Get(5); ChangeAndCommit(); Later.Get(5); Later.Modify(false); exit(Refused(Row));
    end;

    procedure GetBufferLockTableGet(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); Commit(); Row.Get(5); ChangeAndCommit(); Later.LockTable(); Later.Get(5); exit(Refused(Row));
    end;

    procedure GetBufferChange(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); Commit(); Row.Get(5); ChangeAndCommit(); Later.Get(5); Later.Note := 'later'; Later.Modify(false); exit(Refused(Row));
    end;

    procedure DeleteNothing(): Text
    var Row: Record "RU Row"; Stored: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit();
        asserterror Row.Delete(false);
        exit(GetLastErrorCode() + '|' + Format(Stored.Get(5)));
    end;

    procedure DeleteAfterUnchanged(): Text
    var Row: Record "RU Row"; Later: Record "RU Row"; Stored: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); Later.Get(5); Later.Modify(false);
        Row.Delete(false);
        exit('ok|' + Format(Stored.Get(5)));
    end;

    // Not pinned: another row of the table written in the new transaction.
    procedure InsertOtherRowWritten(): Text
    var Row: Record "RU Row"; Two: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); Two.Id := 6; Two.Insert(); exit(Write(Row));
    end;

    // Pinned (Y76StaleBuffers.al Y76_Part1_FindFirst_FindLast `find/committed_modify_changed`): a buffer read by FindFirst in the
    // transaction before the Commit behaves as a Get buffer and is refused.
    procedure FindBufferWritten(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); Commit(); Row.FindFirst(); ChangeAndCommit(); Later.Get(5); Later.Note := 'later'; Later.Modify(false);
        exit(Refused(Row));
    end;

    // Not pinned: a second Commit between the Insert and the transaction that modified the row.
    procedure InsertTwoCommits(): Text
    var Row: Record "RU Row"; Later: Record "RU Row";
    begin
        InsertRow(Row); ChangeAndCommit(); Commit(); Later.Get(5); Later.Modify(false); exit(Write(Row));
    end;
}
"#;

#[test]
fn a_stale_insert_buffer_is_written_once_the_new_transaction_modified_or_locked_the_row() {
    let run = |p: &str| text(al_testkit::run_in(RU, "RU", p));
    // corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_NothingAfterCommit, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetOnly, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetModifyUnchanged_ThenCommit: refused, the row keeps the committed change.
    assert_eq!(run("InsertNothing"), "DB:RecordChanged|other|0");
    assert_eq!(run("InsertGetOnly"), "DB:RecordChanged|other|0");
    assert_eq!(run("InsertUnchangedThenCommit"), "DB:RecordChanged|other|0");
    // corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetModifyUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_WriterModifiesAgainUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherLockTableGet, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_OtherGetChangeModify: accepted, the stale buffer wins.
    assert_eq!(run("InsertLaterUnchanged"), "ok|start|5");
    assert_eq!(run("InsertWriterAgain"), "ok|start|5");
    assert_eq!(run("InsertLockTableGet"), "ok|start|5");
    assert_eq!(run("InsertGetChange"), "ok|start|5");
}

#[test]
fn a_stale_get_buffer_stays_refused_whatever_the_new_transaction_did() {
    let run = |p: &str| text(al_testkit::run_in(RU, "RU", p));
    // corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherGetModifyUnchanged, corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherLockTableGet, corpus:"Test Record Stale Buffer Write"/RU_Stale_GetBuffer_OtherGetChangeModify.
    assert_eq!(run("GetBufferUnchanged"), "DB:RecordChanged|other|0");
    assert_eq!(run("GetBufferLockTableGet"), "DB:RecordChanged|other|0");
    assert_eq!(run("GetBufferChange"), "DB:RecordChanged|other|0");
}

#[test]
fn a_stale_delete_follows_the_same_rule() {
    let run = |p: &str| text(al_testkit::run_in(RU, "RU", p));
    // corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_Delete_NothingAfterCommit, corpus:"Test Record Stale Buffer Write"/RU_Stale_InsertBuffer_Delete_OtherGetModifyUnchanged.
    assert_eq!(run("DeleteNothing"), "DB:RecordChanged|Yes");
    assert_eq!(run("DeleteAfterUnchanged"), "ok|No");
}

// A buffer read by FindFirst is stale like one read by Get (corpus:"LT Y76 Stale Buffers", find/*): the assumption
// stale-buffer-other-origin-written now covers only the origins no test pins (Next).
#[test]
fn a_stale_find_buffer_is_refused_like_a_get_buffer() {
    assert_eq!(
        text(al_testkit::run_in(RU, "RU", "FindBufferWritten")),
        "DB:RecordChanged|other|0"
    );
}

// An Insert of another row of the table after the Commit writes the stale buffer (corpus branch al-runtime-rs-staging-sh,
// record/crud/SbStaleOwnModify.al:692 SH_OwnModify_OneCommit_AnotherRowInsert; al-runner issue 5954).
#[test]
fn a_stale_insert_buffer_after_an_insert_of_another_row_is_written() {
    assert_eq!(text(al_testkit::run_in(RU, "RU", "InsertOtherRowWritten")), "ok");
}

// Two Commits, the row written in the closed transaction, then modified again in the open one: row contact writes
// (corpus:"REC StaleMx Probe" RowContact_History `own_tx_empty`, `rm C C rm`).
#[test]
fn a_stale_insert_buffer_two_commits_back_is_written_after_row_contact() {
    assert_eq!(text(al_testkit::run_in(RU, "RU", "InsertTwoCommits")), "ok");
}

// al-runner issue 5823: the variable's own writes after its own Insert or Get, in the transaction the last Commit closed
// (corpus:"LT SB Stale Own Modify").
const OWN: &str = r#"
table 50110 "Repro Stale Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Note; Text[30]) { } field(3; Qty; Integer) { } field(4; Stamp; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 50111 T
{
    local procedure InsertRow(No: Code[20]; var Row: Record "Repro Stale Row")
    begin
        Row.Init(); Row."No." := No; Row.Note := 'start'; Row.Insert(true);
    end;

    local procedure OtherWrite(No: Code[20]; NewNote: Text[30])
    var Other: Record "Repro Stale Row";
    begin
        Other.Get(No); Other.Note := NewNote; Other.Modify(false);
    end;

    local procedure UnchangedWrite(No: Code[20])
    var Other: Record "Repro Stale Row";
    begin
        Other.Get(No); Other.Modify(false);
    end;

    local procedure WriteStale(var Row: Record "Repro Stale Row"): Text
    var Stored: Record "Repro Stale Row";
    begin
        Row.Qty := 5; Row.Modify(false);
        Stored.Get(Row."No.");
        exit('ok|' + Stored.Note + '|' + Format(Stored.Qty));
    end;

    local procedure Refused(var Row: Record "Repro Stale Row"): Text
    var Stored: Record "Repro Stale Row";
    begin
        Row.Qty := 5;
        asserterror Row.Modify(false);
        Stored.Get(Row."No.");
        exit(GetLastErrorCode() + '|' + Stored.Note + '|' + Format(Stored.Qty));
    end;

    procedure OwnModifyOtherWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S2', Row); Row.Stamp := 1; Row.Modify(false);
        OtherWrite('S2', 'other'); Commit(); OtherWrite('S2', 'other');
        exit(WriteStale(Row));
    end;

    procedure OwnModifyRefused(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S3', Row); Row.Stamp := 1; Row.Modify(false);
        OtherWrite('S3', 'other'); Commit();
        exit(Refused(Row));
    end;

    procedure OwnModifyUnchangedWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S5', Row); Row.Stamp := 1; Row.Modify(false);
        OtherWrite('S5', 'other'); Commit(); UnchangedWrite('S5');
        exit(WriteStale(Row));
    end;

    procedure OwnModifyTrueUnchangedWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S6', Row); Row.Stamp := 1; Row.Modify(true);
        OtherWrite('S6', 'other'); Commit(); UnchangedWrite('S6');
        exit(WriteStale(Row));
    end;

    procedure OwnModifyTrueRefused(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S7', Row); Row.Stamp := 1; Row.Modify(true);
        OtherWrite('S7', 'other'); Commit();
        exit(Refused(Row));
    end;

    procedure TwoOwnModifiesUnchangedWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S8', Row); Row.Stamp := 1; Row.Modify(false); Row.Stamp := 2; Row.Modify(false);
        OtherWrite('S8', 'other'); Commit(); UnchangedWrite('S8');
        exit(WriteStale(Row));
    end;

    procedure TwoOwnModifiesRefused(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S9', Row); Row.Stamp := 1; Row.Modify(false); Row.Stamp := 2; Row.Modify(false);
        OtherWrite('S9', 'other'); Commit();
        exit(Refused(Row));
    end;

    procedure OwnRenameUnchangedWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('R1', Row); Row.Rename('R2');
        OtherWrite('R2', 'other'); Commit(); UnchangedWrite('R2');
        exit(WriteStale(Row));
    end;

    procedure OwnRenameRefused(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('R3', Row); Row.Rename('R4');
        OtherWrite('R4', 'other'); Commit();
        exit(Refused(Row));
    end;

    procedure OwnModifyAfterOtherWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('M1', Row); OtherWrite('M1', 'mid'); Row.Stamp := 1; Row.Modify(false);
        OtherWrite('M1', 'other'); Commit(); UnchangedWrite('M1');
        exit(WriteStale(Row));
    end;

    procedure GetBufferOwnModifyUnchangedWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('G1', Row); Commit(); Clear(Row); Row.Get('G1'); Row.Stamp := 1; Row.Modify(false);
        OtherWrite('G1', 'other'); Commit(); UnchangedWrite('G1');
        exit(WriteStale(Row));
    end;

    procedure GetBufferOwnModifyRefused(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('G2', Row); Commit(); Clear(Row); Row.Get('G2'); Row.Stamp := 1; Row.Modify(false);
        OtherWrite('G2', 'other'); Commit();
        exit(Refused(Row));
    end;

    procedure InsertOnlyOtherWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S1', Row);
        OtherWrite('S1', 'other'); Commit(); OtherWrite('S1', 'other');
        exit(WriteStale(Row));
    end;

    procedure InsertOnlyRefused(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('S4', Row);
        OtherWrite('S4', 'other'); Commit();
        exit(Refused(Row));
    end;
}
"#;

#[test]
fn a_stale_buffer_whose_version_came_from_its_own_write_follows_the_insert_rule() {
    // record/crud/SbStaleOwnModify.al (al-runner issue 5823): the variable's own write in the transaction the last
    // Commit closed (Modify(false) :132-178, Modify(true) :181-213, two Modifies :216-248, Rename :268-298, after another
    // variable's change :301-319, and a Get buffer's own Modify :410-448) makes the stale buffer follow the Insert-buffer rule.
    let run = |p: &str| text(al_testkit::run_in(OWN, "T", p));
    for p in [
        "OwnModifyOtherWrite",
        "OwnModifyUnchangedWrite",
        "OwnModifyTrueUnchangedWrite",
        "TwoOwnModifiesUnchangedWrite",
        "OwnRenameUnchangedWrite",
        "OwnModifyAfterOtherWrite",
        "GetBufferOwnModifyUnchangedWrite",
        "InsertOnlyOtherWrite",
    ] {
        assert_eq!(run(p), "ok|start|5", "{p}");
    }
    for p in [
        "OwnModifyRefused",
        "OwnModifyTrueRefused",
        "TwoOwnModifiesRefused",
        "OwnRenameRefused",
        "GetBufferOwnModifyRefused",
        "InsertOnlyRefused",
    ] {
        assert_eq!(run(p), "DB:RecordChanged|other|0", "{p}");
    }
}

// al-runner issue 5913 (reporter's real-BC repro, BC 29.0.54011.55407, 8/8 green; assumption stale-get-buffer-in-write-transaction
// until writer SF's pin lands): a buffer that read the row by Get or GetBySystemId in the transaction that wrote that version,
// before the Commit, follows the Insert-buffer rule like the buffer that wrote it.
const GET_TX: &str = r#"
table 50120 "Repro Stale Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Note; Text[30]) { } field(3; Qty; Integer) { } field(4; Stamp; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 50121 T
{
    local procedure InsertRowInto(No: Code[20]; var Row: Record "Repro Stale Row")
    begin
        Row.Init(); Row."No." := No; Row.Note := 'start'; Row.Insert(true);
    end;

    local procedure InsertRow(No: Code[20])
    var Row: Record "Repro Stale Row";
    begin
        InsertRowInto(No, Row);
    end;

    local procedure OtherWrite(No: Code[20]; NewNote: Text[30])
    var Other: Record "Repro Stale Row";
    begin
        Other.Get(No); Other.Note := NewNote; Other.Modify(false);
    end;

    local procedure LockedGet(No: Code[20])
    var Other: Record "Repro Stale Row";
    begin
        Other.LockTable(); Other.Get(No);
    end;

    local procedure WriteStale(var Row: Record "Repro Stale Row"): Text
    var Stored: Record "Repro Stale Row";
    begin
        Row.Qty := 5; Row.Modify(false);
        Stored.Get(Row."No.");
        exit('ok|' + Stored.Note + '|' + Format(Stored.Qty));
    end;

    local procedure Refused(var Row: Record "Repro Stale Row"): Text
    var Stored: Record "Repro Stale Row";
    begin
        Row.Qty := 5;
        asserterror Row.Modify(false);
        Stored.Get(Row."No.");
        exit(GetLastErrorCode() + '|' + Stored.Note + '|' + Format(Stored.Qty));
    end;

    procedure GetOtherWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('G1'); Row.Get('G1'); OtherWrite('G1', 'other'); Commit(); OtherWrite('G1', 'later');
        exit(WriteStale(Row));
    end;

    procedure OwnInsertModifyGetOtherWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRowInto('G2', Row); Row.Stamp := 1; Row.Modify(false); Row.Get('G2');
        OtherWrite('G2', 'other'); Commit(); OtherWrite('G2', 'later');
        exit(WriteStale(Row));
    end;

    procedure GetLockTableGet(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('G3'); Row.Get('G3'); OtherWrite('G3', 'other'); Commit(); LockedGet('G3');
        exit(WriteStale(Row));
    end;

    procedure GetBySystemIdLockTableGet(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRowInto('G4', Row); Row.Stamp := 1; Row.Modify(false); Row.GetBySystemId(Row.SystemId);
        OtherWrite('G4', 'other'); Commit(); LockedGet('G4');
        exit(WriteStale(Row));
    end;

    procedure GetBySystemIdOtherWrite(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRowInto('G5', Row); Row.Stamp := 1; Row.Modify(false); Row.GetBySystemId(Row.SystemId);
        OtherWrite('G5', 'other'); Commit(); OtherWrite('G5', 'later');
        exit(WriteStale(Row));
    end;

    procedure GetNothingRefused(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('G7'); Row.Get('G7'); OtherWrite('G7', 'other'); Commit();
        exit(Refused(Row));
    end;

    procedure GetAfterCommitRefused(): Text
    var Row: Record "Repro Stale Row";
    begin
        InsertRow('G8'); Commit(); Row.Get('G8'); OtherWrite('G8', 'other'); Commit(); OtherWrite('G8', 'later');
        exit(Refused(Row));
    end;
}
"#;

#[test]
fn a_stale_buffer_read_by_get_in_the_writing_transaction_follows_the_insert_rule() {
    // Pinned by corpus:"LT SB Stale Own Modify"/SF_GetInInsertTx_OtherWriteCommit_OtherChangedWrite, corpus:"LT SB Stale Own Modify"/SF_OwnModifyThenGet_OtherWriteCommit_OtherChangedWrite, corpus:"LT SB Stale Own Modify"/SF_GetInInsertTx_OtherWriteCommit_LockTableGet, corpus:"LT SB Stale Own Modify"/SF_OwnModifyThenGetBySystemId_OtherWriteCommit_LockTableGet, corpus:"LT SB Stale Own Modify"/SF_OwnModifyThenGetBySystemId_OtherWriteCommit_OtherChangedWrite, corpus:"LT SB Stale Own Modify"/SF_FindFirstInInsertTx_OtherWriteCommit_OtherChangedWrite, corpus:"LT SB Stale Own Modify"/SF_GetInInsertTx_OtherWriteCommit_UnchangedWrite, corpus:"LT SB Stale Own Modify"/SF_GetInInsertTx_OtherWriteCommit_NothingAfter, corpus:"LT SB Stale Own Modify"/SF_GetInInsertTx_OtherWriteCommit_PlainGet, corpus:"LT SB Stale Own Modify"/SF_GetInInsertTx_Delete_OtherWriteCommit_OtherChangedWrite (the SF_ tests).
    let run = |p: &str| text(al_testkit::run_in(GET_TX, "T", p));
    for p in [
        "GetOtherWrite",
        "OwnInsertModifyGetOtherWrite",
        "GetLockTableGet",
        "GetBySystemIdLockTableGet",
        "GetBySystemIdOtherWrite",
    ] {
        assert_eq!(run(p), "ok|start|5", "{p}");
    }
    // The controls: nothing between the Commit and the stale Modify, and a Get after the Insert's Commit (RU_Stale_GetBuffer_*).
    for p in ["GetNothingRefused", "GetAfterCommitRefused"] {
        assert_eq!(run(p), "DB:RecordChanged|other|0", "{p}");
    }
}
