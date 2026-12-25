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
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsFalse(Host.Lines.First(), 'empty first');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'empty value');
        Assert.IsFalse(Host.Lines.Next(), 'empty next');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'empty after next');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'wheel first');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'wheel value');
        Assert.IsTrue(Host.Lines.Next(), 'wheel next');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'wheel after next');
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
        Assert.IsTrue(Host.Lines.First(), 'saddle first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'saddle value');
        Assert.IsTrue(Host.Lines.Next(), 'saddle next');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'saddle after next');
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Assert.IsTrue(Host.Lines.First(), 'key first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'key value');
        Assert.IsTrue(Host.Lines.Next(), 'key next');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'key after next');
        Host.Close();
    end;
}

codeunit 79832 "NB SL View Same Value"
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
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsFalse(Host.Lines.First(), 'empty first');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'empty value');
        Assert.IsFalse(Host.Lines.Next(), 'empty next');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'empty after next');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'saddle first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'saddle value');
        Assert.IsTrue(Host.Lines.Next(), 'saddle next');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'saddle after next');
        Host.Close();
    end;
}

codeunit 79833 "NB SL Key After First Alone"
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
        Assert.IsTrue(Host.Lines.First(), 'first');
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Assert.IsTrue(Host.Lines.First(), 'key first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'key value');
        Assert.IsTrue(Host.Lines.Next(), 'key next');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'key after next');
        Assert.IsTrue(Host.Lines.Next(), 'key blank');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'key blank value');
        Assert.IsFalse(Host.Lines.Next(), 'key end');
        Host.Close();
    end;
}

codeunit 79834 "NB SL Key After Walk"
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
        Assert.IsTrue(Host.Lines.First(), 'saddle first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'saddle value');
        Assert.IsTrue(Host.Lines.Next(), 'saddle next');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'saddle after next');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Assert.IsTrue(Host.Lines.First(), 'key first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'key value');
        Assert.IsTrue(Host.Lines.Next(), 'key next');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'key after next');
        Assert.IsTrue(Host.Lines.Next(), 'key blank');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'key blank value');
        Assert.IsFalse(Host.Lines.Next(), 'key end');
        Host.Close();
    end;
}

codeunit 79835 "NB SL View Read Before Filter"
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
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'early');
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsFalse(Host.Lines.First(), 'empty first');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'empty value');
        Assert.IsFalse(Host.Lines.Next(), 'empty next');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'empty after next');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'wheel first');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'wheel value');
        Assert.IsTrue(Host.Lines.Next(), 'wheel next');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'wheel after next');
        Host.Close();
    end;
}
