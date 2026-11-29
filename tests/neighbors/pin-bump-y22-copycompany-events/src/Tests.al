// One test per neighbor shape of the Company insert events of Database.CopyCompany (assumption
// copycompany-company-insert-events). Each copies its own source company in a Codeunit.Run and drops both companies.
codeunit 50470 "NB CY Tests"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB CY Helper";
        SourceTok: Label 'NB CY Src', Locked = true;
        DestinationTok: Label 'NB CY Dst', Locked = true;

    local procedure Prepare()
    var
        Log: Record "NB CY Log";
    begin
        Helper.DropCompany(DestinationTok);
        Helper.DropCompany('NB CY Nested');
        Helper.MakeSource(SourceTok);
        Log.DeleteAll();
        Commit();
    end;

    local procedure Finish()
    begin
        Helper.DropCompany(SourceTok);
        Helper.DropCompany(DestinationTok);
        Helper.DropCompany('NB CY Nested');
        Commit();
    end;

    local procedure Check(Name: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected [%2] but was [%3]', Name, Expected, Actual);
    end;

    local procedure CopyWithBefore(Mode: Text; var Result: Text): Text
    var
        Subs: Codeunit "NB CY Before Subs";
    begin
        Prepare();
        Subs.SetMode(Mode);
        BindSubscription(Subs);
        if Helper.CopyIt(SourceTok, DestinationTok) then
            Result := 'ok'
        else
            Result := GetLastErrorText();
        UnbindSubscription(Subs);
        exit(Subs.GetLog());
    end;

    local procedure CopyWithAfter(Mode: Text; var Result: Text): Text
    var
        Subs: Codeunit "NB CY After Subs";
    begin
        Prepare();
        Subs.SetMode(Mode);
        BindSubscription(Subs);
        if Helper.CopyIt(SourceTok, DestinationTok) then
            Result := 'ok'
        else
            Result := GetLastErrorText();
        UnbindSubscription(Subs);
        exit(Subs.GetLog());
    end;

    [Test]
    procedure NoSubscriber_Copies()
    var
        Destination: Record Company;
    begin
        Prepare();
        Check('copy', Format(Helper.CopyIt(SourceTok, DestinationTok)), 'Yes');
        Check('exists', Format(Destination.Get(DestinationTok)), 'Yes');
        Check('rows', Format(Helper.DestinationRows(DestinationTok)), '1');
        Finish();
    end;

    [Test]
    procedure Before_InMemory_LogsBeforeThenAfter()
    var
        Result: Text;
    begin
        Check('log', CopyWithBefore('', Result), 'before NB CY Dst Yes Yes;after NB CY Dst Yes No;');
        Check('copy', Result, 'ok');
        Check('rows', Format(Helper.DestinationRows(DestinationTok)), '1');
        Finish();
    end;

    [Test]
    procedure Before_SetsDisplayName_Kept()
    var
        Destination: Record Company;
        Result: Text;
    begin
        CopyWithBefore('set', Result);
        Check('copy', Result, 'ok');
        Destination.Get(DestinationTok);
        Check('display name', Destination."Display Name", 'NB set in before');
        Finish();
    end;

    [Test]
    procedure Before_Error_NoCompany()
    var
        Destination: Record Company;
        Result: Text;
    begin
        Check('log', CopyWithBefore('before error', Result), 'before NB CY Dst Yes Yes;');
        Check('copy', Result, 'NB before error');
        Check('exists', Format(Destination.Get(DestinationTok)), 'No');
        Finish();
    end;

    [Test]
    procedure Before_ReadsDestinationRows()
    var
        Result: Text;
    begin
        CopyWithBefore('read rows', Result);
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure Before_ReadsCompanyTable()
    var
        Result: Text;
    begin
        CopyWithBefore('read company', Result);
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure Before_WritesATable()
    var
        Result: Text;
    begin
        CopyWithBefore('write log', Result);
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure Before_Commits()
    var
        Result: Text;
    begin
        CopyWithBefore('commit', Result);
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure Before_SetsBusinessProfileId()
    var
        Result: Text;
    begin
        CopyWithBefore('set profile', Result);
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure Before_SetsName()
    var
        Result: Text;
    begin
        CopyWithBefore('set name', Result);
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure After_NameOnly()
    var
        Result: Text;
    begin
        Check('log', CopyWithAfter('name only', Result), 'after NB CY Dst;');
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure After_ReadsRunTrigger()
    var
        Result: Text;
    begin
        Check('log', CopyWithAfter('run trigger', Result), 'after NB CY Dst Yes;');
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure After_WritesATable()
    var
        Log: Record "NB CY Log";
        Result: Text;
    begin
        CopyWithAfter('write log', Result);
        Check('copy', Result, 'ok');
        Log.FindFirst();
        Check('log row', Log.Line, 'after NB CY Dst');
        Finish();
    end;

    [Test]
    procedure After_Error_NoCompany()
    var
        Destination: Record Company;
        Result: Text;
    begin
        CopyWithAfter('after error', Result);
        Check('copy', Result, 'NB after error');
        Check('exists', Format(Destination.Get(DestinationTok)), 'No');
        Check('rows', Format(Helper.DestinationRows(DestinationTok)), '0');
        Finish();
    end;

    [Test]
    procedure After_NestedCompanyInsert_OwnRunTrigger()
    var
        Result: Text;
    begin
        Check('log', CopyWithAfter('nested', Result), 'nested No;');
        Check('copy', Result, 'ok');
        Finish();
    end;

    [Test]
    procedure After_NoRunTriggerParameter()
    var
        Subs: Codeunit "NB CY After No Param";
    begin
        Prepare();
        BindSubscription(Subs);
        Check('copy', Format(Helper.CopyIt(SourceTok, DestinationTok)), 'Yes');
        UnbindSubscription(Subs);
        Check('log', Subs.GetLog(), 'after NB CY Dst;');
        Finish();
    end;
}
