// The transaction ends the record events report (al-runner issue 10894 part 3) run through the paths the change touched:
// the asserterror rollback (its open statements are closed first now), a failed guarded run, a guarded run that fails at its
// commit (RollbackBy::FailedCommit, read as before everywhere but the events), an isolated subscriber that raises (its restore
// is a named function now), and the writes of a temporary record. Without recordEvents nothing AL sees changes: main's results.

table 77000 "NB TxEnd Row"
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[20]) { } }
    keys { key(PK; Id) { } }
}

codeunit 77001 "NB TxEnd Failer"
{
    trigger OnRun()
    var
        R: Record "NB TxEnd Row";
    begin
        R.Id := 2;
        R.Insert();
        Error('run fails');
    end;
}

codeunit 77002 "NB TxEnd Doubler"
{
    trigger OnRun()
    var
        R: Record "NB TxEnd Row";
    begin
        R.Id := 4;
        R.Insert();
        R.Id := 3;
        R.Insert();
    end;
}

codeunit 77003 "NB TxEnd Publisher"
{
    procedure Raise(Fail: Boolean)
    begin
        OnWork(Fail);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnWork(Fail: Boolean)
    begin
    end;
}

codeunit 77004 "NB TxEnd Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB TxEnd Publisher", 'OnWork', '', false, false)]
    local procedure DoWork(Fail: Boolean)
    var
        R: Record "NB TxEnd Row";
    begin
        if Fail then begin
            R.Id := 5;
            R.Insert();
            Error('subscriber fails');
        end;
        R.Id := 6;
        R.Insert();
    end;
}
