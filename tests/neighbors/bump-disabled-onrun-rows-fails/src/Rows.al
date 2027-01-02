// The shape of corpus codeunit 74673: the first test only inserts a row and passes, the next one reads what BC's second
// run of OnRun did and fails here, as on main (runner issue 12196).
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

codeunit 78666 "OK R Inserts Then Fails"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        V: Text;
    begin
        if IsolatedStorage.Get('OK-R-Z', DataScope::Module, V) then
            IsolatedStorage.Set('OK-R-Z', 'second', DataScope::Module)
        else
            IsolatedStorage.Set('OK-R-Z', 'first', DataScope::Module);
    end;

    [Test]
    procedure InsertsMarker()
    var
        Mark: Record "OK Mark";
    begin
        Mark."Key" := 'B1';
        Mark.Insert();
    end;

    [Test]
    procedure ReadsSecondValue()
    var
        V: Text;
    begin
        IsolatedStorage.Get('OK-R-Z', DataScope::Module, V);
        if V <> 'second' then
            Error('%1', V);
    end;
}
