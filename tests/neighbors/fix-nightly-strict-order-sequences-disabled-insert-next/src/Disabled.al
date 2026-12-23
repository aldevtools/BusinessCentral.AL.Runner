codeunit 53831 "ND Inserts Then Takes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsThenTakes()
    begin
        NumberSequence.Insert('ND-INSERT-TAKE', 300, 1);
        NumberSequence.Next('ND-INSERT-TAKE');
        Commit();
    end;
}

codeunit 53832 "ND Reads Insert Take"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsInsertThenTake()
    begin
        NumberSequence.Current('ND-INSERT-TAKE');
    end;
}

