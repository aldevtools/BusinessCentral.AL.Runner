codeunit 79830 "NB BI View Blank Insert"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Host";
    begin
        // The written row shows below the filtered one (corpus PR 2776).
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Assert.AreEqual('BELL', Host.Lines.ComponentNo.Value(), 'after set');
        Assert.IsTrue(Host.Lines.First(), 'first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'first value');
        Assert.IsTrue(Host.Lines.Next(), 'written');
        Assert.AreEqual('BELL', Host.Lines.ComponentNo.Value(), 'written value');
        Assert.IsTrue(Host.Lines.Next(), 'blank');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'blank value');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79831 "NB BI One Row"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL One Host";
    begin
        // corpus PR 2861
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Assert.AreEqual('BELL', Host.Lines.ComponentNo.Value(), 'after set');
        Assert.IsTrue(Host.Lines.First(), 'first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'first value');
        Assert.IsTrue(Host.Lines.Next(), 'written');
        Assert.AreEqual('BELL', Host.Lines.ComponentNo.Value(), 'written value');
        Assert.IsTrue(Host.Lines.Next(), 'blank');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'blank value');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79832 "NB BI Hidden Value"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Host";
    begin
        // corpus PR 2861
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'after set');
        Assert.IsTrue(Host.Lines.First(), 'first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'first value');
        Assert.IsTrue(Host.Lines.Next(), 'written');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'written value');
        Assert.IsTrue(Host.Lines.Next(), 'blank');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'blank value');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79833 "NB BI Five Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Five Host";
    begin
        // corpus PR 2861
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Assert.AreEqual('BELL', Host.Lines.ComponentNo.Value(), 'after set');
        Assert.IsTrue(Host.Lines.First(), 'first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'first value');
        Assert.IsTrue(Host.Lines.Next(), 'written');
        Assert.AreEqual('BELL', Host.Lines.ComponentNo.Value(), 'written value');
        Assert.IsTrue(Host.Lines.Next(), 'blank');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'blank value');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79834 "NB BI Close After Write"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Host";
    begin
        // corpus PR 2861
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Close();
    end;
}
