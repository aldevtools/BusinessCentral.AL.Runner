// The served shapes and the readers of their marks.
codeunit 50631 "NDD Tests"
{
    Subtype = Test;

    // The served shape: the reporter's repro (AutoRollback, Record Insert twice, the test ends).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A1_AutoRollback_RecordDupAtEnd()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'A1';
        R.Insert();
        R.Insert();
    end;

    // Reader of the rollback: the next test (default model) finds no row.
    [Test]
    procedure A2_NextTestFindsNoRowOfA1()
    var
        R: Record "NDD Row";
    begin
        if R.Get('A1') then
            Error('row A1 still there');
        if not R.IsEmpty() then
            Error('rows left');
    end;

    // Other source of the deferred duplicate: a RecordRef Insert.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A3_AutoRollback_RecordRefDupAtEnd()
    var
        R: Record "NDD Row";
        RR: RecordRef;
    begin
        R.Code := 'A3';
        R.Insert();
        RR.GetTable(R);
        RR.Insert();
    end;

    // Other source: the duplicate Insert in a helper procedure of another codeunit.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A4_AutoRollback_HelperDupAtEnd()
    var
        Helper: Codeunit "NDD Helper";
    begin
        Helper.InsertTwice('A4');
    end;

    // A Commit that CommitBehavior Ignore ignores, then the end.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A5_AutoRollback_DupThenIgnoredCommitAtEnd()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'A5';
        R.Insert();
        R.Insert();
        CommitIgnored();
    end;

    // The code of the Commit error under AutoRollback (served in every state).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B2_AutoRollback_DupThenCommit_Code()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'B2';
        R.Insert();
        R.Insert();
        asserterror Commit();
        if GetLastErrorCode() <> 'TestExplicitCommitNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    // Nothing written: the same code (served).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B3_AutoRollback_Commit_Code()
    begin
        asserterror Commit();
        if GetLastErrorCode() <> 'TestExplicitCommitNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    // A CommitBehavior Error callee with a deferred duplicate: the same code (served).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B7_AutoRollback_DupThenCommitUnderError_Code()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'B7';
        R.Insert();
        R.Insert();
        asserterror CommitUnderError();
        if GetLastErrorCode() <> 'TestExplicitCommitNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    // A SQL-range Date deferred instead of a duplicate key, then Commit: the same code (served).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B8_AutoRollback_SqlRangeDateThenCommit_Code()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'B8';
        R.Day := DMY2Date(1, 1, 1700);
        R.Insert();
        asserterror Commit();
        if GetLastErrorCode() <> 'TestExplicitCommitNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    // A plain Insert of a new key, then Commit: the same code (served).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B9_AutoRollback_PlainInsertThenCommit_Code()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'B9';
        R.Insert();
        asserterror Commit();
        if GetLastErrorCode() <> 'TestExplicitCommitNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    // A plain Insert, the Commit one frame down: the same code (served).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B10_AutoRollback_PlainInsertThenCommitInCallee_Code()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'B10';
        R.Insert();
        asserterror CommitInCallee();
        if GetLastErrorCode() <> 'TestExplicitCommitNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    // A Commit in a TryFunction: the TryFunction returns false, the same code (served).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B11_AutoRollback_CommitInTryFunction_Code()
    begin
        if TryCommit() then
            Error('TryCommit returned true');
        if GetLastErrorCode() <> 'TestExplicitCommitNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    // A Commit in Codeunit.Run: Run returns false, the same code (served).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B12_AutoRollback_CommitInCodeunitRun_Code()
    begin
        if Codeunit.Run(Codeunit::"NDD Committer") then
            Error('Codeunit.Run returned true');
        if GetLastErrorCode() <> 'TestExplicitCommitNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryCommit()
    begin
        Commit();
    end;

    local procedure CommitInCallee()
    begin
        Commit();
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure CommitUnderError()
    begin
        Commit();
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure CommitIgnored()
    begin
        Commit();
    end;
}

// Shapes that keep main's result; an own codeunit, so no refused test of another codeunit flags them.
codeunit 50633 "NDD Main Tests"
{
    Subtype = Test;

    // The test fails with its own error while the duplicate is deferred: main's failure path.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A6_AutoRollback_DupThenOwnError()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'A6';
        R.Insert();
        R.Insert();
        Error('own error A6');
    end;

    // A declared handler that never runs: main's failure path.
    [Test]
    [HandlerFunctions('NeverMessage')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A8_AutoRollback_DupWithUnusedHandler()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'A8';
        R.Insert();
        R.Insert();
    end;

    // The default model: the end raises the duplicate (main).
    [Test]
    procedure A9_Default_DupAtEnd()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'A9';
        R.Insert();
        R.Insert();
    end;

    // An explicit AutoCommit: the same as the default.
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure B1_AutoCommit_DupAtEnd()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'B1';
        R.Insert();
        R.Insert();
    end;

    // A reader of the text only: stays clean.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B4_AutoRollback_Commit_TextOnly()
    begin
        asserterror Commit();
        if GetLastErrorText() <> 'Tests cannot call the Commit function if TransactionModel property is set to AutoRollback.' then
            Error('text %1', GetLastErrorText());
    end;

    // A read after the duplicate under AutoRollback raises it (main).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B5_AutoRollback_DupThenRead()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'B5';
        R.Insert();
        R.Insert();
        asserterror R.Count();
        if GetLastErrorText() <> 'The record in table NDD Row already exists. Identification fields and values: Code=''B5''' then
            Error('text %1', GetLastErrorText());
    end;

    // TransactionModel None: the first Insert fails (main).
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure B6_None_Insert()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'B6';
        asserterror R.Insert();
        if GetLastErrorCode() <> 'DB:BWTMissing' then
            Error('code %1', GetLastErrorCode());
    end;

    [MessageHandler]
    procedure NeverMessage(Msg: Text[1024])
    begin
    end;
}

// The refusal that stays, alone in its codeunit.
codeunit 50634 "NDD Refused Tests"
{
    Subtype = Test;

    // The other deferred kind: a Date its SQL column cannot hold (refused, as on main).
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A7_AutoRollback_SqlRangeDateAtEnd()
    var
        R: Record "NDD Row";
    begin
        R.Code := 'A7';
        R.Day := DMY2Date(1, 1, 1700);
        R.Insert();
    end;
}

codeunit 50632 "NDD Helper"
{
    procedure InsertTwice(RowKey: Code[20])
    var
        R: Record "NDD Row";
    begin
        R.Code := RowKey;
        R.Insert();
        R.Insert();
    end;
}

codeunit 50635 "NDD Committer"
{
    trigger OnRun()
    begin
        Commit();
    end;
}
