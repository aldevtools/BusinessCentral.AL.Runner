codeunit 50771 "NB Order Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";

    [Test]
    procedure PairAgree_Validate_Pinned()
    var
        R: Record "NB Pair Agree";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(F, 'x');
        Assert.AreEqual('50781b;50782b;own;50781a;50782a;', R.Log, 'order');
    end;

    [Test]
    procedure PairAgree_Insert_Pinned()
    var
        R: Record "NB Pair Agree";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.K := 'B';
        R.Insert(true);
        Assert.AreEqual('50781insert;50782insert;', R.Log, 'order');
    end;

    [Test]
    procedure PairSwap_Validate_FieldWithOnValidate()
    var
        R: Record "NB Pair Swap";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(F, 'x');
        Assert.AreEqual('50784b;50785b;own;50784a;50785a;', R.Log, 'order');
    end;

    [Test]
    procedure PairSwap_Validate_FieldWithoutOnValidate()
    var
        R: Record "NB Pair Swap";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(P, 'x');
        Assert.AreEqual('50784b;50785b;50784a;50785a;', R.Log, 'order');
    end;

    [Test]
    procedure PairSwap_FieldRefValidate()
    var
        R: Record "NB Pair Swap";
        Rr: RecordRef;
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        Rr.GetTable(R);
        Rr.Field(2).Validate('x');
        Rr.SetTable(R);
        Assert.AreEqual('50784b;50785b;own;50784a;50785a;', R.Log, 'order');
    end;

    [Test]
    procedure PairSwap_Insert()
    var
        R: Record "NB Pair Swap";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.K := 'B';
        R.Insert(true);
        Assert.AreEqual('50784beforeinsert;50785beforeinsert;50784insert;50785insert;50784afterinsert;50785afterinsert;', R.Log, 'order');
    end;

    [Test]
    procedure PairSwap_Modify()
    var
        R: Record "NB Pair Swap";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Modify(true);
        Assert.AreEqual('50784modify;50785modify;', R.Log, 'order');
    end;

    [Test]
    procedure PairSwap_Rename()
    var
        R: Record "NB Pair Swap";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Modify(false);
        R.Rename('B');
        Assert.AreEqual('50784rename;50785rename;', R.Log, 'order');
    end;

    [Test]
    procedure Three_Validate()
    var
        R: Record "NB Three";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(F, 'x');
        Assert.AreEqual('50787b;50788b;50789b;own;50787a;50788a;50789a;', R.Log, 'order');
    end;

    [Test]
    procedure Three_Insert()
    var
        R: Record "NB Three";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.K := 'B';
        R.Insert(true);
        Assert.AreEqual('50787insert;50788insert;50789insert;', R.Log, 'order');
    end;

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

    [Test]
    procedure PairSwap_TestPageSetValue()
    var
        R: Record "NB Pair Swap";
        Card: TestPage "NB Pair Swap Card";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        Card.Edit();
        Card.GoToRecord(R);
        Card.F.SetValue('x');
        Assert.AreEqual('50784b;50785b;own;50784a;50785a;', Card.Log.Value(), 'order');
        Card.Close();
    end;
}
