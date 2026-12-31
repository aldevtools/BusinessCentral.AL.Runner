codeunit 60980 "LMD Inst"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 60981 "LMD Tests"
{
    Subtype = Test;

    // Reads the holder, so the codeunit runs with the login's bindings; touches no binding itself.
    [Test]
    procedure SecondBindInTheBindingStep()
    var
        Holder: Codeunit "LMD Holder";
    begin
        if Holder.SecondBound() then
            Error('the second bind returned true');
    end;
}
