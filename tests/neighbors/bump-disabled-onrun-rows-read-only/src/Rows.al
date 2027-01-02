// A writer on runner 130450 whose OnRun only reads the key an earlier codeunit set, and inserts a row. BC's second run of
// OnRun can take the other branch.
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

codeunit 78662 "OK R Read Only"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Mark: Record "OK Mark";
    begin
        if IsolatedStorage.Contains('OK-R-K', DataScope::Module) then
            if not Mark.Get('R') then begin
                Mark."Key" := 'R';
                Mark.Insert();
            end;
    end;

    [Test]
    procedure ReadsEarlierKey()
    begin
        if not IsolatedStorage.Contains('OK-R-K', DataScope::Module) then
            Error('gone');
    end;
}

codeunit 78663 "OK R Read Only Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure ReadsEarlierKey()
    begin
        if not IsolatedStorage.Contains('OK-R-K', DataScope::Module) then
            Error('gone');
    end;
}
