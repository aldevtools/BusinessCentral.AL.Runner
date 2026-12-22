// The company-open step of the test session: an own OnCompanyOpenCompleted subscriber reads the dependency's marked table and
// writes a table (a test that can read it is refused, as on main: the rule is not part of this app), a SingleInstance codeunit and
// a manual binding. Only the tests that see what it wrote carry the mark.
table 52970 "NF Written"
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52971 "NF Untouched"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52977 "NF Install Row"
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// The per-company install code reads the dependency's table, so the app's install session relies on the dependency's subscriber.
codeunit 52978 "NF Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Seen: Record "NF D Row";
        Row: Record "NF Install Row";
    begin
        if Seen.Get(1) then begin
            Row.Id := 1;
            Row.Note := Seen.Note;
            Row.Insert();
        end;
    end;
}

codeunit 52972 "NF Memo"
{
    SingleInstance = true;

    var
        Count: Integer;

    procedure Bump()
    begin
        Count += 1;
    end;

    procedure Get(): Integer
    begin
        exit(Count);
    end;
}

codeunit 52973 "NF Pub"
{
    [IntegrationEvent(false, false)]
    procedure Raise()
    begin
    end;
}

codeunit 52974 "NF Manual Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NF Pub", 'Raise', '', false, false)]
    local procedure OnRaise()
    begin
    end;
}

codeunit 52975 "NF Open Subs"
{
    var
        Manual: Codeunit "NF Manual Sub";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure CompanyOpenCompleted()
    var
        Seen: Record "NF D Row";
        Written: Record "NF Written";
        Memo: Codeunit "NF Memo";
    begin
        if not Seen.Get(1) then
            exit;
        // A row of its own in every session that opens the company, so the test session's step adds one the install session's lacks.
        Written.Id := 1;
        if Written.Get(1) then
            Written.Id := 2;
        Written.Note := Seen.Note;
        Written.Insert();
        Memo.Bump();
        BindSubscription(Manual);
    end;
}

codeunit 52976 "NF Company Open Tests"
{
    Subtype = Test;

    [Test]
    procedure TestReadsATableTheStepDidNotWrite()
    var
        Untouched: Record "NF Untouched";
    begin
        if Untouched.Get(1) then;
    end;

    [Test]
    procedure TestReadsTheSingleInstanceTheStepChanged()
    var
        Memo: Codeunit "NF Memo";
    begin
        if Memo.Get() > 100 then
            Error('too many');
    end;

    [Test]
    procedure TestReadsNoStateOfTheStep()
    var
        Count: Integer;
    begin
        Count += 1;
    end;

    [Test]
    procedure TestRaisesAnEventToAManualSubscriber()
    var
        Pub: Codeunit "NF Pub";
    begin
        Pub.Raise();
    end;

    [Test]
    procedure TestReadsTheDependencyTableItself()
    var
        Row: Record "NF D Row";
    begin
        if Row.Get(1) then;
    end;
}
