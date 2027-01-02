/// Uses no isolated storage, and its reach is known: runs on main too.
codeunit 81400 "LRR No Storage"
{
    Subtype = Test;

    [Test]
    procedure Arithmetic()
    begin
        if 1 + 1 <> 2 then
            Error('sum');
    end;
}

/// The reach is not known: main does not run it.
codeunit 81401 "LRR Open Reach"
{
    Subtype = Test;

    [Test]
    procedure BesideAnIdKnownAtRunTime()
    var
        PageNo: Integer;
    begin
        if PageNo <> 0 then
            Page.RunModal(PageNo);
    end;

    [Test]
    procedure RowsOfATableNoLoginWrites()
    var
        Other: Record "LRR Other";
        PageNo: Integer;
    begin
        if PageNo <> 0 then
            Page.RunModal(PageNo);
        Other."Entry" := 'TEST';
        Other.Insert();
        if Other.Count() <> 1 then
            Error('%1 rows', Other.Count());
    end;

    [Test]
    procedure RowThatALoginWithoutClientWrites()
    var
        LogRow: Record "LRR Log";
    begin
        // BC: such a login ran when the apps were published, so the row is there.
        Error('%1 rows', LogRow.Count());
    end;
}

/// Reads and writes isolated storage: main does not run it.
codeunit 81402 "LRR Storage"
{
    Subtype = Test;

    var
        Api: Codeunit "LRR Api";

    [Test]
    procedure ReadsNothing()
    begin
        if 1 + 1 <> 2 then
            Error('sum');
    end;

    [Test]
    procedure Get_Module()
    begin
        Error(Api.Read('LrrModule', DataScope::Module));
    end;

    [Test]
    procedure Get_Company()
    begin
        Error(Api.Read('LrrCompany', DataScope::Company));
    end;

    [Test]
    procedure Get_CompanyAndUser()
    begin
        Error(Api.Read('LrrCompanyUser', DataScope::CompanyAndUser));
    end;

    [Test]
    procedure Get_User()
    begin
        Error(Api.Read('LrrUser', DataScope::User));
    end;

    [Test]
    procedure Contains_KeyNoLoginNames()
    begin
        Error('%1', Api.Has('LrrNever', DataScope::Module));
    end;

    [Test]
    procedure Delete_LoginKey()
    begin
        Error('%1', Api.Remove('LrrModule', DataScope::Module));
    end;

    [Test]
    procedure SetThenGet_OwnKey()
    begin
        Api.Write('LrrTest', 'mine', DataScope::Module);
        if Api.Read('LrrTest', DataScope::Module) <> 'mine' then
            Error('not mine');
    end;

    [Test]
    procedure SetThenDelete_LoginKey()
    begin
        Api.Write('LrrModule', 'mine', DataScope::Module);
        if not Api.Remove('LrrModule', DataScope::Module) then
            Error('not there');
        if Api.Has('LrrModule', DataScope::Module) then
            Error('still there');
    end;

    [Test]
    procedure SetRolledBack_ThenGet()
    begin
        Commit();
        asserterror WriteAndFail();
        Error(Api.Read('LrrModule', DataScope::Module));
    end;

    local procedure WriteAndFail()
    begin
        Api.Write('LrrModule', 'mine', DataScope::Module);
        Error('back');
    end;
}
