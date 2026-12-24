codeunit 79750 "NB SL Edit Card"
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
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79751 "NB SL View Card"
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
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79752 "NB SL View No Action"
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
        Assert.IsFalse(Host.Lines.First(), 'First SADDLE');
        Host.Close();
    end;
}

codeunit 79753 "NB SL Edit No Action"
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
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsFalse(Host.Lines.First(), 'First SADDLE');
        Host.Close();
    end;
}

codeunit 79754 "NB SL Document"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Doc Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79755 "NB SL Host Trigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Open Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79756 "NB SL Stored Part"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Stored Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79757 "NB SL Part Trigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Trigger Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79758 "NB SL Two Parts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Two Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79759 "NB SL Sourced Host"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Sourced Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79760 "NB SL Linked"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Linked Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79761 "NB SL Card Part"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Card Part Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79762 "NB SL Control Trigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Control Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79763 "NB SL Property"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Prop Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79764 "NB SL Host Extension"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Ext Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79765 "NB SL Part Extension"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Ext Part Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79766 "NB SL Subscriber"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Sub Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}

codeunit 79767 "NB SL No Match"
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
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'BELL');
        Assert.IsFalse(Host.Lines.First(), 'First BELL');
        Host.Close();
    end;
}


codeunit 79768 "NB SL Switched"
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
        Host.Edit().Invoke();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'value SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First WHEEL');
        Assert.AreEqual('WHEEL', Host.Lines.ComponentNo.Value(), 'value WHEEL');
        Host.Close();
    end;
}


codeunit 79770 "NB SL Two Match"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Two Match Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First');
        Assert.IsTrue(Host.Lines.Next(), 'Next');
        Host.Close();
    end;
}

codeunit 79771 "NB SL Forty Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Assert: Codeunit Assert;
        Host: TestPage "NB SL Forty Host";
        Shown: Integer;
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Host.Lines.First(), 'First before the second action');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Assert.IsTrue(Host.Lines.First(), 'First after the second action');
        repeat
            Shown += 1;
        until not Host.Lines.Next();
        // The forty rows and one blank row, as after two and five rows (corpus PR 2656).
        Assert.AreEqual(41, Shown, 'rows shown');
        Host.Close();
    end;
}
