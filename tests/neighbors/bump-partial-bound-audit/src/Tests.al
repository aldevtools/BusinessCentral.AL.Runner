// "PB A Whole" writes the Old audit tables and leaves the other company in the kept records. Each partial codeunit fails
// before its Rename and names no audit table. One codeunit per reader: a test after a refused one of its codeunit is
// refused with it.

codeunit 78810 "PB A Whole"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure WritesTheOldAuditTables()
    var
        SK: Record "PB AK SesOld";
        SF: Record "PB AF SesOld";
        KK: Record "PB AK KptOld";
        KF: Record "PB AF KptOld";
        Other: Record "PB Other";
        Holder: Codeunit "PB A Holder";
    begin
        SK.Insert();
        SF.Insert();
        KK.Insert();
        KF.Insert();
        Other.Insert();
        Commit();
        Holder.Switch();
    end;
}

codeunit 78811 "PB A Partial SesNew"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        P: Record "PB P SesNew";
    begin
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78812 "PB A Partial SesOld"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        P: Record "PB P SesOld";
    begin
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78813 "PB A Partial KptNew"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        Holder: Codeunit "PB A Holder";
    begin
        Error('boom');
        Holder.RenameNew();
    end;
}

codeunit 78814 "PB A Partial KptOld"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        Holder: Codeunit "PB A Holder";
    begin
        Error('boom');
        Holder.RenameOld();
    end;
}

codeunit 78820 "PB A Read Key SesNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheAuditOfAKeyField()
    var
        A: Record "PB AK SesNew";
    begin
        if not A.IsEmpty() then
            Error('rows');
    end;
}

codeunit 78821 "PB A Read Field SesNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheAuditOfAnotherField()
    var
        A: Record "PB AF SesNew";
    begin
        if not A.IsEmpty() then
            Error('rows');
    end;
}

codeunit 78822 "PB A Read Key SesOld"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheAuditOfAKeyField()
    var
        A: Record "PB AK SesOld";
    begin
        if A.Count() <> 1 then
            Error('%1 rows', A.Count());
    end;
}

codeunit 78823 "PB A Read Field SesOld"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheAuditOfAnotherField()
    var
        A: Record "PB AF SesOld";
    begin
        if A.Count() <> 1 then
            Error('%1 rows', A.Count());
    end;
}

codeunit 78824 "PB A Read Key KptNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheAuditOfAKeyField()
    var
        A: Record "PB AK KptNew";
    begin
        if not A.IsEmpty() then
            Error('rows');
    end;
}

codeunit 78825 "PB A Read Field KptNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheAuditOfAnotherField()
    var
        A: Record "PB AF KptNew";
    begin
        if not A.IsEmpty() then
            Error('rows');
    end;
}

codeunit 78826 "PB A Read Key KptOld"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheAuditOfAKeyField()
    var
        A: Record "PB AK KptOld";
    begin
        if A.Count() <> 1 then
            Error('%1 rows', A.Count());
    end;
}

codeunit 78827 "PB A Read Field KptOld"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsTheAuditOfAnotherField()
    var
        A: Record "PB AF KptOld";
    begin
        if A.Count() <> 1 then
            Error('%1 rows', A.Count());
    end;
}

codeunit 78828 "PB A Read Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsATableNoPartialCodeunitWrites()
    var
        Other: Record "PB Other";
    begin
        if Other.Count() <> 1 then
            Error('%1 rows', Other.Count());
    end;
}
