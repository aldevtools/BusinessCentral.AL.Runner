// One test per neighbor shape of the Company insert events of Database.CopyCompany (assumption
// copycompany-company-insert-events). Each copies its own source company in a Codeunit.Run and drops both companies.
codeunit 50470 "NB CY Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB CY Steps";
        DestinationTok: Label 'NB CY Dst', Locked = true;

    [Test]
    procedure NoSubscriber_Copies()
    var
        Destination: Record Company;
    begin
        Steps.Prepare();
        Steps.Check('copy', Format(Steps.CopyPlain()), 'Yes');
        Steps.Check('exists', Format(Destination.Get(DestinationTok)), 'Yes');
        Steps.Check('rows', Format(Steps.DestinationRows()), '1');
        Steps.Finish();
    end;

    [Test]
    procedure Before_InMemory_LogsBeforeThenAfter()
    var
        Result: Text;
    begin
        Steps.Check('log', Steps.CopyWithBefore('', Result), 'before NB CY Dst Yes Yes;after NB CY Dst Yes No;');
        Steps.Check('copy', Result, 'ok');
        Steps.Check('rows', Format(Steps.DestinationRows()), '1');
        Steps.Finish();
    end;

    [Test]
    procedure Before_SetsDisplayName_Kept()
    var
        Destination: Record Company;
        Result: Text;
    begin
        Steps.CopyWithBefore('set', Result);
        Steps.Check('copy', Result, 'ok');
        Destination.Get(DestinationTok);
        Steps.Check('display name', Destination."Display Name", 'NB set in before');
        Steps.Finish();
    end;

    [Test]
    procedure Before_Error_NoCompany()
    var
        Destination: Record Company;
        Result: Text;
    begin
        Steps.Check('log', Steps.CopyWithBefore('before error', Result), 'before NB CY Dst Yes Yes;');
        Steps.Check('copy', Result, 'NB before error');
        Steps.Check('exists', Format(Destination.Get(DestinationTok)), 'No');
        Steps.Finish();
    end;

    [Test]
    procedure After_NameOnly()
    var
        Result: Text;
    begin
        Steps.Check('log', Steps.CopyWithAfter('name only', Result), 'after NB CY Dst;');
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;

    [Test]
    procedure After_ReadsRunTrigger()
    var
        Result: Text;
    begin
        Steps.Check('log', Steps.CopyWithAfter('run trigger', Result), 'after NB CY Dst Yes;');
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;

    [Test]
    procedure After_WritesATable()
    var
        Log: Record "NB CY Log";
        Result: Text;
    begin
        Steps.CopyWithAfter('write log', Result);
        Steps.Check('copy', Result, 'ok');
        Log.FindFirst();
        Steps.Check('log row', Log.Line, 'after NB CY Dst');
        Steps.Finish();
    end;

    [Test]
    procedure After_Error_NoCompany()
    var
        Destination: Record Company;
        Result: Text;
    begin
        Steps.CopyWithAfter('after error', Result);
        Steps.Check('copy', Result, 'NB after error');
        Steps.Check('exists', Format(Destination.Get(DestinationTok)), 'No');
        Steps.Finish();
    end;

    [Test]
    procedure After_NestedCompanyInsert_OwnRunTrigger()
    var
        Result: Text;
    begin
        Steps.Check('log', Steps.CopyWithAfter('nested', Result), 'nested No;');
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;

    [Test]
    procedure After_NoRunTriggerParameter()
    var
        Subs: Codeunit "NB CY After No Param";
    begin
        Steps.Prepare();
        BindSubscription(Subs);
        Steps.Check('copy', Format(Steps.CopyPlain()), 'Yes');
        UnbindSubscription(Subs);
        Steps.Check('log', Subs.GetLog(), 'after NB CY Dst;');
        Steps.Finish();
    end;
}

// A shape the probe does not measure, in a codeunit of its own: its refusal stops no other test.
codeunit 50471 "NB CY Before Reads Rows"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB CY Steps";

    [Test]
    procedure Before_ReadsDestinationRows()
    var
        Result: Text;
    begin
        Steps.CopyWithBefore('read rows', Result);
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;
}

// A shape the probe does not measure, in a codeunit of its own: its refusal stops no other test.
codeunit 50472 "NB CY Before Reads Company"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB CY Steps";

    [Test]
    procedure Before_ReadsCompanyTable()
    var
        Result: Text;
    begin
        Steps.CopyWithBefore('read company', Result);
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;
}

// A shape the probe does not measure, in a codeunit of its own: its refusal stops no other test.
codeunit 50473 "NB CY Before Writes"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB CY Steps";

    [Test]
    procedure Before_WritesATable()
    var
        Result: Text;
    begin
        Steps.CopyWithBefore('write log', Result);
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;
}

// A shape the probe does not measure, in a codeunit of its own: its refusal stops no other test.
codeunit 50474 "NB CY Before Commits"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB CY Steps";

    [Test]
    procedure Before_Commits()
    var
        Result: Text;
    begin
        Steps.CopyWithBefore('commit', Result);
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;
}

// A shape the probe does not measure, in a codeunit of its own: its refusal stops no other test.
codeunit 50475 "NB CY Before Sets Profile"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB CY Steps";

    [Test]
    procedure Before_SetsBusinessProfileId()
    var
        Result: Text;
    begin
        Steps.CopyWithBefore('set profile', Result);
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;
}

// A shape the probe does not measure, in a codeunit of its own: its refusal stops no other test.
codeunit 50476 "NB CY Before Sets Name"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB CY Steps";

    [Test]
    procedure Before_SetsName()
    var
        Result: Text;
    begin
        Steps.CopyWithBefore('set name', Result);
        Steps.Check('copy', Result, 'ok');
        Steps.Finish();
    end;
}
