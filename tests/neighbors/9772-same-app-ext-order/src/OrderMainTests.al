codeunit 50772 "NB Order Main Tests"
{
    // The shapes that keep main's result: four extensions of one app, extensions of two apps, and a field a table
    // extension declares. Apart from NB Order Tests, so that test's refusals on main do not reach these.
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
    [Test]
    procedure Four_Validate_Refused()
    var
        R: Record "NB Four";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(F, 'x');
        Assert.AreEqual('50791b;50792b;50793b;50794b;own;50791a;50792a;50793a;50794a;', R.Log, 'order');
    end;

    [Test]
    procedure Four_Insert_MainOrder()
    var
        R: Record "NB Four";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.K := 'B';
        R.Insert(true);
        Assert.AreEqual('50791insert;50792insert;50793insert;50794insert;', R.Log, 'order');
    end;

    [Test]
    procedure CrossApp_Validate_Refused()
    var
        R: Record "NB X";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(F, 'x');
        Assert.AreEqual('base;50795a;50796a;', R.Log, 'order');
    end;

    [Test]
    procedure CrossApp_Insert_MainOrder()
    var
        R: Record "NB X";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.K := 'B';
        R.Insert(true);
        Assert.AreEqual('50795insert;50796insert;base-insert;', R.Log, 'order');
    end;

    [Test]
    procedure ExtField_Validate_Refused()
    var
        R: Record "NB X";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(Added, 'x');
        Assert.AreEqual('50797b;50798b;50797a;50798a;', R.Log, 'order');
    end;
}
