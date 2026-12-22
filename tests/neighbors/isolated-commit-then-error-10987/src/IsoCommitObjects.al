// An isolated event's subscriber that commits and then raises (al-runner issue 10987). The rule (corpus PR 2400,
// CommitThenError_RowsAfterTheEvent; corpus PR 2405 (merged, not yet pinned), the H cells): the error undoes the writes since the last Commit
// and every Commit is durable, wherever the Commit runs: two commits, a commit in a procedure the subscriber calls, a rollback
// after the commit, a commit in a nested isolated event. The control without the error keeps both rows.
table 77100 "NB IsoCommit Row"
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { } }
}

codeunit 77101 "NB IsoCommit Publisher"
{
    procedure Raise(Shape: Integer)
    begin
        OnIsolated(Shape);
    end;

    procedure RaiseInner()
    begin
        OnInner();
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnIsolated(Shape: Integer)
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnInner()
    begin
    end;
}

codeunit 77102 "NB IsoCommit Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB IsoCommit Publisher", 'OnIsolated', '', false, false)]
    local procedure Work(Shape: Integer)
    var
        Publisher: Codeunit "NB IsoCommit Publisher";
    begin
        case Shape of
            1, 2:
                begin
                    Put(1);
                    Commit();
                    Put(2);
                    if Shape = 1 then
                        Error('fails');
                end;
            3:
                begin
                    Put(1);
                    Commit();
                    Put(2);
                    Commit();
                    Put(3);
                    Error('fails');
                end;
            4:
                begin
                    Put(1);
                    CommitHere();
                    Put(2);
                    Error('fails');
                end;
            5:
                begin
                    Put(1);
                    Commit();
                    Put(2);
                    asserterror Error('inner');
                    Put(3);
                    Error('fails');
                end;
            6:
                begin
                    Publisher.RaiseInner();
                    Put(3);
                    Error('fails');
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB IsoCommit Publisher", 'OnInner', '', false, false)]
    local procedure Inner()
    begin
        Put(1);
        Commit();
        Put(2);
        Error('inner fails');
    end;

    local procedure Put(No: Integer)
    var
        Row: Record "NB IsoCommit Row";
    begin
        Row."No." := No;
        Row.Insert();
    end;

    local procedure CommitHere()
    begin
        Commit();
    end;
}
