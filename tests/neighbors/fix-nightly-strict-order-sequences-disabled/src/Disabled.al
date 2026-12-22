codeunit 53801 "ND Inserts And Takes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure MakesSequences()
    begin
        NumberSequence.Insert('ND-INSERTED', 100, 1);
        NumberSequence.Insert('ND-INSERTED-WIDE', 200, 1, false);
        NumberSequence.Next('ND-TAKEN');
        Commit();
    end;
}

codeunit 53802 "ND Reads Inserted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsInserted()
    begin
        if NumberSequence.Next('ND-INSERTED') <> 100 then
            Error('wrong');
    end;
}

codeunit 53803 "ND Reads Inserted Wide"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsInsertedWide()
    begin
        if NumberSequence.Next('ND-INSERTED-WIDE', false) <> 200 then
            Error('wrong');
    end;
}

codeunit 53804 "ND Reads Taken"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTaken()
    begin
        if NumberSequence.Current('ND-TAKEN') <> 500 then
            Error('wrong');
    end;
}

codeunit 53805 "ND Restarts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure RestartsSequence()
    begin
        NumberSequence.Restart('ND-RESTARTED', 900);
    end;
}

codeunit 53806 "ND Deletes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure DeletesSequence()
    begin
        NumberSequence.Delete('ND-DELETED');
    end;
}

codeunit 53807 "ND Reads Restarted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsRestarted()
    begin
        NumberSequence.Next('ND-RESTARTED');
    end;
}

codeunit 53808 "ND Reads Deleted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsDeleted()
    begin
        if NumberSequence.Exists('ND-DELETED') then
            Error('exists');
    end;
}

codeunit 53809 "ND Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('ND-TAKEN', 500, 1);
        NumberSequence.Insert('ND-RESTARTED', 700, 1);
        NumberSequence.Insert('ND-DELETED', 800, 1);
    end;
}
