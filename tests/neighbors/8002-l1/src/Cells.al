// Neighbours of the L1 shape (al-runner issue 8002; corpus PR 1841, SqNextThree.al cells T1-T6 under runner 61300). Every sequence is
// made by install code with Insert(Name, 1, 1) and no Next (company-specific, the overloads of No. Series' Sequence
// implementation), so the first Next returns 1. Test a takes numbers and passes; the next test reads Current and Next.
// Served cells assert the probe's reading (no Next is undone); the others keep main's refusal at the read.
codeunit 91573 "LQ Calls"
{
    [TryFunction]
    procedure TryNexts(Name: Text; Count: Integer; Fail: Boolean)
    begin
        Nexts(Name, Count);
        if Fail then
            Error('raised after the Next calls');
    end;

    procedure Nexts(Name: Text; Count: Integer)
    var
        i: Integer;
    begin
        for i := 1 to Count do
            if NumberSequence.Next(Name) = 0 then;
    end;

    procedure NextsThenError(Name: Text; Count: Integer)
    begin
        Nexts(Name, Count);
        Error('raised after the Next calls');
    end;

    procedure Expect(Actual: BigInteger; Expected: BigInteger; What: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

codeunit 91574 "LQ Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'LQL5|LQL4|LQL4T|LQL6|LQL6T|LQX4|LQXC|LQXK|LQXF|LQXR|LQX3|LQX2|LQXO|LQXT'.Split('|') do
            if not NumberSequence.Exists(Name) then
                NumberSequence.Insert(Name, 1, 1);
    end;
}

codeunit 91575 "LQ L5 Three Direct"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQL5');
    end;

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts(Seq(), 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 4, 'next');
    end;

}

codeunit 91576 "LQ L4 Two Try Fails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQL4');
    end;

    [Test]
    procedure A_Takes()
    begin
        if Calls.TryNexts(Seq(), 2, true) then
            Error('the try did not fail');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 2, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 3, 'next');
    end;

}

codeunit 91577 "LQ L4 Three Try Fails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQL4T');
    end;

    [Test]
    procedure A_Takes()
    begin
        if Calls.TryNexts(Seq(), 3, true) then
            Error('the try did not fail');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 4, 'next');
    end;

}

codeunit 91578 "LQ L6 Two Asserterror"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQL6');
    end;

    [Test]
    procedure A_Takes()
    begin
        asserterror Calls.NextsThenError(Seq(), 2);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 2, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 3, 'next');
    end;

}

codeunit 91579 "LQ L6 Three Asserterror"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQL6T');
    end;

    [Test]
    procedure A_Takes()
    begin
        asserterror Calls.NextsThenError(Seq(), 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 4, 'next');
    end;

}

codeunit 91580 "LQ Four Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQX4');
    end;

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts(Seq(), 4);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 4, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 5, 'next');
    end;

}

codeunit 91581 "LQ Three Then Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQXC');
    end;

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts(Seq(), 3);
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 4, 'next');
    end;

}

codeunit 91582 "LQ Commit Then Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQXK');
    end;

    [Test]
    procedure A_Takes()
    begin
        Commit();
        Calls.Nexts(Seq(), 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 4, 'next');
    end;

}

codeunit 91583 "LQ Three Test Fails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQXF');
    end;

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts(Seq(), 3);
        Error('test a fails');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 4, 'next');
    end;

}

codeunit 91584 "LQ Three Then Restart"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQXR');
    end;

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts(Seq(), 3);
        NumberSequence.Restart(Seq());
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 0, 'current');
    end;

}

codeunit 91585 "LQ Three Read By Third"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQX3');
    end;

    [Test]
    procedure A_TakesThree()
    begin
        Calls.Nexts(Seq(), 3);
    end;

    [Test]
    procedure B_DoesNotTouch()
    begin
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
    end;

}

codeunit 91586 "LQ Second Takes Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQX2');
    end;

    [Test]
    procedure A_ReadsOnly()
    begin
        if NumberSequence.Exists(Seq()) then;
    end;

    [Test]
    procedure B_TakesThree()
    begin
        Calls.Nexts(Seq(), 3);
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
    end;

}

codeunit 91587 "LQ OnRun Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Next('LQXO') = 0 then;
    end;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQXO');
    end;

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts(Seq(), 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 4, 'next');
    end;

}

codeunit 91588 "LQ Three Read Twice"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LQ Calls";

    local procedure Seq(): Text
    begin
        exit('LQXT');
    end;

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts(Seq(), 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 3, 'current');
        Calls.Expect(NumberSequence.Next(Seq()), 4, 'next');
    end;

    [Test]
    procedure C_ReadsAgain()
    begin
        Calls.Expect(NumberSequence.Current(Seq()), 4, 'current');
    end;

}
