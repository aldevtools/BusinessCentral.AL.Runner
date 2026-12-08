
// The refill's OnFindRecord('=>') finds nothing (days 1 to 20 from the SetValue on, the part on day 30): head refuses.
codeunit 51531 "NBX Find Nothing"
{
    Subtype = Test;

    [Test]
    procedure FindNothing_ExtPart_Refused()
    var
        HostRow: Record "NBX Host Row";
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Walker.SetLastDay(60);
        Host.OpenEdit();
        Log.Take();
        Walker.SetLastDay(20);
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Seen += ' close=' + Log.Take();
        Error('%1', Seen);
    end;
}

// The host's Next after the refill, whose OnAfterGetRecord asks the part's Update again: head refuses.
codeunit 51532 "NBX Host Next"
{
    Subtype = Test;

    [Test]
    procedure HostNext_AfterRefill_ExtPart_Refused()
    var
        HostRow: Record "NBX Host Row";
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Walker.SetLastDay(60);
        Host.OpenEdit();
        Log.Take();
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Seen += ' H' + Format(Host.Next()) + ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        Host.Close();
        Seen += ' close=' + Log.Take();
        Error('%1', Seen);
    end;
}
