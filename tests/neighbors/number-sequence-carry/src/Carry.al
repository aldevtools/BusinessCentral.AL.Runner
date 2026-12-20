// Neighbors of issue 11005: an earlier codeunit takes numbers from sequences, then deletes or restarts them. A later
// codeunit that names none of those sequences reads what a fresh store holds; one that names one of them keeps main's
// refusal. Written for this app, no code copied from the corpus or from Microsoft.

codeunit 53500 "NC Lib"
{
    procedure State(N: Text; Cw: Boolean)
    begin
        if NumberSequence.Exists(N, Cw) then
            if NumberSequence.Current(N, Cw) > 0 then;
    end;
}

codeunit 53501 "NC Taker"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        NumberSequence.Insert('NC-DEL', 1, 1, true);
        NumberSequence.Insert('NC-RESTART', 1, 1, true);
        NumberSequence.Insert('NC-REINSERT', 1, 1, true);
        NumberSequence.Insert('NC-LOCAL', 1, 1, false);
        NumberSequence.Insert('NC-OTHER', 1, 1, true);
        NumberSequence.Insert('NC-SHIFT', 1, 1, true);
        Commit();
    end;

    [Test]
    procedure Act()
    begin
        NumberSequence.Next('NC-DEL', true);
        NumberSequence.Next('NC-RESTART', true);
        NumberSequence.Next('NC-REINSERT', true);
        NumberSequence.Next('NC-LOCAL', false);
        NumberSequence.Delete('NC-DEL', true);
        NumberSequence.Restart('NC-RESTART', 1, true);
        NumberSequence.Delete('NC-REINSERT', true);
        NumberSequence.Insert('NC-REINSERT', 1, 1, true);
        NumberSequence.Delete('NC-LOCAL', false);
    end;
}

codeunit 53510 "NC Other Name"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherName()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-OTHER', true);
    end;
}

codeunit 53511 "NC Same Name Deleted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SameName()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-DEL', true);
    end;
}

codeunit 53512 "NC Name In Variable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NameInVariable()
    var
        Lib: Codeunit "NC Lib";
        N: Text;
    begin
        N := 'NC-' + 'DEL';
        Lib.State(N, true);
    end;
}

codeunit 53513 "NC Same Name Restarted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Restarted()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-RESTART', true);
    end;
}

codeunit 53514 "NC Same Name Reinserted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Reinserted()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-REINSERT', true);
    end;
}

codeunit 53515 "NC Company Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CompanySequence()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-LOCAL', false);
    end;
}

codeunit 53516 "NC Other Scope"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SameNameOtherScope()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-OTHER', false);
    end;
}

codeunit 53517 "NC No Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NoSequenceCall()
    begin
    end;
}

codeunit 53518 "NC Reads Then Takes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-DEL', true);
        NumberSequence.Next('NC-SHIFT', true);
    end;

    [Test]
    procedure ReadsDeletedTakesOther()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-DEL', true);
    end;
}

codeunit 53519 "NC Reads What It Took"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTakenSequence()
    var
        Lib: Codeunit "NC Lib";
    begin
        Lib.State('NC-SHIFT', true);
    end;
}
