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

codeunit 55607 "NS5 RNR"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-RNR', 1, 1, false);
        NumberSequence.Next('NS5-RNR', false);
    end;

    [Test]
    procedure A_RNR()
    var
        Msg: Text;
    begin
        Msg := 'x';
        NumberSequence.Restart('NS5-RNR', 30, false); NumberSequence.Next('NS5-RNR', false); NumberSequence.Restart('NS5-RNR', 30, false); 
    end;
}

codeunit 55608 "NS5 RGR"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-RGR', 1, 1, false);
        NumberSequence.Next('NS5-RGR', false);
    end;

    [Test]
    procedure A_RGR()
    var
        Msg: Text;
    begin
        Msg := 'x';
        NumberSequence.Restart('NS5-RGR', 30, false); NumberSequence.Range('NS5-RGR', 3, false); NumberSequence.Restart('NS5-RGR', 30, false); 
    end;
}

codeunit 55609 "NS5 FR"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-FR', 1, 1, false);
        NumberSequence.Next('NS5-FR', false);
    end;

    [Test]
    procedure A_FR()
    var
        Msg: Text;
    begin
        Msg := 'x';
        NumberSequence.Restart('NS5-FR', 30, false); if Codeunit.Run(Codeunit::"NS5 Boom") then;
    end;
}

codeunit 55610 "NS5 AV"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-AV', 1, 1, false);
        NumberSequence.Next('NS5-AV', false);
    end;

    [Test]
    procedure A_AV()
    var
        Msg: Text;
    begin
        Msg := 'x';
        NumberSequence.Restart('NS5-AV', 30, false); asserterror Error(Msg);
    end;
}

codeunit 55611 "NS5 TS"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-TS', 1, 1, false);
        NumberSequence.Next('NS5-TS', false);
        NumberSequence.Insert('NS5-TSx', 1, 1, false);
        NumberSequence.Next('NS5-TSx', false);
    end;

    [Test]
    procedure A_TS()
    var
        Msg: Text;
    begin
        Msg := 'x';
        NumberSequence.Restart('NS5-TS', 30, false); NumberSequence.Restart('NS5-TSx', 30, false); asserterror Error('inner');
    end;
}

codeunit 55612 "NS5 TF"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-TF', 1, 1, false);
        NumberSequence.Next('NS5-TF', false);
    end;

    [Test]
    procedure A_TF()
    var
        Msg: Text;
    begin
        Msg := 'x';
        NumberSequence.Restart('NS5-TF', 30, false); Error('the test fails');
    end;
}

codeunit 55613 "NS5 IA"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-IA', 1, 1, false);
        NumberSequence.Next('NS5-IA', false);
    end;

    [Test]
    procedure A_IA()
    var
        Publisher: Codeunit "NS5 Publisher";
    begin
        NumberSequence.Restart('NS5-IA', 30, false); Publisher.Fail('NS5-IA', false);
    end;
}

codeunit 55614 "NS5 IR"
{
    Subtype = Test;

    trigger OnRun()
    begin
        NumberSequence.Insert('NS5-IR', 1, 1, false);
        NumberSequence.Next('NS5-IR', false);
    end;

    [Test]
    procedure A_IR()
    var
        Publisher: Codeunit "NS5 Publisher";
    begin
        Publisher.Fail('NS5-IR', true);
    end;
}

codeunit 55621 "NS5 Publisher"
{
    procedure Fail(Name: Text; DoRestart: Boolean)
    begin
        OnFail(Name, DoRestart);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnFail(Name: Text; DoRestart: Boolean)
    begin
    end;
}

codeunit 55622 "NS5 Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NS5 Publisher", OnFail, '', false, false)]
    local procedure OnFail(Name: Text; DoRestart: Boolean)
    begin
        if DoRestart then
            NumberSequence.Restart(Name, 30, false);
        Error('boom');
    end;
}

codeunit 55620 "NS5 Boom"
{
    trigger OnRun()
    begin
        Error('boom');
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

    [Test]
    procedure R_RNR()
    begin
        Error('current of RNR %1', NumberSequence.Current('NS5-RNR', false));
    end;

    [Test]
    procedure R_RGR()
    begin
        Error('current of RGR %1', NumberSequence.Current('NS5-RGR', false));
    end;

    [Test]
    procedure R_FR()
    begin
        Error('current of FR %1', NumberSequence.Current('NS5-FR', false));
    end;

    [Test]
    procedure R_AV()
    begin
        Error('current of AV %1', NumberSequence.Current('NS5-AV', false));
    end;

    [Test]
    procedure R_TS()
    begin
        Error('current of TS %1', NumberSequence.Current('NS5-TS', false));
    end;

    [Test]
    procedure R_TF()
    begin
        Error('current of TF %1', NumberSequence.Current('NS5-TF', false));
    end;

    [Test]
    procedure R_IA()
    begin
        Error('current of IA %1', NumberSequence.Current('NS5-IA', false));
    end;

    [Test]
    procedure R_IR()
    begin
        Error('current of IR %1', NumberSequence.Current('NS5-IR', false));
    end;
}
