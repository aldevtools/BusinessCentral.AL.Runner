// al-runner issue 9980: a test codeunit refused in its OnRun trigger after the trigger made a number sequence (the shape of
// "LT DO Confirm", corpus PR 1783). What it left in number sequences and isolated storage is not known. Each later codeunit
// is one reader shape: a run that makes no NumberSequence or IsolatedStorage call runs; every other reader keeps main's
// refusal.

table 59800 "RC Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59800 "RC Refused Writer"
{
    // The writer: makes a number sequence, commits, then a Confirm outside a test method stops it.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "RC Row";
    begin
        NumberSequence.Insert('RC59800');
        Commit();
        if Confirm('go on?') then;
        Row.K := 'ONRUN';
        Row.Insert();
    end;

    [Test]
    procedure W_RunsAfterItsOnRun()
    begin
    end;
}

codeunit 59801 "RC Reader No Call"
{
    // Names the writer's sequence in its static reach and never calls it.
    Subtype = Test;

    [Test]
    procedure R1_NamesTheSequenceAndNeverCallsIt()
    var
        Calls: Boolean;
    begin
        if Calls then
            if NumberSequence.Exists('RC59800') then
                Error('the sequence is there');
    end;
}

codeunit 59802 "RC Reader Plain"
{
    // Reaches no storage, statically or at run time (main runs it too).
    Subtype = Test;

    [Test]
    procedure R2_ReachesNoStorage()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}

codeunit 59803 "RC Reader Sequence"
{
    Subtype = Test;

    [Test]
    procedure R3_CallsNumberSequenceOfAnotherName()
    begin
        if NumberSequence.Exists('RC59803') then
            Error('another sequence is there');
    end;
}

codeunit 59804 "RC Reader Storage"
{
    Subtype = Test;

    [Test]
    procedure R4_CallsIsolatedStorage()
    begin
        if IsolatedStorage.Contains('RC59804', DataScope::Module) then
            Error('a key is there');
    end;
}

codeunit 59805 "RC Reader Table"
{
    // Reads the table the writer's OnRun writes after the refusal point: the table rule, unchanged.
    Subtype = Test;

    [Test]
    procedure R5_ReadsTheWritersTable()
    var
        Row: Record "RC Row";
    begin
        if not Row.IsEmpty() then
            Error('a row is there');
    end;
}

codeunit 59806 "RC Reader Handler"
{
    // The storage call runs in a handler function of the test.
    Subtype = Test;

    [MessageHandler]
    procedure TakesInHandler(Msg: Text[1024])
    begin
        if NumberSequence.Exists('RC59806') then
            Error('a sequence is there');
    end;

    [Test]
    [HandlerFunctions('TakesInHandler')]
    procedure R6_CallsNumberSequenceInAHandler()
    begin
        Message('call');
    end;
}

codeunit 59807 "RC Reader OnRun"
{
    // The storage call runs in the reader's own OnRun trigger.
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('RC59807') then;
    end;

    [Test]
    procedure R7_CallsNumberSequenceInItsOnRun()
    begin
    end;
}

codeunit 59808 "RC Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnAsk()
    begin
    end;
}

codeunit 59809 "RC Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RC Publisher", 'OnAsk', '', false, false)]
    local procedure AskStorage()
    begin
        if IsolatedStorage.Contains('RC59809', DataScope::Module) then;
    end;
}

codeunit 59810 "RC Reader Event"
{
    // The storage call runs in an event subscriber the test raises.
    Subtype = Test;

    [Test]
    procedure R8_CallsIsolatedStorageInASubscriber()
    var
        Publisher: Codeunit "RC Publisher";
    begin
        Publisher.OnAsk();
    end;
}

codeunit 59811 "RC Try Next"
{
    trigger OnRun()
    begin
        if NumberSequence.Next('RC59811') = 0 then;
    end;
}

codeunit 59812 "RC Reader Failed Call"
{
    // The storage call fails (no such sequence) inside Codeunit.Run: it still counts as a call.
    Subtype = Test;

    [Test]
    procedure R9_CallsNumberSequenceThatFails()
    var
        TryNext: Codeunit "RC Try Next";
    begin
        if TryNext.Run() then
            Error('the sequence is there');
    end;
}

codeunit 59813 "RC Reader Fails Early"
{
    // Fails before its storage call: no call made, so it runs and fails as main would without the writer.
    Subtype = Test;

    [Test]
    procedure R10_FailsBeforeItsStorageCall()
    begin
        Error('fails first');
        if NumberSequence.Exists('RC59813') then;
    end;
}
