codeunit 79830 "NB SL View Filter At Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        // A filter on the part before any refill finds no row, one after the refill finds it (corpus PR 2587).
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsFalse(Host.Lines.First(), 'empty');
        Assert.IsFalse(Host.Lines.Next(), 'still empty');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value');
        Host.Close();
    end;
}

codeunit 79831 "NB SL Key After Action"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First before');
        Assert.IsTrue(Host.Lines.Next(), 'blank row before');
        Host.Build.Invoke();
        // A key right after the second action sorts the refilled rows (corpus PR 2587).
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Assert.IsTrue(Host.Lines.First(), 'First');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'first value');
        Assert.IsTrue(Host.Lines.Next(), 'second row');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'second value');
        Host.Close();
    end;
}
