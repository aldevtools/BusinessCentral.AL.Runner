codeunit 79830 "NB SL View Blank Line"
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
        Host.Build.Invoke();
        // The walk past the one filtered row (corpus PR 2656).
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First');
        Assert.IsTrue(Host.Lines.Next(), 'blank row');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'blank value');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79831 "NB SL View Twice"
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
        Host.Build.Invoke();
        // Both looks around a second action (corpus PR 2587).
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First before');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First');
        Assert.IsTrue(Host.Lines.Next(), 'blank row');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'blank value');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79832 "NB SL View Unfiltered"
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
        Host.Build.Invoke();
        // An unfiltered part carries the line too (corpus PR 2776).
        Assert.IsTrue(Host.Lines.First(), 'First');
        Assert.IsTrue(Host.Lines.Next(), 'second row');
        Assert.IsTrue(Host.Lines.Next(), 'blank row');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79833 "NB SL View Stored Unfiltered"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Stored Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        // A stored part carries the line too (corpus PR 2776).
        Assert.IsTrue(Host.Lines.First(), 'First');
        Assert.IsTrue(Host.Lines.Next(), 'second row');
        Assert.IsTrue(Host.Lines.Next(), 'blank row');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'blank value');
        Assert.IsTrue(Host.Lines.Previous(), 'back');
        Host.Close();
    end;
}
