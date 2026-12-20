codeunit 77005 "NB TxEnd Tests"
{
    Subtype = Test;

    [Test]
    procedure AssertErrorInALoopRollsBackTheInsert()
    var
        R: Record "NB TxEnd Row";
        i: Integer;
    begin
        for i := 1 to 2 do begin
            R.Id := 10 + i;
            R.Insert();
            asserterror begin
                R.Note := 'x';
                R.Modify();
                Error('undone');
            end;
        end;
        if R.Get(11) or R.Get(12) then
            Error('the asserterror must roll back the inserts');
        if GetLastErrorText() <> 'undone' then
            Error('last error: %1', GetLastErrorText());
    end;

    [Test]
    procedure FailedGuardedRunRollsBackItsInsert()
    var
        R: Record "NB TxEnd Row";
    begin
        if Codeunit.Run(Codeunit::"NB TxEnd Failer") then
            Error('the run must fail');
        if R.Get(2) then
            Error('the failed run must roll back its insert');
    end;

    [Test]
    procedure GuardedRunThatFailsAtItsCommitRollsBack()
    var
        R: Record "NB TxEnd Row";
    begin
        R.Id := 3;
        R.Insert();
        Commit();
        if Codeunit.Run(Codeunit::"NB TxEnd Doubler") then
            Error('the run must fail at its commit');
        if R.Get(4) then
            Error('the failed commit must roll back the run''s insert');
        if not R.Get(3) then
            Error('the committed row must stay');
    end;

    [Test]
    procedure FailingIsolatedSubscriberIsRolledBack()
    var
        Publisher: Codeunit "NB TxEnd Publisher";
        R: Record "NB TxEnd Row";
    begin
        Publisher.Raise(true);
        if R.Get(5) then
            Error('the failing subscriber''s insert must be rolled back');
        Publisher.Raise(false);
        if not R.Get(6) then
            Error('the succeeding subscriber''s insert must stay');
    end;

    [Test]
    procedure TemporaryRowSurvivesAnAssertErrorRollback()
    var
        T: Record "NB TxEnd Row" temporary;
    begin
        T.Id := 7;
        T.Insert();
        asserterror Error('undone');
        if not T.Get(7) then
            Error('a temporary row is not rolled back');
    end;
}
