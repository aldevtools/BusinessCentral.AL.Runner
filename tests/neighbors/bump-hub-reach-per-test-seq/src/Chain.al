// A codeunit after a chain member that took numbers from a sequence and deleted it is refused per test, not whole
// (carry_after.rs After::refused). Shape of corpus:"PA Misc Contracts" after corpus:"LT SRB D9" (al-runner issue 10496 is
// not served here: what a sequence holds after a Restart and a rollback stays refused).
codeunit 55400 "HS Installer"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('HSSEQ');
    end;
}

codeunit 55401 "HS A Takes And Deletes"
{
    Subtype = Test;

    [Test]
    procedure A_TakesAndDeletes()
    begin
        if NumberSequence.Next('HSSEQ') <> 0 then
            Error('first number');
        NumberSequence.Delete('HSSEQ');
    end;
}

// Reads another name only: runs as on main (the carry names HSSEQ only).
codeunit 55402 "HS B Other Name"
{
    Subtype = Test;

    [Test]
    procedure B_OtherName()
    begin
        NumberSequence.Insert('HSOTHER');
        if NumberSequence.Next('HSOTHER') <> 0 then
            Error('other name');
    end;
}

// Reads the name the carry names: refused on both binaries, and what it leaves of any sequence is not known.
codeunit 55403 "HS C Same Name"
{
    Subtype = Test;

    [Test]
    procedure C_SameName()
    begin
        if NumberSequence.Exists('HSSEQ') then;
    end;
}

// A few sequence tests among tests that call none, after the refused one.
codeunit 55404 "HS D Mixed"
{
    Subtype = Test;

    [Test]
    procedure D1_NoCall()
    begin
    end;

    [Test]
    procedure D2_NoCall()
    begin
    end;

    [Test]
    procedure D3_ComputedName()
    var
        Name: Text;
    begin
        Name := 'HS' + 'COMPUTED';
        NumberSequence.Insert(Name);
        if NumberSequence.Next(Name) <> 0 then
            Error('computed name');
    end;

    [Test]
    procedure D4_AfterRefusedNoCall()
    begin
    end;
}

codeunit 55405 "HS E No Calls"
{
    Subtype = Test;

    [Test]
    procedure E1_NoCall()
    begin
    end;
}
