// One report property per test.
codeunit 50810 "RIP Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RIP Log";

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Report_InherentPermissions_Runs()
    begin
        Log.Take();
        Report.Run(Report::"RIP Permissions", false);
        Check(Log.Take(), 'permissions;');
    end;

    [Test]
    procedure Report_InherentEntitlements_Runs()
    begin
        Log.Take();
        Report.Run(Report::"RIP Entitlements", false);
        Check(Log.Take(), 'entitlements;');
    end;

    [Test]
    procedure Report_Both_RunModal()
    begin
        Log.Take();
        Report.RunModal(Report::"RIP Both", false);
        Check(Log.Take(), 'both;');
    end;
}

// The neighbors main already runs, apart from the tests main refuses.
codeunit 50811 "RIP Neighbor Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RIP Log";

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Report_Plain_Runs()
    begin
        Log.Take();
        Report.Run(Report::"RIP Plain", false);
        Check(Log.Take(), 'plain;');
    end;

    [Test]
    procedure Codeunit_InherentPermissions_Runs()
    var
        C: Codeunit "RIP Inherent Codeunit";
    begin
        Check(C.Hello(), 'hello');
    end;
}
