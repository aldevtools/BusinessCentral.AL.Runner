codeunit 50773 "NB Foreign Base Tests"
{
    // Extensions of this app on a table of another app. Corpus PR 1739 measures tables of the extensions' own app only, so
    // a Validate keeps main's refusal; table-level triggers keep main's id order, flagged.
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";

    [Test]
    procedure ForeignBase_Three_Validate()
    var
        R: Record "NB Foreign";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(F, 'x');
        Assert.AreEqual('50800b;50801b;50802b;own;50800a;50801a;50802a;', R.Log, 'order');
    end;

    [Test]
    procedure ForeignBase_PairSwap_BeforeValidate()
    var
        R: Record "NB Foreign";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.Validate(F2, 'x');
        Assert.AreEqual('50800b2;50801b2;', R.Log, 'order');
    end;

    [Test]
    procedure ForeignBase_PairSwap_Insert()
    var
        R: Record "NB Foreign";
    begin
        R.DeleteAll();
        R.K := 'A';
        R.Insert(false);
        R.Log := '';
        R.K := 'B';
        R.Insert(true);
        Assert.AreEqual('50800insert;50801insert;', R.Log, 'order');
    end;
}
