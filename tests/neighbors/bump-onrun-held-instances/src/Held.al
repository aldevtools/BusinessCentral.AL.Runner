// What the two runs of OnRun find in a single instance that an earlier test codeunit left. The values asserted are BC's,
// measured in corpus PR 2941 (OnRunHeldInstances.al, codeunits 90012 to 90017): the first run finds nothing a test did, the
// second run finds what the tests of the earlier codeunits left.
table 78760 "HI Row"
{
    fields
    {
        field(1; "Key"; Code[20]) { }
    }

    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

codeunit 78760 "HI State"
{
    SingleInstance = true;

    var
        Listener: Codeunit "HI Listener";
        Seen: Text;

    procedure Add(T: Text)
    begin
        Seen += T;
    end;

    procedure View(): Text
    begin
        exit(Seen);
    end;

    procedure BindListener()
    begin
        BindSubscription(Listener);
    end;
}

codeunit 78761 "HI Listener"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HI Work", OnAsk, '', false, false)]
    local procedure Hear(var Heard: Integer)
    begin
        Heard += 1;
    end;
}

codeunit 78762 "HI Work"
{
    [IntegrationEvent(false, false)]
    local procedure OnAsk(var Heard: Integer)
    begin
    end;

    procedure Toggle()
    begin
        if IsolatedStorage.Contains('HI-K', DataScope::Module) then
            IsolatedStorage.Delete('HI-K', DataScope::Module)
        else
            IsolatedStorage.Set('HI-K', 'v', DataScope::Module);
    end;

    procedure Note(P: Text)
    var
        Row: Record "HI Row";
        State: Codeunit "HI State";
    begin
        Row."Key" := CopyStr(P + State.View(), 1, 20);
        Row.Insert();
        State.Add('O');
    end;

    procedure Heard(): Integer
    var
        Count: Integer;
    begin
        OnAsk(Count);
        exit(Count);
    end;
}

codeunit 78763 "HI Setup"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    // In OnRun: runner 130450 rolls back a key that a test sets.
    trigger OnRun()
    begin
        IsolatedStorage.Set('HI-K', 'v', DataScope::Module);
    end;

    [Test]
    procedure Passes()
    begin
    end;
}

codeunit 78764 "HI Leaves"
{
    Subtype = Test;

    [Test]
    procedure Leaves()
    var
        State: Codeunit "HI State";
    begin
        State.Add('A');
    end;
}

codeunit 78765 "HI Writer"
{
    Subtype = Test;

    trigger OnRun()
    var
        Work: Codeunit "HI Work";
    begin
        Work.Toggle();
        Work.Note('V');
        if NumberSequence.Exists('HIOWN') then
            NumberSequence.Insert('HISECOND', 1, 1)
        else
            NumberSequence.Insert('HIOWN', 1, 1);
    end;

    [Test]
    procedure SecondRunFindsTheInstance()
    var
        Row: Record "HI Row";
        State: Codeunit "HI State";
    begin
        if State.View() <> 'AO' then
            Error('view %1', State.View());
        State.Add('W');
        Row.Get('V');
        Row.Get('VA');
        if not IsolatedStorage.Contains('HI-K', DataScope::Module) then
            Error('the second run sets the key again');
        if not NumberSequence.Exists('HISECOND') then
            Error('the second run makes the sequence');
    end;
}

codeunit 78766 "HI Finds"
{
    Subtype = Test;

    [Test]
    procedure InstanceOfTheSecondRun()
    var
        State: Codeunit "HI State";
    begin
        if State.View() <> 'AOW' then
            Error('view %1', State.View());
    end;

    [Test]
    procedure SequenceOfTheSecondRunIsGone()
    begin
        if NumberSequence.Exists('HISECOND') then
            Error('there');
    end;
}

codeunit 78767 "HI Binds"
{
    Subtype = Test;

    [Test]
    procedure Binds()
    var
        State: Codeunit "HI State";
        Work: Codeunit "HI Work";
    begin
        State.BindListener();
        if Work.Heard() <> 1 then
            Error('not bound');
    end;
}

codeunit 78769 "HI Own"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Add(T: Text)
    begin
        Seen += T;
    end;

    procedure View(): Text
    begin
        exit(Seen);
    end;
}

// Only the codeunit itself writes the single instance it reads. Main's answer in this app, also on head (a
// codeunit before it leaves a manual binding). The served form is a Rust test in onrun_second_run.rs.
codeunit 78770 "HI Sole Writer"
{
    Subtype = Test;

    trigger OnRun()
    var
        Work: Codeunit "HI Work";
        Own: Codeunit "HI Own";
    begin
        Work.Toggle();
        Own.Add('O');
    end;

    [Test]
    procedure FindsOneRunOfItsOwn()
    var
        Own: Codeunit "HI Own";
    begin
        if IsolatedStorage.Contains('HI-K', DataScope::Module) then;
        if Own.View() <> 'O' then
            Error('view %1', Own.View());
    end;
}

// A manual binding that a test made is there for the second run only: the gate does not serve it, main's answer.
codeunit 78768 "HI After Binding"
{
    Subtype = Test;

    trigger OnRun()
    var
        Work: Codeunit "HI Work";
    begin
        Work.Toggle();
    end;

    [Test]
    procedure BindingStays()
    var
        Work: Codeunit "HI Work";
    begin
        if IsolatedStorage.Contains('HI-K', DataScope::Module) and (Work.Heard() <> 1) then
            Error('not bound');
    end;
}
