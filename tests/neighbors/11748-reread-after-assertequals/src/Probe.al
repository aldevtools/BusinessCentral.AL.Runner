codeunit 79095 "LT PFU Reread Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Host: Record "LT PFU Host";
        Line: Record "LT PFU Line";
        RoundLine: Record "LT PFU Round Line";
        SelectLine: Record "LT PFU Select Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        RoundLine.DeleteAll();
        SelectLine.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
    end;

    [Test]
    procedure OpenEdit_AssertThenSameAssert()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Card.Lines."Component No.".AssertEquals('SADDLE');
    end;

    [Test]
    procedure OpenEdit_AssertThenOtherAssert()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Card.Lines.Round.AssertEquals(3);
    end;

    [Test]
    procedure OpenEdit_AssertThenValue()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines.Round.AssertEquals(3);
        Assert.AreEqual('3', Card.Lines.Round.Value(), 'Value');
    end;

    [Test]
    procedure OpenEdit_AssertThenOtherValue()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines.Round.AssertEquals(3);
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
    end;

    [Test]
    procedure OpenEdit_AssertThenAsInteger()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Assert.AreEqual(3, Card.Lines.Round.AsInteger(), 'AsInteger');
    end;

    [Test]
    procedure OpenEdit_AsIntegerThenValue()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Assert.AreEqual(3, Card.Lines.Round.AsInteger(), 'AsInteger');
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
    end;

    [Test]
    procedure OpenEdit_FailedAssertThenValue()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        asserterror Card.Lines.Round.AssertEquals(999);
        Assert.AreEqual('TestAssertEquals', GetLastErrorCode(), 'code');
        Assert.AreEqual('3', Card.Lines.Round.Value(), 'Value');
    end;

    [Test]
    procedure OpenEdit_Chain()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Card.Lines.Round.AssertEquals(3);
        asserterror Card.Lines.Round.AssertEquals(999);
        Assert.AreEqual('TestAssertEquals', GetLastErrorCode(), 'code');
        Assert.AreEqual('3', Card.Lines.Round.Value(), 'Value');
        Assert.AreEqual(3, Card.Lines.Round.AsInteger(), 'AsInteger');
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
    end;

    [Test]
    procedure OpenView_AssertThenSameAssert()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Card.Lines."Component No.".AssertEquals('SADDLE');
    end;

    [Test]
    procedure OpenView_AssertThenOtherAssert()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Card.Lines.Round.AssertEquals(3);
    end;

    [Test]
    procedure OpenView_AssertThenValue()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines.Round.AssertEquals(3);
        Assert.AreEqual('3', Card.Lines.Round.Value(), 'Value');
    end;

    [Test]
    procedure OpenView_AssertThenOtherValue()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines.Round.AssertEquals(3);
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
    end;

    [Test]
    procedure OpenView_AssertThenAsInteger()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Assert.AreEqual(3, Card.Lines.Round.AsInteger(), 'AsInteger');
    end;

    [Test]
    procedure OpenView_AsIntegerThenValue()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Assert.AreEqual(3, Card.Lines.Round.AsInteger(), 'AsInteger');
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
    end;

    [Test]
    procedure OpenView_FailedAssertThenValue()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        asserterror Card.Lines.Round.AssertEquals(999);
        Assert.AreEqual('TestAssertEquals', GetLastErrorCode(), 'code');
        Assert.AreEqual('3', Card.Lines.Round.Value(), 'Value');
    end;

    [Test]
    procedure OpenView_Chain()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Card.Lines.Round.AssertEquals(3);
        asserterror Card.Lines.Round.AssertEquals(999);
        Assert.AreEqual('TestAssertEquals', GetLastErrorCode(), 'code');
        Assert.AreEqual('3', Card.Lines.Round.Value(), 'Value');
        Assert.AreEqual(3, Card.Lines.Round.AsInteger(), 'AsInteger');
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
    end;

    [Test]
    procedure OpenEdit_ValueFirstThenAsserts()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
        Card.Lines.Round.AssertEquals(3);
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Card.Lines.Round.AssertEquals(3);
    end;

    [Test]
    procedure OpenEdit_FailedComponentAssertFirst()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        asserterror Card.Lines."Component No.".AssertEquals('NONE');
        Card.Lines."Component No.".AssertEquals('SADDLE');
        Card.Lines.Round.AssertEquals(3);
    end;

    [Test]
    procedure OpenEdit_AssertThenAsIntegerOfComponent()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines.Round.AssertEquals(3);
        asserterror Card.Lines."Component No.".AsInteger();
        Assert.AreEqual('Invalid Conversion. Source: String, Destination: NavInteger.', GetLastErrorText(), 'text');
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
        Card.Lines.Round.AssertEquals(3);
    end;

    [Test]
    procedure OpenView_ValueFirst()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
        Card.Lines."Component No.".AssertEquals('SADDLE');
    end;

    [Test]
    procedure OpenView_ValueFirstAfterAction()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenView();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.UpdateLines.Invoke();
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
        Card.Lines."Component No.".AssertEquals('SADDLE');
    end;

    [Test]
    procedure OpenEdit_AssertErrorBetweenAsserts()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines.Round.AssertEquals(3);
        asserterror Error('between');
        Card.Lines.Round.AssertEquals(3);
    end;

    [Test]
    procedure OpenEdit_CommitBetweenAsserts()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.IsTrue(Card.Lines.First(), 'First before the host step');
        Card.GoToRecord(Host);
        Card.Lines.Round.AssertEquals(3);
        Commit();
        Card.Lines.Round.AssertEquals(3);
    end;
}
