// A writer on runner 130450 whose tests read a key that OnRun set and write a key and a row from it, and a later codeunit
// that reads them. Our tests find what the first run of OnRun set, BC's what the second did (runner issue 12196), and the
// row stays. So the later codeunit keeps main's answer: not run.
table 78660 "OK Mark"
{
    fields
    {
        field(1; "Key"; Code[20]) { }
    }

    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

codeunit 78660 "OK Rows Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-R-K', 'v', DataScope::Module);
    end;

    [Test]
    procedure Sets()
    begin
    end;
}

codeunit 78664 "OK R Derives"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Mark: Record "OK Mark";
    begin
        if Mark.Get('J') then
            IsolatedStorage.Set('OK-R-J', 'second', DataScope::Module)
        else begin
            Mark."Key" := 'J';
            Mark.Insert();
            IsolatedStorage.Set('OK-R-J', 'first', DataScope::Module);
        end;
    end;

    [Test]
    procedure WritesKey()
    var
        V: Text;
    begin
        IsolatedStorage.Get('OK-R-J', DataScope::Module, V);
        IsolatedStorage.Set('OK-R-X', V, DataScope::Module);
    end;

    [Test]
    procedure WritesRow()
    var
        Mark: Record "OK Mark";
        V: Text;
    begin
        IsolatedStorage.Get('OK-R-J', DataScope::Module, V);
        Mark."Key" := CopyStr(V, 1, 20);
        Mark.Insert();
    end;
}

codeunit 78665 "OK R Derived Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure DerivedKeyIsAbsent()
    begin
        if IsolatedStorage.Contains('OK-R-X', DataScope::Module) then
            Error('there');
    end;

    [Test]
    procedure ReadsDerivedRow()
    var
        Mark: Record "OK Mark";
    begin
        if not Mark.Get('FIRST') then
            Error('no row');
    end;
}
