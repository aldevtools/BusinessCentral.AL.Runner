codeunit 53990 "OL A OnRun Writer"
{
    Subtype = Test;

    trigger OnRun()
    var
        OnRunRow: Record "OL OnRun Row";
    begin
        OnRunRow.Code := 'A';
        OnRunRow.Insert();
        Commit();
    end;

    [Test]
    procedure A_LoginOnceInItsOwnSession()
    var
        Assert: Codeunit "OL Assert";
    begin
        Assert.OneLogin();
    end;
}

codeunit 53991 "OL B After OnRun"
{
    Subtype = Test;

    // Starts from what A's OnRun left, which holds A's login: no second login (LgnLoginChecklistTests.al:139-141).
    [Test]
    procedure B_CodeunitAfterOnRunSeesOneLogin()
    var
        Assert: Codeunit "OL Assert";
    begin
        Assert.OneLogin();
    end;
}

codeunit 53992 "OL C After B"
{
    Subtype = Test;

    // A second later codeunit from the same data: it takes the same login.
    [Test]
    procedure C_SecondCodeunitAfterOnRunSeesOneLogin()
    var
        Assert: Codeunit "OL Assert";
    begin
        Assert.OneLogin();
    end;
}
