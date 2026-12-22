// The reporter's repro of al-runner issue 8002, unchanged: both B_DoesNothing tests run on main and head.
codeunit 50643 "R962 Sequence Follow-on"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if not NumberSequence.Exists('R962Seq') then
            NumberSequence.Insert('R962Seq', 1, 1);
    end;

    [Test]
    procedure A_AdvancesAnExistingSequence()
    var
        N: BigInteger;
    begin
        N := NumberSequence.Next('R962Seq');
    end;

    [Test]
    procedure B_DoesNothing() // refused, though it reads nothing
    begin
    end;
}

codeunit 50644 "R962 Storage Follow-on"
{
    Subtype = Test;

    trigger OnRun()
    begin
        IsolatedStorage.Set('R962Key', 'before', DataScope::Module);
    end;

    [Test]
    procedure A_ChangesAnExistingKey()
    begin
        IsolatedStorage.Set('R962Key', 'changed', DataScope::Module);
    end;

    [Test]
    procedure B_DoesNothing() // refused, though it reads nothing
    begin
    end;
}
