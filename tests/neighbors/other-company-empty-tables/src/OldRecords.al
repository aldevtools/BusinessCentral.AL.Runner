// A record or RecordRef switched to "My Company" before the company is deleted reads the new company after it is inserted
// again (probe of PR 12810, 28 series). Table 1222 has rows before the delete, table 402 has none.
codeunit 50153 "NB ET Lives"
{
    procedure Remake(CommitBetween: Boolean)
    var
        Company: Record Company;
    begin
        Company.Get('My Company');
        Company.Delete();
        if CommitBetween then
            Commit();
        Company.Init();
        Company.Name := 'My Company';
        Company.Insert();
        if CommitBetween then
            Commit();
    end;

    procedure ExpectRows(Expected: Integer; Actual: Integer)
    begin
        if Actual <> Expected then
            Error('rows %1, expected %2', Actual, Expected);
    end;
}

codeunit 50154 "NB ET Old Record With Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Old_Record_Table_With_Rows()
    var
        Def: Record "Data Exch. Def";
        Lives: Codeunit "NB ET Lives";
    begin
        Def.ChangeCompany('My Company');
        Lives.Remake(false);
        Lives.ExpectRows(0, Def.Count());
        if not Def.IsEmpty() then
            Error('not empty');
        if Def.FindFirst() then
            Error('found %1', Def.Code);
    end;
}

codeunit 50155 "NB ET Old RecordRef With Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Old_RecordRef_Table_With_Rows()
    var
        Opened: RecordRef;
        Switched: RecordRef;
        Lives: Codeunit "NB ET Lives";
    begin
        Opened.Open(Database::"Data Exch. Def", false, 'My Company');
        Switched.Open(Database::"Data Exch. Def");
        Switched.ChangeCompany('My Company');
        Lives.Remake(false);
        Lives.ExpectRows(0, Opened.Count());
        Lives.ExpectRows(0, Switched.Count());
    end;
}

codeunit 50156 "NB ET Old Record Committed"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Old_Record_Table_With_Rows_Commit_Between()
    var
        Def: Record "Data Exch. Def";
        Lives: Codeunit "NB ET Lives";
    begin
        Def.ChangeCompany('My Company');
        Lives.Remake(true);
        Lives.ExpectRows(0, Def.Count());
    end;
}

codeunit 50157 "NB ET Old Record Swept Empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Old_Record_Read_Before_And_Inserted_Through()
    var
        Setup: Record "Change Log Setup";
        Fresh: Record "Change Log Setup";
        Lives: Codeunit "NB ET Lives";
    begin
        Setup.ChangeCompany('My Company');
        Lives.ExpectRows(0, Setup.Count());
        Lives.Remake(false);
        Lives.ExpectRows(0, Setup.Count());
        Setup.Insert();
        Lives.ExpectRows(1, Setup.Count());
        Fresh.ChangeCompany('My Company');
        Lives.ExpectRows(1, Fresh.Count());
    end;
}

codeunit 50158 "NB ET Old Record Two Lives"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Old_Record_Of_Two_Lives_Ago()
    var
        First: Record "Data Exch. Def";
        Second: Record "Data Exch. Def";
        Lives: Codeunit "NB ET Lives";
    begin
        First.ChangeCompany('My Company');
        Lives.Remake(false);
        Second.ChangeCompany('My Company');
        Lives.Remake(false);
        Lives.ExpectRows(0, First.Count());
        Lives.ExpectRows(0, Second.Count());
    end;
}

// BC keeps the row written in the transaction that deletes the company: Count is 1 there, so the runner refuses.
codeunit 50159 "NB ET Written Before Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Row_Written_Before_The_Delete()
    var
        Setup: Record "Change Log Setup";
        Lives: Codeunit "NB ET Lives";
    begin
        Setup.ChangeCompany('My Company');
        Setup.Insert();
        Lives.Remake(false);
        Lives.ExpectRows(1, Setup.Count());
    end;
}
