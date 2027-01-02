// The company open of a session that a stopped codeunit starts changes state; an earlier codeunit makes main refuse its readers.
table 79980 "PBS Row" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 79980 "PBS Quiet"
{
    trigger OnRun()
    begin
    end;
}

codeunit 79981 "PBS Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        R: Record "PBS Row";
    begin
        if not GuiAllowed() and NumberSequence.Exists('PBS_GO') then begin
            if R.Insert() then;
            if not NumberSequence.Exists('PBS_OPENED') then
                NumberSequence.Insert('PBS_OPENED');
        end;
    end;
}

codeunit 79985 "PBS Whole Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure MakesOne()
    begin
        NumberSequence.Insert('PBS_GO');
        Commit();
    end;
}

codeunit 79986 "PBS Partial Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure ReadsTheRowAndFails()
    var
        R: Record "PBS Row";
    begin
        if R.IsEmpty() then;
        Error('boom');
    end;
}

codeunit 79987 "PBS Stopped"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"PBS Quiet");
        Sleep(3000);
        Error('stopped');
    end;

    [Test]
    procedure NeverRuns()
    begin
    end;
}

codeunit 79988 "PBS Row Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure RowIsNotThere()
    var
        R: Record "PBS Row";
    begin
        if not R.IsEmpty() then
            Error('the row is there');
    end;
}

codeunit 79989 "PBS Sequence Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure SequenceIsNotThere()
    begin
        if NumberSequence.Exists('PBS_OPENED') then
            Error('the sequence is there');
    end;
}
