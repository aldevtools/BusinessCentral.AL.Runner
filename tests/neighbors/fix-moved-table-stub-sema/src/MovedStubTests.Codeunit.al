// The stub app compiled with the live app as a dependency package: the name and the id find one table
// (shape of corpus MvMovedTableTests.al:17-43 at corpus commit 00450b0a). Main's behavior; the head keeps it.
codeunit 50381 "NB Moved Stub Tests"
{
    Subtype = Test;

    [Test]
    procedure PackagePair_InsertAndGetByName()
    var
        Row: Record "NB Moved Row";
        Row2: Record "NB Moved Row";
    begin
        Row.DeleteAll();
        Row.Id := 7;
        Row.Name := 'alpha';
        Row.Insert();
        if not Row2.Get(7) then
            Error('get');
        if Row2.Name <> 'alpha' then
            Error('name %1', Row2.Name);
    end;

    [Test]
    procedure PackagePair_RecordRefById()
    var
        Row: Record "NB Moved Row";
        RecRef: RecordRef;
    begin
        Row.DeleteAll();
        Row.Id := 8;
        Row.Insert();
        if Database::"NB Moved Row" <> 50380 then
            Error('id');
        RecRef.Open(50380);
        if RecRef.Count() <> 1 then
            Error('count %1', RecRef.Count());
        RecRef.Close();
    end;
}
