codeunit 50900 "Nb8002S Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('NBS1', 100, 1, true);
        if NumberSequence.Next('NBS1', true) = 0 then;
    end;
}

// E1 (SqNextFunction.al:127) in the first codeunit: test b sees the Next of test a kept.
codeunit 50901 "Nb8002S A Keeps"
{
    Subtype = Test;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBS1', true);
        Commit();
        if NumberSequence.Next('NBS1', true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBS1', true) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBS1', true), Base);
    end;
}

// Neighbor: the next codeunit reads the sequence. Not measured: refused as on main (BC 28 without the ran-after-refused-step
// flag, as no test of the earlier codeunit is refused now).
codeunit 50902 "Nb8002S B Later Codeunit"
{
    Subtype = Test;

    [Test]
    procedure Reads()
    begin
        Error('current %1', NumberSequence.Current('NBS1', true));
    end;
}
