// Review round 2 of al-runner PR 9787 (issue 8993). Inserted rows get their row version when BC sends them (assumption
// restamped-row-version-at-send, corpus PR 1740, merged, not pinned). Each test is a shape next to the measured cells: a read that keeps
// main's numbering, the refusals main had for rows that keep main's row version, the counter at a rollback, a temporary
// Insert, a plain Codeunit.Run, a Delete of an unsent row, a Rename that modifies a related row, and a send nothing reads.

table 89970 "R2 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; ParentId; Integer) { TableRelation = "R2 Parent".Id; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89971 "R2 Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89972 "R2 Parent"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

query 89973 "R2 Versions"
{
    elements
    {
        dataitem(Row; "R2 Row")
        {
            column(Id; Id) { }
            column(RowVersion; SystemRowVersion) { }
        }
    }
}

codeunit 89974 "R2 Insert Two"
{
    trigger OnRun()
    var
        Row: Record "R2 Row";
    begin
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
    end;
}

codeunit 89975 "R2 Insert Then Fail"
{
    trigger OnRun()
    var
        Row: Record "R2 Row";
    begin
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Error('fail');
    end;
}

codeunit 89976 Tests
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var
        Row: Record "R2 Row";
        Other: Record "R2 Other";
        Parent: Record "R2 Parent";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Parent.DeleteAll();
        Other.Id := 1;
        Other.Insert();
        Parent.Id := 1;
        Parent.Insert();
        Commit();
    end;

    // Main's numbering starts at the read of the Insert buffer of 2 unsent rows; a Modify of another table then takes a row
    // version above both rows.
    local procedure KeptRows()
    var
        Row: Record "R2 Row";
        Other: Record "R2 Other";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        V := Row.SystemRowVersion;
        Other.Get(1);
        Other.Name := 'x';
        Other.Modify();
    end;

    [Test]
    procedure KeepMainTwoRowsBufferRead()
    var
        Row: Record "R2 Row";
        Row1: Record "R2 Row";
        Row2: Record "R2 Row";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        V := Row.SystemRowVersion;
        Commit();
        Row1.Get(1);
        Row2.Get(2);
        if Row1.SystemRowVersion >= Row2.SystemRowVersion then
            Error('row 1 not below row 2');
    end;

    [Test]
    procedure KeepMainCopyRead()
    var
        Row: Record "R2 Row";
        Copy: Record "R2 Row";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Copy := Row;
        V := Copy.SystemRowVersion;
        Commit();
        Row.Get(1);
        if Row.SystemRowVersion <= 0 then
            Error('not positive');
    end;

    [Test]
    procedure KeptAheadTwoRows()
    var
        Row: Record "R2 Row";
        Other: Record "R2 Other";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Get(1);
        Other.Name := 'x';
        Other.Modify();
        Row.Id := 2;
        Row.Insert();
        V := Row.SystemRowVersion;
    end;

    [Test]
    procedure KeptAheadCopy()
    var
        Row: Record "R2 Row";
        Copy: Record "R2 Row";
        Other: Record "R2 Other";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Get(1);
        Other.Name := 'x';
        Other.Modify();
        Copy := Row;
        V := Copy.SystemRowVersion;
    end;

    [Test]
    procedure KeptReRead()
    var
        Row: Record "R2 Row";
        V: BigInteger;
    begin
        KeptRows();
        Row.Get(1);
        V := Row.SystemRowVersion;
    end;

    [Test]
    procedure KeptFilterFind()
    var
        Row: Record "R2 Row";
    begin
        KeptRows();
        Row.FindFirst();
        Row.SetFilter(SystemRowVersion, '>%1', 0);
        Row.FindFirst();
    end;

    [Test]
    procedure KeptQuery()
    var
        Q: Query "R2 Versions";
    begin
        KeptRows();
        Q.Open();
        Q.Read();
    end;

    [Test]
    procedure KeptPlainRead()
    var
        Row: Record "R2 Row";
    begin
        KeptRows();
        Row.Get(2);
        if Row.Id <> 2 then
            Error('wrong row');
    end;

    [Test]
    procedure TempInsertBetween()
    var
        Row: Record "R2 Row";
        Temp: Record "R2 Row" temporary;
        Other: Record "R2 Other";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Temp.Id := 5;
        Temp.Insert();
        Commit();
        Row.Get(1);
        Other.Get(1);
        if Row.SystemRowVersion <= Other.SystemRowVersion then
            Error('not above other');
    end;

    [Test]
    procedure PlainCodeunitRun()
    var
        Row1: Record "R2 Row";
        Row2: Record "R2 Row";
    begin
        Clean();
        Codeunit.Run(Codeunit::"R2 Insert Two");
        Row1.Get(1);
        Row2.Get(2);
        if Row1.SystemRowVersion >= Row2.SystemRowVersion then
            Error('row 1 not below row 2');
    end;

    [Test]
    procedure DeleteUnsentRowThenCommit()
    var
        Row: Record "R2 Row";
        Last: BigInteger;
    begin
        Clean();
        Last := LastUsedRowVersion();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Delete();
        Commit();
        if LastUsedRowVersion() <= Last then
            Error('did not grow');
    end;

    [Test]
    procedure RollbackUnsentThenInsert()
    var
        Row: Record "R2 Row";
        Last: BigInteger;
    begin
        Clean();
        Last := LastUsedRowVersion();
        if Codeunit.Run(Codeunit::"R2 Insert Then Fail") then
            Error('ran');
        Row.Id := 3;
        Row.Insert();
        Commit();
        Row.Get(3);
        if Row.SystemRowVersion <= Last then
            Error('not above');
    end;

    [Test]
    procedure RenameParentWithUnsentChild()
    var
        Row: Record "R2 Row";
        Parent: Record "R2 Parent";
        Other: Record "R2 Other";
    begin
        Clean();
        Row.Id := 1;
        Row.ParentId := 1;
        Row.Insert();
        Parent.Get(1);
        Parent.Rename(2);
        Commit();
        Row.Get(1);
        Other.Get(1);
        if Row.ParentId <> 2 then
            Error('not renamed');
        if Row.SystemRowVersion <= Other.SystemRowVersion then
            Error('not above other');
    end;

    // A Rename modifies a related row while another table holds an unsent row: the related row's row version is read.
    [Test]
    procedure RenameRelatedRowWhileOtherUnsent()
    var
        Row: Record "R2 Row";
        Parent: Record "R2 Parent";
        Other: Record "R2 Other";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.ParentId := 1;
        Row.Insert();
        Commit();
        Other.Id := 2;
        Other.Insert();
        Parent.Get(1);
        Parent.Rename(2);
        Row.Get(1);
        if Row.ParentId <> 2 then
            Error('not renamed');
        V := Row.SystemRowVersion;
        if V <= 0 then
            Error('not positive');
    end;

    [Test]
    procedure SendNothingReads()
    var
        Row: Record "R2 Row";
        Other: Record "R2 Other";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 2;
        Other.Insert();
        Row.Id := 2;
        Row.Insert();
        Commit();
        Row.Get(2);
        if Row.Name <> '' then
            Error('wrong name');
    end;
}
