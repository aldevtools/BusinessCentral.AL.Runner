// The stub app compiled with the live app as a dependency package, each stub changed in one fact: the name finds the
// live table (shape of corpus MvMovedStubShapes.al, corpus PR 1939). Main's behavior; the head keeps it.
codeunit 50385 "NB Moved Shapes Tests"
{
    Subtype = Test;

    [Test]
    procedure StubOwnOnInsert_InsertTrue_LiveTableRuns()
    var
        Row: Record "NB Moved Trigger Row";
        Row2: Record "NB Moved Trigger Row";
    begin
        Row.DeleteAll();
        Row.Id := 7;
        Row.Name := 'alpha';
        Row.Insert(true);
        if Row.Name <> 'alpha' then
            Error('name after insert %1', Row.Name);
        if not Row2.Get(7) then
            Error('get');
        if Row2.Name <> 'alpha' then
            Error('stored name %1', Row2.Name);
    end;

    [Test]
    procedure StubExtraField_RecordRef_LiveFields()
    var
        Row: Record "NB Moved Extra Row";
        RecRef: RecordRef;
    begin
        Row.DeleteAll();
        Row.Id := 7;
        Row.Insert(true);
        RecRef.Open(50383);
        if RecRef.FieldCount() <> 2 then
            Error('field count %1', RecRef.FieldCount());
        if RecRef.FieldExist(3) then
            Error('field 3');
        RecRef.Close();
    end;

    [Test]
    procedure StubOtherFieldType_Name_LiveType()
    var
        Row: Record "NB Moved Type Row";
        Row2: Record "NB Moved Type Row";
    begin
        Row.DeleteAll();
        Row.Id := 7;
        Row.Name := 'alpha';
        Row.Insert(true);
        if MaxStrLen(Row.Name) <> 30 then
            Error('max length %1', MaxStrLen(Row.Name));
        if not Row2.Get(7) then
            Error('get');
        if Row2.Name <> 'alpha' then
            Error('stored name %1', Row2.Name);
    end;
}
