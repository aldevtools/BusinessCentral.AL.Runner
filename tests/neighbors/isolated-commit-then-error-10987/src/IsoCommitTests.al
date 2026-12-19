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
    procedure TwoCommitsThenErrorKeepMainsAnswer()
    begin
        Check(3, 'NoNoNo0 fails');
    end;

    [Test]
    procedure CommitInACalledProcedureKeepsMainsAnswer()
    begin
        Check(4, 'NoNoNo0 fails');
    end;

    [Test]
    procedure RollbackAfterTheCommitKeepsMainsAnswer()
    begin
        Check(5, 'NoNoNo0 fails');
    end;

    [Test]
    procedure NestedIsolatedEventKeepsMainsAnswer()
    begin
        Check(6, 'NoNoNo0 fails');
    end;
}
