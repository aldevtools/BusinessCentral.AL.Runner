// Issue 12177: which per-company tables of a dependency app a run without test data answers as empty in "My Company".
table 50160 "NB ET Row"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { } }
}

codeunit 50161 "NB ET Reads Setup"
{
    trigger OnRun()
    var
        Setup: Record "Change Log Setup";
    begin
        if Setup.Count() <> 0 then
            Error('rows %1', Setup.Count());
    end;
}

codeunit 50160 "NB ET Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    local procedure Other(): Text[30]
    begin
        exit('My Company');
    end;

    [Test]
    procedure Swept_Empty_Table()
    var
        Setup: Record "Change Log Setup";
    begin
        Setup.ChangeCompany(Other());
        if Setup.Count() <> 0 then
            Error('rows %1', Setup.Count());
    end;

    [Test]
    procedure Swept_Empty_Table_Written_First()
    var
        Setup: Record "Change Log Setup";
    begin
        Setup.ChangeCompany(Other());
        Setup.Insert();
        if Setup.Count() <> 1 then
            Error('rows %1', Setup.Count());
        Setup.Delete();
    end;

    [Test]
    procedure Pinned_Empty_Table()
    var
        Setup: Record "General Ledger Setup";
    begin
        Setup.ChangeCompany(Other());
        if Setup.Count() <> 0 then
            Error('rows %1', Setup.Count());
    end;

    [Test]
    procedure Table_With_Rows()
    var
        Def: Record "Data Exch. Def";
    begin
        Def.ChangeCompany(Other());
        if Def.Count() <> 0 then
            Error('rows %1', Def.Count());
    end;

    [Test]
    procedure Table_Of_This_App()
    var
        Row: Record "NB ET Row";
    begin
        Row.ChangeCompany(Other());
        if Row.Count() <> 0 then
            Error('rows %1', Row.Count());
    end;

    // Electronic Document Format (61) has rows there on the 28 and 29 series and none on the 27 series.
    [Test]
    procedure Rows_From_The_28_Series_On()
    var
        Format_: Record "Electronic Document Format";
    begin
        Format_.ChangeCompany(Other());
        if Format_.Count() <> 0 then
            Error('rows %1', Format_.Count());
    end;

    // Manufacturing Setup (99000765) has rows there on the 29 series alone.
    [Test]
    procedure Rows_On_The_29_Series_Only()
    var
        Setup: Record "Manufacturing Setup";
    begin
        Setup.ChangeCompany(Other());
        if Setup.Count() <> 0 then
            Error('rows %1', Setup.Count());
    end;

    [Test]
    procedure Swept_Empty_Table_Started_Session()
    var
        Id: Integer;
    begin
        Commit();
        if not StartSession(Id, Codeunit::"NB ET Reads Setup", Other()) then
            Error('%1', GetLastErrorText());
    end;

    // The session adds no row that the test sees after it ended.
    [Test]
    procedure Swept_Empty_Table_After_The_Session()
    var
        Setup: Record "Change Log Setup";
        Id: Integer;
    begin
        Commit();
        if not StartSession(Id, Codeunit::"NB ET Reads Setup", Other()) then
            Error('%1', GetLastErrorText());
        Setup.ChangeCompany(Other());
        if Setup.Count() <> 0 then
            Error('rows %1', Setup.Count());
    end;

    // The last test: it makes "My Company" again. Table 1222 has rows there before.
    [Test]
    procedure Table_With_Rows_In_A_Remade_Company()
    var
        Company: Record Company;
        Def: Record "Data Exch. Def";
        Id: Integer;
    begin
        Company.Get(Other());
        Company.Delete(true);
        Company.Init();
        Company.Name := Other();
        Company.Insert(true);
        Commit();
        Def.ChangeCompany(Other());
        if Def.Count() <> 0 then
            Error('rows %1', Def.Count());
        if not StartSession(Id, Codeunit::"NB ET Reads Setup", Other()) then
            Error('%1', GetLastErrorText());
    end;
}
