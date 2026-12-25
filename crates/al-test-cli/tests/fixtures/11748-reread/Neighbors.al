codeunit 79096 "LT PFU Reread Neighbors"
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
    procedure OpenView_AssertThenFilterAgainThenValue()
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
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
    end;

    [Test]
    procedure OpenEdit_AssertThenFilterAgainThenValue()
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
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Assert.AreEqual('SADDLE', Card.Lines."Component No.".Value(), 'Value');
    end;

    [Test]
    procedure OpenEdit_AssertThenNext()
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
        Card.Lines.Next();
    end;

    [Test]
    procedure OpenEdit_AssertThenFirstThenAssert()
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
        Card.Lines.First();
        Card.Lines."Component No.".AssertEquals('SADDLE');
    end;

    [Test]
    procedure OpenEdit_AssertThenHostStepAgainThenAssert()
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
        Card.GoToRecord(Host);
        Card.Lines."Component No.".AssertEquals('SADDLE');
    end;
}
