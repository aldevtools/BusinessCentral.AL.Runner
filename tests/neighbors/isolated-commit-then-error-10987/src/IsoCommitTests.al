codeunit 77103 "NB IsoCommit Tests"
{
    Subtype = Test;

    local procedure Rows(Shape: Integer): Text
    var
        Publisher: Codeunit "NB IsoCommit Publisher";
        Row: Record "NB IsoCommit Row";
    begin
        Row.DeleteAll();
        Commit();
        ClearLastError();
        Publisher.Raise(Shape);
        exit(Format(Row.Get(1)) + Format(Row.Get(2)) + Format(Row.Get(3)) + Format(Row.Count()) + ' ' + GetLastErrorText());
    end;

    local procedure Check(Shape: Integer; Expected: Text)
    var
        Got: Text;
    begin
        Got := Rows(Shape);
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;

    [Test]
    procedure CommitThenErrorKeepsTheCommittedRow()
    begin
        Check(1, 'YesNoNo1 fails');
    end;

    [Test]
    procedure CommitWithoutErrorKeepsBothRows()
    begin
        Check(2, 'YesYesNo2 ');
    end;

    [Test]
    procedure TwoCommitsThenErrorKeepBothCommits()
    begin
        Check(3, 'YesYesNo2 fails');
    end;

    [Test]
    procedure CommitInACalledProcedureKeepsTheCommittedRow()
    begin
        Check(4, 'YesNoNo1 fails');
    end;

    [Test]
    procedure RollbackAfterTheCommitKeepsTheCommittedRow()
    begin
        Check(5, 'YesNoNo1 fails');
    end;

    [Test]
    procedure NestedIsolatedEventKeepsTheInnerCommit()
    begin
        Check(6, 'YesNoNo1 fails');
    end;
}
