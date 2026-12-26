// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-copyarray-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: CopyArray of an array onto itself with Dictionary elements.
codeunit 59975 "LT CopyArray Self Dict"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure VARIANT_DICTIONARY_P1()
    var
        D, B, Back : Dictionary of [Integer, Text];
        A: array[2] of Variant;
    begin
        D.Add(1, 'a');
        A[1] := D;
        A[2] := 5;
        CopyArray(A, A, 1);
        D.Add(2, 'b');
        Back := A[1];
        Check(StrSubstNo('%1,%2,%3', D.Count(), Back.Count(), Format(A[2])), '2,2,5');
    end;
}
