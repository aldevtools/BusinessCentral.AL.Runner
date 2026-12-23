// Shapes around the one whose later read is pinned (round 5 of runner PR 11089): a sequence made with
// CompanySpecific = false, a number taken by OnRun, only restarted by the tests, no number taken before or after.
codeunit 55601 "NS5 OR"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-OR', 1, 1, false);
        NumberSequence.Next('NS5-OR', false);
    end;

    [Test]
    procedure A_OR()
    begin
        NumberSequence.Restart('NS5-OR', 30, false);
    end;
}

codeunit 55602 "NS5 OR2"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-OR2', 1, 1, false);
        NumberSequence.Next('NS5-OR2', false);
    end;

    [Test]
    procedure A_OR2()
    begin
        NumberSequence.Restart('NS5-OR2', 30, false); NumberSequence.Restart('NS5-OR2', 40, false);
    end;
}

codeunit 55603 "NS5 NB"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-NB', 1, 1, false);
        NumberSequence.Next('NS5-NB', false);
    end;

    [Test]
    procedure A_NB()
    begin
        NumberSequence.Next('NS5-NB', false); NumberSequence.Restart('NS5-NB', 30, false);
    end;
}

codeunit 55604 "NS5 NA"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-NA', 1, 1, false);
        NumberSequence.Next('NS5-NA', false);
    end;

    [Test]
    procedure A_NA()
    begin
        NumberSequence.Restart('NS5-NA', 30, false); NumberSequence.Next('NS5-NA', false);
    end;
}

codeunit 55605 "NS5 CS"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-CS', 1, 1, true);
        NumberSequence.Next('NS5-CS', true);
    end;

    [Test]
    procedure A_CS()
    begin
        NumberSequence.Restart('NS5-CS', 30, true);
    end;
}

codeunit 55606 "NS5 RD"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-RD', 1, 1, false);
        NumberSequence.Next('NS5-RD', false);
    end;

    [Test]
    procedure A_RD()
    begin
        NumberSequence.Restart('NS5-RD', 30, false); NumberSequence.Delete('NS5-RD', false); NumberSequence.Insert('NS5-RD', 50, 2, false);
    end;
}

codeunit 55650 "NS5 Z Reader"
{
    Subtype = Test;

    [Test]
    procedure R_OR()
    begin
        Error('current of OR %1', NumberSequence.Current('NS5-OR', false));
    end;

    [Test]
    procedure R_OR2()
    begin
        Error('current of OR2 %1', NumberSequence.Current('NS5-OR2', false));
    end;

    [Test]
    procedure R_NB()
    begin
        Error('current of NB %1', NumberSequence.Current('NS5-NB', false));
    end;

    [Test]
    procedure R_NA()
    begin
        Error('current of NA %1', NumberSequence.Current('NS5-NA', false));
    end;

    [Test]
    procedure R_CS()
    begin
        Error('current of CS %1', NumberSequence.Current('NS5-CS', true));
    end;

    [Test]
    procedure R_RD()
    begin
        Error('current of RD %1', NumberSequence.Current('NS5-RD', false));
    end;
}
