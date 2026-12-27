// A Disabled codeunit whose isolated storage writes net to nothing, and one test that fails and touches no store. The
// readers run in object order, so the pair with the passing test first comes before the pair with the failing test first.

codeunit 78670 "CW Stops After Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_Writes()
    begin
        IsolatedStorage.Set('CW-KEY', 'v', DataScope::Module);
        IsolatedStorage.Delete('CW-KEY', DataScope::Module);
    end;

    [Test]
    procedure B_Fails()
    begin
        Error('stop');
    end;
}

codeunit 78671 "CW Reads After Writes First"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure KeyIsAbsent()
    begin
        if IsolatedStorage.Contains('CW-KEY', DataScope::Module) then
            Error('kept');
    end;
}

codeunit 78672 "CW Stops Before Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_Fails()
    begin
        Error('stop');
    end;

    [Test]
    procedure B_Writes()
    begin
        IsolatedStorage.Set('CW-KEY', 'v', DataScope::Module);
        IsolatedStorage.Delete('CW-KEY', DataScope::Module);
    end;
}

codeunit 78673 "CW Reads After Failure First"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure KeyIsAbsent()
    begin
        if IsolatedStorage.Contains('CW-KEY', DataScope::Module) then
            Error('kept');
    end;
}
