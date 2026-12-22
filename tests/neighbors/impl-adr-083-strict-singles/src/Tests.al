// The test reads the table of the refused install code through a RecordRef (the store watch, not a record variable),
// then sets a SingleInstance global.
codeunit 58340 "ASS S1 Install Watch"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure S1_ReadsInstallTableThenSetsSingle()
    var
        Single: Codeunit "ASS Single";
        RecRef: RecordRef;
    begin
        RecRef.Open(58300);
        if RecRef.IsEmpty() then
            Single.Set('EMPTY')
        else
            Single.Set('ROWS');
        RecRef.Close();
    end;
}

// The next codeunit of the session reads the global the earlier one set.
codeunit 58341 "ASS S2 Reads Single"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure S2_ReadsSingle()
    var
        Single: Codeunit "ASS Single";
    begin
        if Single.Get() <> 'ROWS' then
            Error('single %1', Single.Get());
    end;
}

// A codeunit after them that reads no SingleInstance state and no table.
codeunit 58342 "ASS S3 Reads Nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure S3_ReadsNothing()
    var
        N: Integer;
    begin
        N := 3;
        if N + N <> 6 then
            Error('arithmetic');
    end;
}
