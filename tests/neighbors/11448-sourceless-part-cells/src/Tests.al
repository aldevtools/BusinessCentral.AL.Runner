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

codeunit 79836 "NB SL Key After Empty Refill"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Host";
    begin
        // corpus PR 2893
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Empty.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Assert.IsFalse(Host.Lines.First(), 'first');
        Assert.IsFalse(Host.Lines.Next(), 'next');
        Host.Close();
    end;
}

codeunit 79837 "NB SL Key After Forty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Host";
    begin
        // corpus PR 2893
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Forty.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Assert.IsTrue(Host.Lines.First(), 'first');
        Assert.AreEqual('P101', Host.Lines.ComponentNo.Value(), 'first value');
        Assert.IsTrue(Host.Lines.Next(), 'next P102');
        Assert.AreEqual('P102', Host.Lines.ComponentNo.Value(), 'value P102');
        Assert.IsTrue(Host.Lines.Next(), 'next P103');
        Assert.AreEqual('P103', Host.Lines.ComponentNo.Value(), 'value P103');
        Assert.IsTrue(Host.Lines.Next(), 'next P104');
        Assert.AreEqual('P104', Host.Lines.ComponentNo.Value(), 'value P104');
        Assert.IsTrue(Host.Lines.Next(), 'next P105');
        Assert.AreEqual('P105', Host.Lines.ComponentNo.Value(), 'value P105');
        Assert.IsTrue(Host.Lines.Next(), 'next P106');
        Assert.AreEqual('P106', Host.Lines.ComponentNo.Value(), 'value P106');
        Assert.IsTrue(Host.Lines.Next(), 'next P107');
        Assert.AreEqual('P107', Host.Lines.ComponentNo.Value(), 'value P107');
        Assert.IsTrue(Host.Lines.Next(), 'next P108');
        Assert.AreEqual('P108', Host.Lines.ComponentNo.Value(), 'value P108');
        Assert.IsTrue(Host.Lines.Next(), 'next P109');
        Assert.AreEqual('P109', Host.Lines.ComponentNo.Value(), 'value P109');
        Assert.IsTrue(Host.Lines.Next(), 'next P110');
        Assert.AreEqual('P110', Host.Lines.ComponentNo.Value(), 'value P110');
        Assert.IsTrue(Host.Lines.Next(), 'next P111');
        Assert.AreEqual('P111', Host.Lines.ComponentNo.Value(), 'value P111');
        Assert.IsTrue(Host.Lines.Next(), 'next P112');
        Assert.AreEqual('P112', Host.Lines.ComponentNo.Value(), 'value P112');
        Assert.IsTrue(Host.Lines.Next(), 'next P113');
        Assert.AreEqual('P113', Host.Lines.ComponentNo.Value(), 'value P113');
        Assert.IsTrue(Host.Lines.Next(), 'next P114');
        Assert.AreEqual('P114', Host.Lines.ComponentNo.Value(), 'value P114');
        Assert.IsTrue(Host.Lines.Next(), 'next P115');
        Assert.AreEqual('P115', Host.Lines.ComponentNo.Value(), 'value P115');
        Assert.IsTrue(Host.Lines.Next(), 'next P116');
        Assert.AreEqual('P116', Host.Lines.ComponentNo.Value(), 'value P116');
        Assert.IsTrue(Host.Lines.Next(), 'next P117');
        Assert.AreEqual('P117', Host.Lines.ComponentNo.Value(), 'value P117');
        Assert.IsTrue(Host.Lines.Next(), 'next P118');
        Assert.AreEqual('P118', Host.Lines.ComponentNo.Value(), 'value P118');
        Assert.IsTrue(Host.Lines.Next(), 'next P119');
        Assert.AreEqual('P119', Host.Lines.ComponentNo.Value(), 'value P119');
        Assert.IsTrue(Host.Lines.Next(), 'next P120');
        Assert.AreEqual('P120', Host.Lines.ComponentNo.Value(), 'value P120');
        Assert.IsTrue(Host.Lines.Next(), 'next P121');
        Assert.AreEqual('P121', Host.Lines.ComponentNo.Value(), 'value P121');
        Assert.IsTrue(Host.Lines.Next(), 'next P122');
        Assert.AreEqual('P122', Host.Lines.ComponentNo.Value(), 'value P122');
        Assert.IsTrue(Host.Lines.Next(), 'next P123');
        Assert.AreEqual('P123', Host.Lines.ComponentNo.Value(), 'value P123');
        Assert.IsTrue(Host.Lines.Next(), 'next P124');
        Assert.AreEqual('P124', Host.Lines.ComponentNo.Value(), 'value P124');
        Assert.IsTrue(Host.Lines.Next(), 'next P125');
        Assert.AreEqual('P125', Host.Lines.ComponentNo.Value(), 'value P125');
        Assert.IsTrue(Host.Lines.Next(), 'next P126');
        Assert.AreEqual('P126', Host.Lines.ComponentNo.Value(), 'value P126');
        Assert.IsTrue(Host.Lines.Next(), 'next P127');
        Assert.AreEqual('P127', Host.Lines.ComponentNo.Value(), 'value P127');
        Assert.IsTrue(Host.Lines.Next(), 'next P128');
        Assert.AreEqual('P128', Host.Lines.ComponentNo.Value(), 'value P128');
        Assert.IsTrue(Host.Lines.Next(), 'next P129');
        Assert.AreEqual('P129', Host.Lines.ComponentNo.Value(), 'value P129');
        Assert.IsTrue(Host.Lines.Next(), 'next P130');
        Assert.AreEqual('P130', Host.Lines.ComponentNo.Value(), 'value P130');
        Assert.IsTrue(Host.Lines.Next(), 'next P131');
        Assert.AreEqual('P131', Host.Lines.ComponentNo.Value(), 'value P131');
        Assert.IsTrue(Host.Lines.Next(), 'next P132');
        Assert.AreEqual('P132', Host.Lines.ComponentNo.Value(), 'value P132');
        Assert.IsTrue(Host.Lines.Next(), 'next P133');
        Assert.AreEqual('P133', Host.Lines.ComponentNo.Value(), 'value P133');
        Assert.IsTrue(Host.Lines.Next(), 'next P134');
        Assert.AreEqual('P134', Host.Lines.ComponentNo.Value(), 'value P134');
        Assert.IsTrue(Host.Lines.Next(), 'next P135');
        Assert.AreEqual('P135', Host.Lines.ComponentNo.Value(), 'value P135');
        Assert.IsTrue(Host.Lines.Next(), 'next P136');
        Assert.AreEqual('P136', Host.Lines.ComponentNo.Value(), 'value P136');
        Assert.IsTrue(Host.Lines.Next(), 'next P137');
        Assert.AreEqual('P137', Host.Lines.ComponentNo.Value(), 'value P137');
        Assert.IsTrue(Host.Lines.Next(), 'next P138');
        Assert.AreEqual('P138', Host.Lines.ComponentNo.Value(), 'value P138');
        Assert.IsTrue(Host.Lines.Next(), 'next P139');
        Assert.AreEqual('P139', Host.Lines.ComponentNo.Value(), 'value P139');
        Assert.IsTrue(Host.Lines.Next(), 'next P140');
        Assert.AreEqual('P140', Host.Lines.ComponentNo.Value(), 'value P140');
        Assert.IsTrue(Host.Lines.Next(), 'next ');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'value ');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79838 "NB SL Key After Late Row"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Host";
    begin
        // corpus PR 2893
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Late.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Assert.IsTrue(Host.Lines.First(), 'first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'first value');
        Assert.IsTrue(Host.Lines.Next(), 'next WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Assert.IsTrue(Host.Lines.Next(), 'next ');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'value ');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}
